import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'en.dart';
import 'hi.dart';
import 'gu.dart';

class TranslationService extends Translations {
  static const String _storageKey = 'app_language_code';
  static final GetStorage _storage = GetStorage();

  /// Supported app language codes
  static const List<String> supportedLanguages = ['en', 'hi', 'gu'];

  /// Reactive active language code for seamless Obx updates
  static final RxString currentLangRx = currentLangCode.obs;

  /// Returns the saved language code ('en', 'hi', 'gu'), or device language, or 'en'
  static String get currentLangCode {
    final saved = _storage.read(_storageKey)?.toString().trim();
    if (saved != null && supportedLanguages.contains(saved)) {
      return saved;
    }
    final deviceLang = Get.deviceLocale?.languageCode;
    if (deviceLang != null && supportedLanguages.contains(deviceLang)) {
      return deviceLang;
    }
    return 'en';
  }

  /// Initial locale loaded at app startup
  static Locale get locale => _localeFromCode(currentLangCode);
  static const fallbackLocale = Locale('en', 'US');

  static Locale _localeFromCode(String code) {
    switch (code) {
      case 'hi':
        return const Locale('hi', 'IN');
      case 'gu':
        return const Locale('gu', 'IN');
      case 'en':
      default:
        return const Locale('en', 'US');
    }
  }

  @override
  Map<String, Map<String, String>> get keys => {
        'en_US': en,
        'hi_IN': hi,
        'gu_IN': gu,
      };

  static void changeLocale(String langCode) {
    final normalized = supportedLanguages.contains(langCode) ? langCode : 'en';
    _storage.write(_storageKey, normalized);
    currentLangRx.value = normalized;
    Get.updateLocale(_localeFromCode(normalized));
  }
}
