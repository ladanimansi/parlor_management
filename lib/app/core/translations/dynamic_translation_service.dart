import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:translator/translator.dart';
import 'translation_service.dart';

/// Handles free phonetic transliteration & caching (`en`, `hi`, `gu`) for
/// dynamic user-entered data (Services, Products, Categories, etc.).
///
/// Instead of translating literal dictionary meanings (e.g., turning "Manicure Pedicure"
/// into "હાથ અને પગની સફાઈ"), it renders salon & product names phonetically in
/// Gujarati (`મેનિક્યોર પેડિક્યોર`) and Hindi (`मेनीक्योर पेडीक्योर`) script.
class DynamicTranslationService {
  DynamicTranslationService._();

  static const String _cacheStorageKey = 'dynamic_translations_cache_v2';
  static const String i18nVersion = 'phonetic_v2';
  static final GetStorage _storage = GetStorage();
  static final GoogleTranslator _translator = GoogleTranslator();

  /// Tracks in-flight transliteration requests so identical strings aren't fetched twice
  static final Set<String> _inFlightKeys = <String>{};

  /// Observable counter incremented whenever a new transliteration enters cache
  static final RxInt cacheVersion = 0.obs;

  /// Built-in offline phonetic glossary for preset salon services & categories
  static const Map<String, Map<String, String>> _builtInGlossary = {
    'hair cut': {'en': 'Hair Cut', 'hi': 'हेयर कट', 'gu': 'હેર કટ'},
    'haircut': {'en': 'Haircut', 'hi': 'हेयरकट', 'gu': 'હેરકટ'},
    'hair cut & styling': {'en': 'Hair Cut & Styling', 'hi': 'हेयर कट & स्टाइलिंग', 'gu': 'હેર કટ & સ્ટાઇલિંગ'},
    'hair cut & blow dry': {'en': 'Hair Cut & Blow Dry', 'hi': 'हेयर कट & ब्लो ड्राई', 'gu': 'હેર કટ & બ્લો ડ્રાય'},
    'classic haircut & blow dry': {'en': 'Classic Haircut & Blow Dry', 'hi': 'क्लासिक हेयरकट & ब्लो ड्राई', 'gu': 'ક્લાસિક હેરકટ & બ્લો ડ્રાય'},
    'beard trim': {'en': 'Beard Trim', 'hi': 'बियर्ड ट्रिम', 'gu': 'બિયર્ડ ટ્રિમ'},
    'beard trim & shape': {'en': 'Beard Trim & Shape', 'hi': 'बियर्ड ट्रिम & शेप', 'gu': 'બિયર્ડ ટ્રિમ & શેપ'},
    'royal shave': {'en': 'Royal Shave', 'hi': 'रॉयल शेव', 'gu': 'રોયલ શેવ'},
    'royal hot towel shave': {'en': 'Royal Hot Towel Shave', 'hi': 'रॉयल हॉट टॉवल शेव', 'gu': 'રોયલ હોટ ટોવેલ શેવ'},
    'head massage': {'en': 'Head Massage', 'hi': 'हेड मसाज', 'gu': 'હેડ મસાજ'},
    'head oil massage': {'en': 'Head Oil Massage', 'hi': 'हेड ऑयल मसाज', 'gu': 'હેડ ઓઇલ મસાજ'},
    'head massage with oil': {'en': 'Head Massage with Oil', 'hi': 'हेड मसाज विद ऑयल', 'gu': 'હેડ મસાજ વિથ ઓઇલ'},
    'd-tan pack': {'en': 'D-Tan Pack', 'hi': 'डी-टैन पैक', 'gu': 'ડી-ટેન પેક'},
    'd-tan face treatment': {'en': 'D-Tan Face Treatment', 'hi': 'डी-टैन फेस ट्रीटमेंट', 'gu': 'ડી-ટેન ફેસ ટ્રીટમેન્ટ'},
    'd-tan face glow pack': {'en': 'D-Tan Face Glow Pack', 'hi': 'डी-टैन फेस ग्लो पैक', 'gu': 'ડી-ટેન ફેસ ગ્લો પેક'},
    'd-tan & bleach treatment': {'en': 'D-Tan & Bleach Treatment', 'hi': 'डी-टैन & ब्लीच ट्रीटमेंट', 'gu': 'ડી-ટેન & બ્લીચ ટ્રીટમેન્ટ'},
    'full face d-tan & bleach': {'en': 'Full Face D-Tan & Bleach', 'hi': 'फुल फेस डी-टैन & ब्लीच', 'gu': 'ફુલ ફેસ ડી-ટેન & બ્લીચ'},
    'diamond bleach & d-tan': {'en': 'Diamond Bleach & D-Tan', 'hi': 'डायमंड ब्लीच & डी-टैन', 'gu': 'ડાયમંડ બ્લીચ & ડી-ટેન'},
    'gold facial': {'en': 'Gold Facial', 'hi': 'गोल्ड फेशियल', 'gu': 'ગોલ્ડ ફેશિયલ'},
    'gold facial care': {'en': 'Gold Facial Care', 'hi': 'गोल्ड फेशियल केयर', 'gu': 'ગોલ્ડ ફેશિયલ કેર'},
    'gold radiance facial': {'en': 'Gold Radiance Facial', 'hi': 'गोल्ड रेडियंस फेशियल', 'gu': 'ગોલ્ડ રેડિયન્સ ફેશિયલ'},
    'fruit facial': {'en': 'Fruit Facial', 'hi': 'फ्रूट फेशियल', 'gu': 'ફ્રૂટ ફેશિયલ'},
    'fruit cleanup': {'en': 'Fruit Cleanup', 'hi': 'फ्रूट क्लीनअप', 'gu': 'ફ્રૂટ ક્લીનઅપ'},
    'fruit glow cleanup': {'en': 'Fruit Glow Cleanup', 'hi': 'फ्रूट ग्लो क्लीनअप', 'gu': 'ફ્રૂટ ગ્લો ક્લીનઅપ'},
    'fruit cleanup & glow': {'en': 'Fruit Cleanup & Glow', 'hi': 'फ्रूट क्लीनअप & ग्लो', 'gu': 'ફ્રૂટ ક્લીનઅપ & ગ્લો'},
    'fruit cleanup & d-tan': {'en': 'Fruit Cleanup & D-Tan', 'hi': 'फ्रूट क्लीनअप & डी-टैन', 'gu': 'ફ્રૂટ ક્લીનઅપ & ડી-ટેન'},
    'hair color': {'en': 'Hair Color', 'hi': 'हेयर कलर', 'gu': 'હેર કલર'},
    'hair color / dye': {'en': 'Hair Color / Dye', 'hi': 'हेयर कलर / डाई', 'gu': 'હેર કલર / ડાઈ'},
    'hair color / highlights': {'en': 'Hair Color / Highlights', 'hi': 'हेयर कलर / हाइलाइट्स', 'gu': 'હેર કલર / હાઇલાઇટ્સ'},
    'hair coloring / highlights': {'en': 'Hair Coloring / Highlights', 'hi': 'हेयर कलरिंग / हाइलाइट्स', 'gu': 'હેર કલરિંગ / હાઇલાઇટ્સ'},
    'hair color & highlights': {'en': 'Hair Color & Highlights', 'hi': 'हेयर कलर & हाइलाइट्स', 'gu': 'હેર કલર & હાઇલાઇટ્સ'},
    'hair spa': {'en': 'Hair Spa', 'hi': 'हेयर स्पा', 'gu': 'હેર સ્પા'},
    'hair spa & conditioning': {'en': 'Hair Spa & Conditioning', 'hi': 'हेयर स्पा & कंडीशनिंग', 'gu': 'હેર સ્પા & કન્ડિશનિંગ'},
    'hair spa & deep conditioning': {'en': 'Hair Spa & Deep Conditioning', 'hi': 'हेयर स्पा & डीप कंडीशनिंग', 'gu': 'હેર સ્પા & ડીપ કન્ડિશનિંગ'},
    'hair spa & scalp care': {'en': 'Hair Spa & Scalp Care', 'hi': 'हेयर स्पा & स्कैल्प केयर', 'gu': 'હેર સ્પા & સ્કાલ્પ કેર'},
    'hair spa & scalp massage': {'en': 'Hair Spa & Scalp Massage', 'hi': 'हेयर स्पा & स्कैल्प मसाज', 'gu': 'હેર સ્પા & સ્કાલ્પ મસાજ'},
    'eyebrow': {'en': 'Eyebrow', 'hi': 'आइब्रो', 'gu': 'આઈબ્રો'},
    'threading': {'en': 'Threading', 'hi': 'थ्रेडिंग', 'gu': 'થ્રેડિંગ'},
    'eyebrow & upper lip threading': {'en': 'Eyebrow & Upper Lip Threading', 'hi': 'आइब्रो & अपर लिप थ्रेडिंग', 'gu': 'આઈબ્રો & અપર લિપ થ્રેડિંગ'},
    'waxing': {'en': 'Waxing', 'hi': 'वैक्सिंग', 'gu': 'વેક્સિંગ'},
    'full waxing': {'en': 'Full Waxing', 'hi': 'फुल वैक्सिंग', 'gu': 'ફુલ વેક્સિંગ'},
    'full arms & legs waxing': {'en': 'Full Arms & Legs Waxing', 'hi': 'फुल आर्म्स & लेग्स वैक्सिंग', 'gu': 'ફુલ આર્મ્સ & લેગ્સ વેક્સિંગ'},
    'waxing & threading': {'en': 'Waxing & Threading', 'hi': 'वैक्सिंग & थ्रेडिंग', 'gu': 'વેક્સિંગ & થ્રેડિંગ'},
    'manicure pedicure': {'en': 'Manicure Pedicure', 'hi': 'मेनीक्योर पेडीक्योर', 'gu': 'મેનિક્યોર પેડિક્યોર'},
    'manicure & pedicure': {'en': 'Manicure & Pedicure', 'hi': 'मेनीक्योर & पेडीक्योर', 'gu': 'મેનિક્યોર & પેડિક્યોર'},
    'menucure pedicure': {'en': 'Menucure Pedicure', 'hi': 'मेनीक्योर पेडीक्योर', 'gu': 'મેનિક્યોર પેડિક્યોર'},
    'nail art & gel extensions': {'en': 'Nail Art & Gel Extensions', 'hi': 'नेल आर्ट & जेल एक्सटेंशन', 'gu': 'નેઇલ આર્ટ & જેલ એક્સટેન્શન'},
    'bridal glow': {'en': 'Bridal Glow', 'hi': 'ब्राइडल ग्लो', 'gu': 'બ્રાઇડલ ગ્લો'},
    'bridal special glow pack': {'en': 'Bridal Special Glow Pack', 'hi': 'ब्राइडल स्पेशल ग्लो पैक', 'gu': 'બ્રાઇડલ સ્પેશિયલ ગ્લો પેક'},
    'bridal pre-wedding package': {'en': 'Bridal Pre-Wedding Package', 'hi': 'ब्राइडल प्री-वेडिंग पैकेज', 'gu': 'બ્રાઇડલ પ્રી-વેડિંગ પેકેજ'},
    'groom package': {'en': 'Groom Package', 'hi': 'ग्रूम पैकेज', 'gu': 'ગ્રૂમ પેકેજ'},
    'groom special package': {'en': 'Groom Special Package', 'hi': 'ग्रूम स्पेशल पैकेज', 'gu': 'ગ્રૂમ સ્પેશિયલ પેકેજ'},
    'groom special royal package': {'en': 'Groom Special Royal Package', 'hi': 'ग्रूम स्पेशल रॉयल पैकेज', 'gu': 'ગ્રૂમ સ્પેશિયલ રોયલ પેકેજ'},
    'bridal & groom complete combo': {'en': 'Bridal & Groom Complete Combo', 'hi': 'ब्राइडल & ग्रूम कंप्लीट कॉम्बो', 'gu': 'બ્રાઇડલ & ગ્રૂમ કમ્પ્લીટ કોમ્બો'},
    // Categories
    'hair': {'en': 'Hair', 'hi': 'हेयर', 'gu': 'હેર'},
    'skin care': {'en': 'Skin Care', 'hi': 'स्किन केयर', 'gu': 'સ્કિન કેર'},
    'beard & shave': {'en': 'Beard & Shave', 'hi': 'बियर्ड & शेव', 'gu': 'બિયર્ડ & શેવ'},
    'nail care': {'en': 'Nail Care', 'hi': 'नेल केयर', 'gu': 'નેઇલ કેર'},
    'bridal': {'en': 'Bridal', 'hi': 'ब्राइडल', 'gu': 'બ્રાઇડલ'},
    'groom': {'en': 'Groom', 'hi': 'ग्रूम', 'gu': 'ગ્રૂમ'},
    'bridal & groom': {'en': 'Bridal & Groom', 'hi': 'ब्राइडल & ग्रूम', 'gu': 'બ્રાઇડલ & ગ્રૂમ'},
    'women': {'en': 'Women', 'hi': 'वुमन', 'gu': 'વુમન'},
    'men': {'en': 'Men', 'hi': 'मेन', 'gu': 'મેન'},
    'all': {'en': 'All', 'hi': 'ऑल', 'gu': 'ઓલ'},
  };

  /// Word-level phonetic salon dictionary for instant offline script conversion
  static const Map<String, Map<String, String>> _salonWordMap = {
    'hair': {'hi': 'हेयर', 'gu': 'હેર'},
    'haircut': {'hi': 'हेयरकट', 'gu': 'હેરકટ'},
    'cut': {'hi': 'कट', 'gu': 'કટ'},
    'cutting': {'hi': 'कटिंग', 'gu': 'કટિંગ'},
    'spa': {'hi': 'स्पा', 'gu': 'સ્પા'},
    'facial': {'hi': 'फेशियल', 'gu': 'ફેશિયલ'},
    'feacial': {'hi': 'फेशियल', 'gu': 'ફેશિયલ'},
    'feshial': {'hi': 'फेशियल', 'gu': 'ફેશિયલ'},
    'manicure': {'hi': 'मेनीक्योर', 'gu': 'મેનિક્યોર'},
    'menicure': {'hi': 'मेनीक्योर', 'gu': 'મેનિક્યોર'},
    'menucure': {'hi': 'मेनीक्योर', 'gu': 'મેનિક્યોર'},
    'manucure': {'hi': 'मेनीक्योर', 'gu': 'મેનિક્યોર'},
    'pedicure': {'hi': 'पेडीक्योर', 'gu': 'પેડિક્યોર'},
    'padicure': {'hi': 'पेडीक्योर', 'gu': 'પેડિક્યોર'},
    'pedecure': {'hi': 'पेडीक्योर', 'gu': 'પેડિક્યોર'},
    'care': {'hi': 'केयर', 'gu': 'કેર'},
    'skin': {'hi': 'स्किन', 'gu': 'સ્કિન'},
    'clean': {'hi': 'क्लीन', 'gu': 'ક્લીન'},
    'cleanup': {'hi': 'क्लीनअप', 'gu': 'ક્લીનઅપ'},
    'clenup': {'hi': 'क्लीनअप', 'gu': 'ક્લીનઅપ'},
    'bleach': {'hi': 'ब्लीच', 'gu': 'બ્લીચ'},
    'blich': {'hi': 'ब्लीच', 'gu': 'બ્લીચ'},
    'blech': {'hi': 'ब्लीच', 'gu': 'બ્લીચ'},
    'dtan': {'hi': 'डी-टैन', 'gu': 'ડી-ટેન'},
    'detan': {'hi': 'डी-टैन', 'gu': 'ડી-ટેન'},
    'd-tan': {'hi': 'डी-टैन', 'gu': 'ડી-ટેન'},
    'tan': {'hi': 'टैन', 'gu': 'ટેન'},
    'wax': {'hi': 'वैक्स', 'gu': 'વેક્સ'},
    'waxing': {'hi': 'वैक्सिंग', 'gu': 'વેક્સિંગ'},
    'wexing': {'hi': 'वैक्सिंग', 'gu': 'વેક્સિંગ'},
    'thread': {'hi': 'थ्रेड', 'gu': 'થ્રેડ'},
    'threading': {'hi': 'थ्रेडिंग', 'gu': 'થ્રેડિંગ'},
    'threding': {'hi': 'थ्रेडिंग', 'gu': 'થ્રેડિંગ'},
    'eyebrow': {'hi': 'आइब्रो', 'gu': 'આઈબ્રો'},
    'eyebrows': {'hi': 'आइब्रोज़', 'gu': 'આઈબ્રોઝ'},
    'eyebro': {'hi': 'आइब्रो', 'gu': 'આઈબ્રો'},
    'upper': {'hi': 'अपर', 'gu': 'અપર'},
    'lip': {'hi': 'लिप', 'gu': 'લિપ'},
    'lips': {'hi': 'लिप्स', 'gu': 'લિપ્સ'},
    'beard': {'hi': 'बियर्ड', 'gu': 'બિયર્ડ'},
    'trim': {'hi': 'ट्रिम', 'gu': 'ટ્રિમ'},
    'trimming': {'hi': 'ट्रिमिंग', 'gu': 'ટ્રિમિંગ'},
    'shave': {'hi': 'शेव', 'gu': 'શેવ'},
    'shaving': {'hi': 'शेविंग', 'gu': 'શેવિંગ'},
    'massage': {'hi': 'मसाज', 'gu': 'મસાજ'},
    'masage': {'hi': 'मसाज', 'gu': 'મસાજ'},
    'head': {'hi': 'हेड', 'gu': 'હેડ'},
    'oil': {'hi': 'ऑयल', 'gu': 'ઓઇલ'},
    'color': {'hi': 'कलर', 'gu': 'કલર'},
    'colour': {'hi': 'कलर', 'gu': 'કલર'},
    'coloring': {'hi': 'कलरिंग', 'gu': 'કલરિંગ'},
    'dye': {'hi': 'डाई', 'gu': 'ડાઈ'},
    'highlights': {'hi': 'हाइलाइट्स', 'gu': 'હાઇલાઇટ્સ'},
    'highlight': {'hi': 'हाइलाइट', 'gu': 'હાઇલાઇટ'},
    'global': {'hi': 'ग्लोबल', 'gu': 'ગ્લોબલ'},
    'balayage': {'hi': 'बालायाज', 'gu': 'બાલાયાજ'},
    'keratin': {'hi': 'केराटिन', 'gu': 'કેરાટિન'},
    'smoothening': {'hi': 'स्मूदनिंग', 'gu': 'સ્મૂધનિંગ'},
    'straightening': {'hi': 'स्ट्रेटनिंग', 'gu': 'સ્ટ્રેટનિંગ'},
    'rebonding': {'hi': 'रीबॉन्डिंग', 'gu': 'રીબોન્ડિંગ'},
    'botox': {'hi': 'बोटॉक्स', 'gu': 'બોટોક્સ'},
    'hydra': {'hi': 'हाइड्रा', 'gu': 'હાઇડ્રા'},
    'gold': {'hi': 'गोल्ड', 'gu': 'ગોલ્ડ'},
    'diamond': {'hi': 'डायमंड', 'gu': 'ડાયમંડ'},
    'pearl': {'hi': 'पर्ल', 'gu': 'પર્લ'},
    'silver': {'hi': 'सिल्वर', 'gu': 'સિલ્વર'},
    'platinum': {'hi': 'प्लैटिनम', 'gu': 'પ્લેટિનમ'},
    'fruit': {'hi': 'फ्रूट', 'gu': 'ફ્રૂટ'},
    'papaya': {'hi': 'पपाया', 'gu': 'પપૈયા'},
    'charcoal': {'hi': 'चारकोल', 'gu': 'ચારકોલ'},
    'aloe': {'hi': 'एलो', 'gu': 'એલો'},
    'vera': {'hi': 'वेरा', 'gu': 'વેરા'},
    'rose': {'hi': 'रोज़', 'gu': 'રોઝ'},
    'herbal': {'hi': 'हर्बल', 'gu': 'હર્બલ'},
    'ayurvedic': {'hi': 'आयुर्वेदिक', 'gu': 'આયુર્વેદિક'},
    'kit': {'hi': 'किट', 'gu': 'કિટ'},
    'serum': {'hi': 'सीरम', 'gu': 'સીરમ'},
    'shampoo': {'hi': 'शैम्पू', 'gu': 'શેમ્પૂ'},
    'conditioner': {'hi': 'कंडीशनर', 'gu': 'કન્ડિશનર'},
    'conditioning': {'hi': 'कंडीशनिंग', 'gu': 'કન્ડિશનિંગ'},
    'mask': {'hi': 'मास्क', 'gu': 'માસ્ક'},
    'pack': {'hi': 'पैक', 'gu': 'પેક'},
    'scrub': {'hi': 'स्क्रब', 'gu': 'સ્ક્રબ'},
    'cream': {'hi': 'क्रीम', 'gu': 'ક્રીમ'},
    'lotion': {'hi': 'लोशन', 'gu': 'લોશન'},
    'gel': {'hi': 'जेल', 'gu': 'જેલ'},
    'nail': {'hi': 'नेल', 'gu': 'નેઇલ'},
    'nails': {'hi': 'नेल्स', 'gu': 'નેઇલ્સ'},
    'art': {'hi': 'आर्ट', 'gu': 'આર્ટ'},
    'extension': {'hi': 'एक्सटेंशन', 'gu': 'એક્સટેન્શન'},
    'extensions': {'hi': 'एक्सटेंशन्स', 'gu': 'એક્સટેન્શન્સ'},
    'polish': {'hi': 'पॉलिश', 'gu': 'પોલિશ'},
    'bridal': {'hi': 'ब्राइडल', 'gu': 'બ્રાઇડલ'},
    'bride': {'hi': 'ब्राइड', 'gu': 'બ્રાઇડ'},
    'groom': {'hi': 'ग्रूम', 'gu': 'ગ્રૂમ'},
    'makeup': {'hi': 'मेकअप', 'gu': 'મેકઅપ'},
    'party': {'hi': 'पार्टी', 'gu': 'પાર્ટી'},
    'hd': {'hi': 'एचडी', 'gu': 'એચડી'},
    'airbrush': {'hi': 'एयरब्रश', 'gu': 'એરબ્રશ'},
    'mehndi': {'hi': 'मेहंदी', 'gu': 'મહેંદી'},
    'mehendi': {'hi': 'मेहंदी', 'gu': 'મહેંદી'},
    'saree': {'hi': 'साड़ी', 'gu': 'સાડી'},
    'draping': {'hi': 'ड्रेपिंग', 'gu': 'ડ્રેપિંગ'},
    'combo': {'hi': 'कॉम्बो', 'gu': 'કોમ્બો'},
    'package': {'hi': 'पैकेज', 'gu': 'પેકેજ'},
    'royal': {'hi': 'रॉयल', 'gu': 'રોયલ'},
    'special': {'hi': 'स्पेशल', 'gu': 'સ્પેશિયલ'},
    'classic': {'hi': 'क्लासिक', 'gu': 'ક્લાસિક'},
    'basic': {'hi': 'बेसिक', 'gu': 'બેઝિક'},
    'advance': {'hi': 'एडवांस', 'gu': 'એડવાન્સ'},
    'full': {'hi': 'फुल', 'gu': 'ફુલ'},
    'half': {'hi': 'हाफ', 'gu': 'હાફ'},
    'face': {'hi': 'फेस', 'gu': 'ફેસ'},
    'hand': {'hi': 'हैंड', 'gu': 'હેન્ડ'},
    'hands': {'hi': 'हैंड्स', 'gu': 'હેન્ડ્સ'},
    'leg': {'hi': 'लेग', 'gu': 'લેગ'},
    'legs': {'hi': 'लेग्स', 'gu': 'લેગ્સ'},
    'arm': {'hi': 'आर्म', 'gu': 'આર્મ'},
    'arms': {'hi': 'आर्म्स', 'gu': 'આર્મ્સ'},
    'underarms': {'hi': 'अंडरआर्म्स', 'gu': 'અંડરઆર્મ્સ'},
    'underarm': {'hi': 'अंडरआर्म', 'gu': 'અંડરઆર્મ'},
    'bikini': {'hi': 'बिकिनी', 'gu': 'બિકિની'},
    'body': {'hi': 'बॉडी', 'gu': 'બોડી'},
    'back': {'hi': 'बैक', 'gu': 'બેક'},
    'neck': {'hi': 'नेक', 'gu': 'નેક'},
    'foot': {'hi': 'फुट', 'gu': 'ફૂટ'},
    'glow': {'hi': 'ग्लो', 'gu': 'ગ્લો'},
    'radiance': {'hi': 'रेडियंस', 'gu': 'રેડિયન્સ'},
    'scalp': {'hi': 'स्कैल्प', 'gu': 'સ્કાલ્પ'},
    'wash': {'hi': 'वॉश', 'gu': 'વોશ'},
    'blow': {'hi': 'ब्लो', 'gu': 'બ્લો'},
    'dry': {'hi': 'ड्राई', 'gu': 'ડ્રાય'},
    'styling': {'hi': 'स्टाइलिंग', 'gu': 'સ્ટાઇલિંગ'},
    'style': {'hi': 'स्टाइल', 'gu': 'સ્ટાઇલ'},
    'setting': {'hi': 'सेटिंग', 'gu': 'સેટિંગ'},
    'curl': {'hi': 'कर्ल', 'gu': 'કર્લ'},
    'curls': {'hi': 'कर्ल्स', 'gu': 'કર્લ્સ'},
    'ironing': {'hi': 'आयरनिंग', 'gu': 'આયર્નિંગ'},
    'treatment': {'hi': 'ट्रीटमेंट', 'gu': 'ટ્રીટમેન્ટ'},
    'service': {'hi': 'सर्विस', 'gu': 'સર્વિસ'},
    'services': {'hi': 'सर्विसेस', 'gu': 'સર્વિસિસ'},
    'hot': {'hi': 'हॉट', 'gu': 'હોટ'},
    'towel': {'hi': 'टॉवल', 'gu': 'ટોવેલ'},
    'shape': {'hi': 'शेप', 'gu': 'શેપ'},
    'deep': {'hi': 'डीप', 'gu': 'ડીપ'},
    'complete': {'hi': 'कंप्लीट', 'gu': 'કમ્પ્લીટ'},
    'with': {'hi': 'विद', 'gu': 'વિથ'},
    'for': {'hi': 'फॉर', 'gu': 'ફોર'},
    'and': {'hi': 'और', 'gu': 'અને'},
    'pre-wedding': {'hi': 'प्री-वेडिंग', 'gu': 'પ્રી-વેડિંગ'},
    'men': {'hi': 'मेन', 'gu': 'મેન'},
    'women': {'hi': 'वुमन', 'gu': 'વુમન'},
    'kids': {'hi': 'किड्स', 'gu': 'કિડ્સ'},
    'unisex': {'hi': 'यूनिसेक्स', 'gu': 'યુનિસેક્સ'},
    'all': {'hi': 'ऑल', 'gu': 'ઓલ'},
    'general': {'hi': 'जनरल', 'gu': 'જનરલ'},
    'rica': {'hi': 'रीका', 'gu': 'રીકા'},
    'chocolate': {'hi': 'चॉकलेट', 'gu': 'ચોકલેટ'},
    'honey': {'hi': 'हनी', 'gu': 'હની'},
    'coffee': {'hi': 'कॉफी', 'gu': 'કોફી'},
    'o3': {'hi': 'ओ3', 'gu': 'ઓ3'},
    'lotus': {'hi': 'लोटस', 'gu': 'લોટસ'},
    'loreal': {'hi': 'लोरियल', 'gu': 'લોરિયલ'},
    'matrix': {'hi': 'मैट्रिक्स', 'gu': 'મેટ્રિક્સ'},
    'vlcc': {'hi': 'वीएलसीसी', 'gu': 'વીએલસીસી'},
    'shahnaz': {'hi': 'शहनाज़', 'gu': 'શહનાઝ'},
  };

  static String _normalize(String text) => text.trim().toLowerCase();

  static Map<String, dynamic> _readCache() {
    final raw = _storage.read(_cacheStorageKey);
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return <String, dynamic>{};
  }

  static void _writeToCache(String key, Map<String, String> translations) {
    final cache = _readCache();
    cache[key] = translations;
    _storage.write(_cacheStorageKey, cache);
    cacheVersion.value++;
  }

  static Map<String, String>? getCachedMap(String originalText) {
    final norm = _normalize(originalText);
    if (norm.isEmpty) return null;

    if (_builtInGlossary.containsKey(norm)) {
      return {
        ..._builtInGlossary[norm]!,
        'v': i18nVersion,
      };
    }

    final cache = _readCache();
    final entry = cache[norm];
    if (entry is Map && entry['v'] == i18nVersion) {
      return entry.map((k, v) => MapEntry(k.toString(), v.toString()));
    }
    return null;
  }

  /// Synchronously gets the best phonetic localized display string for dynamic text.
  static String translate(
    String originalText, {
    Map<String, dynamic>? i18nMap,
    bool autoTranslateIfMissing = true,
  }) {
    final trimmed = originalText.trim();
    if (trimmed.isEmpty) return '';

    final lang = TranslationService.currentLangRx.value;
    final _ = cacheVersion.value;

    // 1. Check built-in salon glossary first for guaranteed clean script
    final norm = _normalize(trimmed);
    if (_builtInGlossary.containsKey(norm)) {
      final val = _builtInGlossary[norm]![lang];
      if (val != null && val.isNotEmpty) return val;
    }

    // 2. Check Firestore i18n map ONLY if it uses phonetic_v2
    if (i18nMap != null &&
        i18nMap['v'] == i18nVersion &&
        i18nMap[lang] != null) {
      final val = i18nMap[lang].toString().trim();
      if (val.isNotEmpty) return val;
    }

    // 3. Check Local v2 Cache
    final cached = getCachedMap(trimmed);
    if (cached != null && (cached[lang]?.trim().isNotEmpty ?? false)) {
      return cached[lang]!.trim();
    }

    // 4. Synchronously resolve known salon words immediately if every word is in _salonWordMap
    if (lang == 'hi' || lang == 'gu') {
      final syncQuick = _tryQuickWordMap(trimmed, lang);
      if (syncQuick != null) {
        return syncQuick;
      }
    } else if (lang == 'en' && _isMostlyAscii(trimmed)) {
      return trimmed;
    }

    // 5. Trigger background phonetic transliteration for unknown words
    if (autoTranslateIfMissing) {
      _queueBackgroundTransliteration(trimmed);
    }

    return trimmed;
  }

  static bool _isMostlyAscii(String text) {
    return RegExp(r'^[\x00-\x7F]+$').hasMatch(text);
  }

  /// Tries instant offline word-by-word conversion when all words exist in `_salonWordMap`.
  static String? _tryQuickWordMap(String text, String lang) {
    final parts = RegExp(r'([A-Za-z0-9\-]+|[^A-Za-z0-9\-]+)')
        .allMatches(text)
        .map((m) => m.group(0)!)
        .toList();
    if (parts.isEmpty) return null;

    final buffer = StringBuffer();
    for (final part in parts) {
      if (RegExp(r'^[A-Za-z\-]+$').hasMatch(part)) {
        final mapped = _salonWordMap[part.toLowerCase()]?[lang];
        if (mapped == null) {
          return null; // Unknown word needs async Google Input Tools
        }
        buffer.write(mapped);
      } else {
        buffer.write(part);
      }
    }
    return buffer.toString();
  }

  /// Transliterates `text` phonetically into `en`, `hi`, and `gu` using salon glossary,
  /// word map, and Google Input Tools (NOT literal dictionary translation).
  static Future<Map<String, String>> translateAll(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const {'en': '', 'hi': '', 'gu': '', 'v': i18nVersion};
    }

    final norm = _normalize(trimmed);

    if (_builtInGlossary.containsKey(norm)) {
      final glossaryMap = {
        ..._builtInGlossary[norm]!,
        'v': i18nVersion,
      };
      _writeToCache(norm, glossaryMap);
      return glossaryMap;
    }

    final cached = getCachedMap(trimmed);
    if (cached != null &&
        cached['v'] == i18nVersion &&
        (cached['en']?.isNotEmpty ?? false) &&
        (cached['hi']?.isNotEmpty ?? false) &&
        (cached['gu']?.isNotEmpty ?? false)) {
      return cached;
    }

    final bool isAscii = _isMostlyAscii(trimmed);
    final bool hasGujarati = RegExp(r'[\u0A80-\u0AFF]').hasMatch(trimmed);
    final bool hasHindi = RegExp(r'[\u0900-\u097F]').hasMatch(trimmed);

    final String enVal = isAscii
        ? trimmed
        : await _translateToEnglishFallback(trimmed);

    final results = await Future.wait<String>([
      hasHindi ? Future.value(trimmed) : _transliteratePhrase(enVal, 'hi'),
      hasGujarati ? Future.value(trimmed) : _transliteratePhrase(enVal, 'gu'),
    ]);

    final map = <String, String>{
      'en': isAscii ? trimmed : enVal,
      'hi': hasHindi ? trimmed : (results[0].isNotEmpty ? results[0] : trimmed),
      'gu': hasGujarati ? trimmed : (results[1].isNotEmpty ? results[1] : trimmed),
      'v': i18nVersion,
    };

    _writeToCache(norm, map);
    return map;
  }

  static Future<String> _translateToEnglishFallback(String text) async {
    try {
      final res = await _translator
          .translate(text, from: 'auto', to: 'en')
          .timeout(const Duration(seconds: 5));
      return res.text.trim().isNotEmpty ? res.text.trim() : text;
    } catch (_) {
      return text;
    }
  }

  /// Converts a phrase word-by-word using `_salonWordMap` first, then Google Input Tools
  /// phonetic transliteration (`hi-t-i0-und` / `gu-t-i0-und`) for unknown words.
  static Future<String> _transliteratePhrase(String text, String lang) async {
    final tokens = RegExp(r'([A-Za-z0-9\-]+|[^A-Za-z0-9\-]+)')
        .allMatches(text)
        .map((m) => m.group(0)!)
        .toList();

    final out = StringBuffer();
    for (final token in tokens) {
      if (RegExp(r'^[A-Za-z\-]+$').hasMatch(token)) {
        final lower = token.toLowerCase();
        final dictHit = _salonWordMap[lower]?[lang];
        if (dictHit != null) {
          out.write(dictHit);
        } else {
          final phonetic = await _googleInputToolsTransliterate(lower, lang);
          out.write(phonetic ?? _fallbackPhoneticWord(lower, lang));
        }
      } else {
        out.write(token);
      }
    }
    return out.toString().trim();
  }

  /// Calls Google Input Tools phonetic API (free, no API key required).
  /// Example: "balayage" -> "બાલાયાજ" (gu) / "बालायाज" (hi)
  static Future<String?> _googleInputToolsTransliterate(String word, String lang) async {
    final cleanWord = word.replaceAll('-', '').trim();
    if (cleanWord.isEmpty) return null;

    final itc = lang == 'gu' ? 'gu-t-i0-und' : 'hi-t-i0-und';
    final uri = Uri.https('inputtools.google.com', '/request', {
      'text': cleanWord,
      'itc': itc,
      'num': '1',
      'cp': '0',
      'cs': '1',
      'ie': 'utf-8',
      'oe': 'utf-8',
    });

    final client = HttpClient();
    try {
      client.connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 4));
      final res = await req.close().timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        if (decoded is List &&
            decoded.length >= 2 &&
            decoded[0] == 'SUCCESS' &&
            decoded[1] is List &&
            (decoded[1] as List).isNotEmpty) {
          final firstItem = decoded[1][0];
          if (firstItem is List &&
              firstItem.length >= 2 &&
              firstItem[1] is List &&
              (firstItem[1] as List).isNotEmpty) {
            final result = firstItem[1][0].toString().trim();
            if (result.isNotEmpty) return result;
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Google Input Tools transliteration fallback for "$word": $e');
      }
    } finally {
      client.close(force: true);
    }
    return null;
  }

  /// Minimal offline rule-based fallback if completely offline and word is unknown
  static String _fallbackPhoneticWord(String word, String lang) {
    final isGu = lang == 'gu';
    const guCons = {
      'k': 'ક', 'kh': 'ખ', 'g': 'ગ', 'gh': 'ઘ',
      'ch': 'ચ', 'c': 'ક', 'j': 'જ', 'jh': 'ઝ',
      't': 'ટ', 'th': 'થ', 'd': 'ડ', 'dh': 'ધ',
      'n': 'ન', 'p': 'પ', 'f': 'ફ', 'ph': 'ફ',
      'b': 'બ', 'bh': 'ભ', 'm': 'મ', 'y': 'ય',
      'r': 'ર', 'l': 'લ', 'v': 'વ', 'w': 'વ',
      'sh': 'શ', 's': 'સ', 'h': 'હ', 'z': 'ઝ',
    };
    const hiCons = {
      'k': 'क', 'kh': 'ख', 'g': 'ग', 'gh': 'घ',
      'ch': 'च', 'c': 'क', 'j': 'ज', 'jh': 'झ',
      't': 'ट', 'th': 'थ', 'd': 'ड', 'dh': 'ध',
      'n': 'न', 'p': 'प', 'f': 'फ', 'ph': 'फ',
      'b': 'ब', 'bh': 'भ', 'm': 'म', 'y': 'य',
      'r': 'र', 'l': 'ल', 'v': 'व', 'w': 'व',
      'sh': 'श', 's': 'स', 'h': 'ह', 'z': 'ज़',
    };
    const guMatra = {'a': 'ા', 'e': 'ે', 'i': 'િ', 'o': 'ો', 'u': 'ુ'};
    const hiMatra = {'a': 'ा', 'e': 'े', 'i': 'ि', 'o': 'ो', 'u': 'ु'};
    const guVow = {'a': 'અ', 'e': 'એ', 'i': 'ઇ', 'o': 'ઓ', 'u': 'ઉ'};
    const hiVow = {'a': 'अ', 'e': 'ए', 'i': 'इ', 'o': 'ओ', 'u': 'उ'};

    final cons = isGu ? guCons : hiCons;
    final matra = isGu ? guMatra : hiMatra;
    final vow = isGu ? guVow : hiVow;

    final sb = StringBuffer();
    int i = 0;
    bool prevCons = false;
    while (i < word.length) {
      if (i + 1 < word.length && cons.containsKey(word.substring(i, i + 2))) {
        sb.write(cons[word.substring(i, i + 2)]);
        prevCons = true;
        i += 2;
      } else if (cons.containsKey(word[i])) {
        sb.write(cons[word[i]]);
        prevCons = true;
        i++;
      } else if (vow.containsKey(word[i])) {
        if (prevCons) {
          if (word[i] != 'a' || i == word.length - 1) {
            sb.write(matra[word[i]]);
          }
        } else {
          sb.write(vow[word[i]]);
        }
        prevCons = false;
        i++;
      } else {
        sb.write(word[i]);
        prevCons = false;
        i++;
      }
    }
    return sb.toString();
  }

  static void _queueBackgroundTransliteration(String text) {
    final norm = _normalize(text);
    if (norm.isEmpty || _inFlightKeys.contains(norm)) return;

    _inFlightKeys.add(norm);
    translateAll(text).whenComplete(() {
      _inFlightKeys.remove(norm);
    });
  }
}
