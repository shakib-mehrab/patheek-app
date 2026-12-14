// Bilingual UI (বাংলা / English), same idea as the web app: every UI string is written inline as
// tx('বাংলা', 'English') so the two never drift. The language lives in a ValueNotifier; MaterialApp
// listens to it and rebuilds the whole tree when it changes.
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Lang { bn, en }

class I18n {
  static const _key = 'pathik.lang.v1';
  static final ValueNotifier<Lang> lang = ValueNotifier(Lang.bn);
  static bool get isEn => lang.value == Lang.en;

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    lang.value = p.getString(_key) == 'en' ? Lang.en : Lang.bn;
  }

  static Future<void> set(Lang l) async {
    lang.value = l;
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, l.name);
  }
}

/// Pick the UI string for the current language.
T tx<T>(T bn, T en) => I18n.isEn ? en : bn;

/// Pick a data value: preferred language first, falling back to the other one when missing.
String pick(String? bnVal, String? enVal) {
  final a = I18n.isEn ? enVal : bnVal, b = I18n.isEn ? bnVal : enVal;
  return (a != null && a.isNotEmpty) ? a : (b ?? '');
}

const _bnDigits = '০১২৩৪৫৬৭৮৯';

/// Numbers for display: Bangla digits in Bangla mode, Western digits in English mode.
String bn(Object v) {
  final s = v.toString();
  if (I18n.isEn) return s;
  return s.replaceAllMapped(RegExp(r'\d'), (m) => _bnDigits[int.parse(m[0]!)]);
}
