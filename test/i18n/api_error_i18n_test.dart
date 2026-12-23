import 'dart:async';
import 'dart:io';

import 'package:exim_raw/core/api_error_message.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/i18n/strings_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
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

  test('ClientException with SocketException 4 tilda tarjima qilinadi',
      () async {
    const raw = 'ClientException with SocketException: Failed host lookup: '
        "'exim-raw-api.onrender.com', "
        'uri=https://exim-raw-api.onrender.com/api/products?';
    final error = http.ClientException(raw);
    for (final lang in AppLang.values) {
      await LangController.instance.saveLang(lang);
      final message = ApiErrorMessage.exceptionFromError(error).message;
      expect(message.trim(), isNotEmpty, reason: lang.jsonKey);
      expect(message, kAppStrings['api.network']![lang], reason: lang.jsonKey);
      expect(message.contains('Exception'), isFalse, reason: lang.jsonKey);
      expect(message.toLowerCase().contains('http'), isFalse,
          reason: lang.jsonKey);
    }
  });

  test('FileSystemException 4 tilda api.file_error qaytaradi', () async {
    final error = FileSystemException(
      'Cannot open file',
      r'C:\Users\sunna\Documents\TIR_123.xlsx',
      const OSError('The process cannot access the file', 32),
    );
    for (final lang in AppLang.values) {
      await LangController.instance.saveLang(lang);
      final message = ApiErrorMessage.exceptionFromError(error).message;
      expect(
        message,
        kAppStrings['api.file_error']![lang]!.replaceFirst('{0}', 'TIR_123.xlsx'),
        reason: lang.jsonKey,
      );
      expect(message.contains(r'C:\Users'), isFalse, reason: lang.jsonKey);
      expect(message.contains('Documents'), isFalse, reason: lang.jsonKey);
      expect(message.contains('Exception'), isFalse, reason: lang.jsonKey);
    }
  });

  test('api kalitlari 4 tilda mavjud', () {
    final keys =
        kAppStrings.keys.where((key) => key.startsWith('api.')).toList();
    expect(keys.length, 70);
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
