import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ilova qo'llaniladigan tillar.
enum AppLang { uzLatn, uzCyrl, ru, en }

extension AppLangJsonKey on AppLang {
  String get jsonKey {
    switch (this) {
      case AppLang.uzLatn:
        return 'uz_latn';
      case AppLang.uzCyrl:
        return 'uz_cyrl';
      case AppLang.ru:
        return 'ru';
      case AppLang.en:
        return 'en';
    }
  }
}

/// Tilni boshqaradi va saqlaydi (ThemeController usulida).
class LangController extends ChangeNotifier {
  static final LangController instance = LangController();

  static const String _key = 'exim_raw_lang';

  AppLang _lang = AppLang.uzLatn;
  bool _loaded = false;

  AppLang get lang => _lang;
  bool get loaded => _loaded;

  /// Saqlangan tilni yuklaydi (xato bo'lsa jim, standart uz_latn).
  Future<void> loadLang() async {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(_key);
    if (index != null &&
        index >= 0 &&
        index < AppLang.values.length) {
      _lang = AppLang.values[index];
    }
    _loaded = true;
    notifyListeners();
  }

  /// Tilni saqlaydi (xato bo'lsa jim).
  Future<void> saveLang(AppLang lang) async {
    _lang = lang;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_key, lang.index);
    } catch (_) {
      // Saqlash xatosi berilganda qiymat xotirada qolsa bo'ladi.
    }
  }
}
