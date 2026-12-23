import 'dart:async';
import 'dart:io';

import 'package:exim_raw/core/api_error_message.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/i18n/strings_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LangController.instance.saveLang(AppLang.uzLatn);
  });

  tearDown(() async {
    await LangController.instance.saveLang(AppLang.uzLatn);
  });

  test('har bir xato kodi 4 tilda bo\'sh bo\'lmagan matn qaytaradi', () async {
    final codes = ApiErrorMessage.knownCodes.toList();
    expect(codes.length, 64);
    for (final lang in AppLang.values) {
      await LangController.instance.saveLang(lang);
      for (final code in codes) {
        final message = ApiErrorMessage.response('{"code":"$code"}', 400);
        expect(message.trim(), isNotEmpty, reason: '$code/${lang.jsonKey}');
        expect(message, isNot(code), reason: '$code/${lang.jsonKey}');
      }
    }
  });

  test('umumiy va tarmoq xabarlari 4 tilda bo\'sh emas', () async {
    for (final lang in AppLang.values) {
      await LangController.instance.saveLang(lang);
      final messages = <String>[
        ApiErrorMessage.response('', 500),
        ApiErrorMessage.response('', 400),
        ApiErrorMessage.exceptionFromError(TimeoutException('timeout')).message,
        ApiErrorMessage.exceptionFromError(SocketException('socket')).message,
      ];
      for (final message in messages) {
        expect(message.trim(), isNotEmpty, reason: lang.jsonKey);
      }
    }
  });

  test('api kalitlari 4 tilda mavjud', () {
    final keys =
        kAppStrings.keys.where((key) => key.startsWith('api.')).toList();
    expect(keys.length, 69);
    for (final key in keys) {
      for (final lang in AppLang.values) {
        expect(kAppStrings[key]![lang], isNotEmpty,
            reason: '$key/${lang.jsonKey}');
      }
    }
  });

  test('noma\'lum kod uchun server matni qaytadi', () async {
    await LangController.instance.saveLang(AppLang.ru);
    final message = ApiErrorMessage.response(
      '{"code":"UNKNOWN_CODE","error":"Server matni"}',
      400,
    );
    expect(message, 'Server matni');
  });
}
