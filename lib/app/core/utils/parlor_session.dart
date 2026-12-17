import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class ParlorSession {
  static final GetStorage _storage = GetStorage();

  /// Returns the current parlor's gender type: 'Female', 'Male', or 'Unisex'
  static String get parlorGender {
    final g = _storage.read('parlorGender');
    if (g != null && g.toString().trim().isNotEmpty) {
      return g.toString().trim();
    }
    return 'Female';
  }

  static bool get isFemale => parlorGender.toLowerCase() == 'female';
  static bool get isMale => parlorGender.toLowerCase() == 'male';
  static bool get isUnisex => parlorGender.toLowerCase() == 'unisex';

  /// Returns the dynamic translation key for bridal/groom orders flow
  static String get bridalFlowKey {
    if (isMale) return 'groom_orders';
    if (isUnisex) return 'bridal_and_groom_orders';
    return 'bridal_orders';
  }

  /// Returns localized display title for bridal/groom flow
  static String get bridalFlowDefaultTitle => bridalFlowKey.tr;

  /// Returns localized badge title for profile & status
  static String get parlorTypeBadgeText {
    if (isMale) return 'gents_salon'.tr;
    if (isUnisex) return 'unisex_salon'.tr;
    return 'ladies_parlor'.tr;
  }

  /// Dynamic hint for adding new services
  static String get serviceNameHint {
    if (isMale) return 'service_hint_male'.tr;
    if (isUnisex) return 'service_hint_unisex'.tr;
    return 'service_hint_female'.tr;
  }

  /// Dynamic subtitle for services menu
  static String get serviceSubtitle {
    if (isMale) return 'service_subtitle_male'.tr;
    if (isUnisex) return 'service_subtitle_unisex'.tr;
    return 'service_subtitle_female'.tr;
  }
}
