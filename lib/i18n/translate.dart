import 'package:flutter/widgets.dart';

import 'app_lang.dart';
import 'strings_generated.dart';

/// Kalit bo'yicha tarjima qaytaradi.
///
/// Tartib: joriy til -> uz_latn -> kalitning o'zi.
String tr(String key, {AppLang? lang}) {
  final target = lang ?? LangController.instance.lang;
  final byLang = kAppStrings[key];
  if (byLang == null) {
    return key;
  }
  var value = byLang[target];
  if (value == null || value.isEmpty) {
    value = byLang[AppLang.uzLatn];
  }
  if (value == null || value.isEmpty) {
    return key;
  }
  return value;
}

extension LangText on BuildContext {
  /// Kalit bo'yicha tarjima qaytaradi (context.t).
  String t(String key) => tr(key);
}
