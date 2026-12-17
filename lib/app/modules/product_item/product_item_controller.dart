import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../core/translations/dynamic_translation_service.dart';

class ProductItemController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GetStorage _storage = GetStorage();

  // Fresh empty list: Only real items added for this parlor will show
  final RxList<Map<String, dynamic>> items = <Map<String, dynamic>>[].obs;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _itemSubscription;
  final Set<String> _backfilledIds = <String>{};

  String get currentParlorId {
    final id = _storage.read('parlorId');
    if (id != null && id.toString().trim().isNotEmpty) {
      return id.toString().trim();
    }
    return 'default_parlor';
  }

  CollectionReference<Map<String, dynamic>> get _itemCollection {
    return _firestore
        .collection('parlors')
        .doc(currentParlorId)
        .collection('products');
  }

  String getLocalizedName(Map<String, dynamic> item) {
    final name = (item['name'] ?? '').toString();
    final rawI18n = item['name_i18n'];
    final Map<String, dynamic>? i18nMap =
        rawI18n is Map ? Map<String, dynamic>.from(rawI18n) : null;
    return DynamicTranslationService.translate(name, i18nMap: i18nMap);
  }

  String getLocalizedCategory(Map<String, dynamic> item) {
    final category = (item['category'] ?? '').toString();
    final rawI18n = item['category_i18n'];
    final Map<String, dynamic>? i18nMap =
        rawI18n is Map ? Map<String, dynamic>.from(rawI18n) : null;
    return DynamicTranslationService.translate(category, i18nMap: i18nMap);
  }

  @override
  void onInit() {
    super.onInit();
    bindItemsStream();
  }

  @override
  void onClose() {
    _itemSubscription?.cancel();
    super.onClose();
  }

  void bindItemsStream() {
    try {
      _itemSubscription?.cancel();
      _itemSubscription = _itemCollection.snapshots().listen(
        (snapshot) {
          final loaded = snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();
          items.assignAll(loaded);

          for (final docData in loaded) {
            final id = (docData['id'] ?? '').toString();
            final name = (docData['name'] ?? '').toString().trim();
            final category = (docData['category'] ?? '').toString().trim();
            final nameI18n = docData['name_i18n'];
            final needsV2 = nameI18n == null ||
                nameI18n is! Map ||
                nameI18n.isEmpty ||
                nameI18n['v'] != DynamicTranslationService.i18nVersion;
            if (id.isNotEmpty &&
                name.isNotEmpty &&
                needsV2 &&
                !_backfilledIds.contains(id)) {
              _backfilledIds.add(id);
              _translateAndPersistItem(id, name, category);
            }
          }
        },
        onError: (err) {
          if (kDebugMode) {
            print('Firestore services stream error: $err');
          }
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error setting up services stream: $e');
      }
    }
  }

  Future<void> _translateAndPersistItem(
    String id,
    String name,
    String category,
  ) async {
    final nameI18n = await DynamicTranslationService.translateAll(name);
    final categoryI18n = await DynamicTranslationService.translateAll(category);
    final index = items.indexWhere((item) => item["id"] == id);
    if (index != -1 && (items[index]["name"] ?? '').toString().trim() == name) {
      items[index]["name_i18n"] = nameI18n;
      items[index]["category_i18n"] = categoryI18n;
      items.refresh();
    }
    try {
      await _itemCollection.doc(id).update({
        "name_i18n": nameI18n,
        "category_i18n": categoryI18n,
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error saving product i18n to Firestore: $e');
      }
    }
  }

  void addItem(String name, String price, String category) async {
    final trimmedName = name.trim();
    final trimmedPrice = price.trim();
    final trimmedCategory = category.trim();
    if (trimmedName.isEmpty || trimmedPrice.isEmpty || trimmedCategory.isEmpty) return;

    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final initialNameI18n = DynamicTranslationService.getCachedMap(trimmedName) ??
        {"en": trimmedName, "hi": trimmedName, "gu": trimmedName};
    final initialCatI18n = DynamicTranslationService.getCachedMap(trimmedCategory) ??
        {"en": trimmedCategory, "hi": trimmedCategory, "gu": trimmedCategory};

    final newItem = {
      "id": id,
      "name": trimmedName,
      "name_i18n": initialNameI18n,
      "price": trimmedPrice,
      "category": trimmedCategory,
      "category_i18n": initialCatI18n,
      "status": true,
    };
    items.add(newItem);

    try {
      await _itemCollection.doc(id).set(newItem);
    } catch (e) {
      if (kDebugMode) {
        print('Error adding item to Firestore: $e');
      }
    }

    unawaited(_translateAndPersistItem(id, trimmedName, trimmedCategory));
  }

  void editItem(String id, String newName, String newPrice, String newCategory) async {
    final trimmedName = newName.trim();
    final trimmedPrice = newPrice.trim();
    final trimmedCategory = newCategory.trim();
    if (trimmedName.isEmpty || trimmedPrice.isEmpty || trimmedCategory.isEmpty) return;

    final initialNameI18n = DynamicTranslationService.getCachedMap(trimmedName);
    final initialCatI18n = DynamicTranslationService.getCachedMap(trimmedCategory);

    final index = items.indexWhere((item) => item["id"] == id);
    if (index != -1) {
      items[index]["name"] = trimmedName;
      items[index]["price"] = trimmedPrice;
      items[index]["category"] = trimmedCategory;
      if (initialNameI18n != null) items[index]["name_i18n"] = initialNameI18n;
      if (initialCatI18n != null) items[index]["category_i18n"] = initialCatI18n;
      items.refresh();
    }

    try {
      final Map<String, dynamic> updateData = {
        "name": trimmedName,
        "price": trimmedPrice,
        "category": trimmedCategory,
      };
      if (initialNameI18n != null) updateData["name_i18n"] = initialNameI18n;
      if (initialCatI18n != null) updateData["category_i18n"] = initialCatI18n;
      await _itemCollection.doc(id).update(updateData);
    } catch (e) {
      if (kDebugMode) {
        print('Error updating item in Firestore: $e');
      }
    }

    unawaited(_translateAndPersistItem(id, trimmedName, trimmedCategory));
  }

  void deleteItem(String id) async {
    items.removeWhere((item) => item["id"] == id);
    try {
      await _itemCollection.doc(id).delete();
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting item from Firestore: $e');
      }
    }
  }
}
