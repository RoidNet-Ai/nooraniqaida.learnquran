import 'package:material_ui/material_ui.dart';

import 'strings_en.dart';
import 'strings_ar.dart';
import 'strings_tr.dart';
import 'strings_ur.dart';
import 'strings_id.dart';
import 'strings_fr.dart';
import 'strings_de.dart';
import 'strings_es.dart';
import 'strings_bn.dart';

/// Every user-facing string in nine languages (generated from tool/strings.py).
/// A test asserts all maps have exactly the same keys.
const List<String> supportedLangCodes = [
  'en', 'ur', 'ar', 'tr', 'id', 'fr', 'de', 'es', 'bn', //
];

/// Native names for the language picker.
const Map<String, String> langNativeNames = {
  'en': 'English',
  'ur': 'اردو',
  'ar': 'العربية',
  'tr': 'Türkçe',
  'id': 'Bahasa Indonesia',
  'fr': 'Français',
  'de': 'Deutsch',
  'es': 'Español',
  'bn': 'বাংলা',
};

const Set<String> rtlLangCodes = {'ar', 'ur'};

Map<String, Map<String, String>> get allStrings => {
  'en': enStrings,
  'ar': arStrings,
  'tr': trStrings,
  'ur': urStrings,
  'id': idStrings,
  'fr': frStrings,
  'de': deStrings,
  'es': esStrings,
  'bn': bnStrings,
};

extension Tr on BuildContext {
  String get lang {
    final c = Localizations.localeOf(this).languageCode;
    return supportedLangCodes.contains(c) ? c : 'en';
  }

  bool get isRtl => rtlLangCodes.contains(lang);

  String t(String key, [Map<String, String> args = const {}]) {
    final map = allStrings[lang] ?? enStrings;
    var s = map[key] ?? enStrings[key] ?? key;
    args.forEach((k, v) => s = s.replaceAll('{$k}', v));
    return s;
  }
}
