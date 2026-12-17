import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../core/translations/dynamic_translation_service.dart';
import '../../core/utils/parlor_session.dart';

class ProductCategoryController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GetStorage _storage = GetStorage();

  // Fresh list with default services for seamless display
  final RxList<Map<String, dynamic>> categories = <Map<String, dynamic>>[].obs;
  final RxString searchQuery = ''.obs;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _categorySubscription;
  final Set<String> _backfilledIds = <String>{};

  List<Map<String, dynamic>> get filteredCategories {
    if (searchQuery.value.trim().isEmpty) {
      return categories;
    }
    final q = searchQuery.value.toLowerCase().trim();
    return categories.where((c) {
      final name = (c['name'] ?? '').toString().toLowerCase();
      if (name.contains(q)) return true;
      final i18n = c['name_i18n'];
      if (i18n is Map) {
        for (final val in i18n.values) {
          if (val.toString().toLowerCase().contains(q)) return true;
        }
      }
      return false;
    }).toList();
  }

  /// Returns localized name for a category/service document
  String getLocalizedName(Map<String, dynamic> category) {
    final name = (category['name'] ?? '').toString();
    final rawI18n = category['name_i18n'];
    final Map<String, dynamic>? i18nMap =
        rawI18n is Map ? Map<String, dynamic>.from(rawI18n) : null;
    return DynamicTranslationService.translate(name, i18nMap: i18nMap);
  }

  void setSearchQuery(String q) {
    searchQuery.value = q;
  }

  String get currentParlorId {
    final id = _storage.read('parlorId');
    if (id != null && id.toString().trim().isNotEmpty) {
      return id.toString().trim();
    }
    return 'default_parlor';
  }

  CollectionReference<Map<String, dynamic>> get _categoryCollection {
    return _firestore
        .collection('parlors')
        .doc(currentParlorId)
        .collection('services');
  }

  List<Map<String, dynamic>> _getDefaultServicesForSession() {
    if (ParlorSession.isMale) {
      return [
        {"id": "s_1", "name": "Hair Cut & Styling", "status": true},
        {"id": "s_2", "name": "Beard Trim & Shape", "status": true},
        {"id": "s_3", "name": "Royal Shave", "status": true},
        {"id": "s_4", "name": "Head Oil Massage", "status": true},
        {"id": "s_5", "name": "D-Tan Face Treatment", "status": true},
        {"id": "s_6", "name": "Gold Facial Care", "status": true},
        {"id": "s_7", "name": "Hair Color / Dye", "status": true},
        {"id": "s_8", "name": "Groom Special Package", "status": true},
      ];
    } else if (ParlorSession.isUnisex) {
      return [
        {"id": "s_1", "name": "Hair Cut & Styling", "status": true},
        {"id": "s_2", "name": "Hair Spa & Conditioning", "status": true},
        {"id": "s_3", "name": "Gold Radiance Facial", "status": true},
        {"id": "s_4", "name": "Fruit Cleanup & D-Tan", "status": true},
        {"id": "s_5", "name": "Waxing & Threading", "status": true},
        {"id": "s_6", "name": "Hair Color / Highlights", "status": true},
        {"id": "s_7", "name": "Manicure & Pedicure", "status": true},
      ];
    } else {
      return [
        {"id": "s_1", "name": "Hair Cut & Blow Dry", "status": true},
        {"id": "s_2", "name": "Eyebrow & Upper Lip Threading", "status": true},
        {"id": "s_3", "name": "Full Arms & Legs Waxing", "status": true},
        {"id": "s_4", "name": "Fruit Cleanup & Glow", "status": true},
        {"id": "s_5", "name": "Gold Radiance Facial", "status": true},
        {"id": "s_6", "name": "D-Tan & Bleach Treatment", "status": true},
        {"id": "s_7", "name": "Hair Spa & Scalp Care", "status": true},
        {"id": "s_8", "name": "Bridal Special Glow Pack", "status": true},
      ];
    }
  }

  @override
  void onInit() {
    super.onInit();
    if (categories.isEmpty) {
      categories.assignAll(_getDefaultServicesForSession());
    }
    bindCategoriesStream();
  }

  @override
  void onClose() {
    _categorySubscription?.cancel();
    super.onClose();
  }

  void bindCategoriesStream() {
    try {
      _categorySubscription?.cancel();
      _categorySubscription = _categoryCollection.snapshots().listen(
        (snapshot) {
          if (snapshot.docs.isNotEmpty) {
            final loaded = snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList();
            categories.assignAll(loaded);

            // Backfill missing or legacy v1 name_i18n on existing Firestore items
            for (final docData in loaded) {
              final id = (docData['id'] ?? '').toString();
              final name = (docData['name'] ?? '').toString().trim();
              final i18n = docData['name_i18n'];
              final needsV2 = i18n == null ||
                  i18n is! Map ||
                  i18n.isEmpty ||
                  i18n['v'] != DynamicTranslationService.i18nVersion;
              if (id.isNotEmpty &&
                  name.isNotEmpty &&
                  needsV2 &&
                  !_backfilledIds.contains(id)) {
                _backfilledIds.add(id);
                _translateAndPersistCategory(id, name);
              }
            }
          }
        },
        onError: (err) {
          if (kDebugMode) {
            print('Firestore categories stream error: $err');
          }
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error setting up categories stream: $e');
      }
    }
  }

  Future<void> _translateAndPersistCategory(String id, String name) async {
    final i18nMap = await DynamicTranslationService.translateAll(name);
    final index = categories.indexWhere((cat) => cat["id"] == id);
    if (index != -1 && (categories[index]["name"] ?? '').toString().trim() == name) {
      categories[index]["name_i18n"] = i18nMap;
      categories.refresh();
    }
    try {
      await _categoryCollection.doc(id).update({"name_i18n": i18nMap});
    } catch (e) {
      if (kDebugMode) {
        print('Error saving name_i18n to Firestore: $e');
      }
    }
  }

  void addCategory(String name, {bool status = true}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    _backfilledIds.add(id);
    final initialI18n = DynamicTranslationService.getCachedMap(trimmed) ??
        {
          "en": trimmed,
          "hi": trimmed,
          "gu": trimmed,
          "v": DynamicTranslationService.i18nVersion,
        };

    final newCategory = {
      "id": id,
      "name": trimmed,
      "name_i18n": initialI18n,
      "status": status,
    };
    categories.add(newCategory);

    try {
      await _categoryCollection.doc(id).set(newCategory);
    } catch (e) {
      if (kDebugMode) {
        print('Error adding category to Firestore: $e');
      }
    }

    unawaited(_translateAndPersistCategory(id, trimmed));
  }

  void editCategory(String id, String newName, {bool? status}) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    _backfilledIds.add(id);

    final initialI18n = DynamicTranslationService.getCachedMap(trimmed);
    final index = categories.indexWhere((cat) => cat["id"] == id);
    if (index != -1) {
      categories[index]["name"] = trimmed;
      if (initialI18n != null) {
        categories[index]["name_i18n"] = initialI18n;
      }
      if (status != null) {
        categories[index]["status"] = status;
      }
      categories.refresh();
    }

    try {
      final Map<String, dynamic> updateData = {"name": trimmed};
      if (initialI18n != null) {
        updateData["name_i18n"] = initialI18n;
      }
      if (status != null) {
        updateData["status"] = status;
      }
      await _categoryCollection.doc(id).update(updateData);
    } catch (e) {
      if (kDebugMode) {
        print('Error editing category in Firestore: $e');
      }
    }

    unawaited(_translateAndPersistCategory(id, trimmed));
  }

  void deleteCategory(String id) async {
    categories.removeWhere((cat) => cat["id"] == id);
    try {
      await _categoryCollection.doc(id).delete();
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting category from Firestore: $e');
      }
    }
  }

  void toggleStatus(String id) async {
    final index = categories.indexWhere((cat) => cat["id"] == id);
    if (index != -1) {
      final newStatus = !categories[index]["status"];
      categories[index]["status"] = newStatus;
      categories.refresh();

      try {
        await _categoryCollection.doc(id).update({"status": newStatus});
      } catch (e) {
        if (kDebugMode) {
          print('Error updating category status in Firestore: $e');
        }
      }
    }
  }
}
