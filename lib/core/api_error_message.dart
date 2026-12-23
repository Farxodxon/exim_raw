import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../i18n/translate.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  const ApiException(this.message, {this.statusCode, this.code});

  @override
  String toString() => message;
}

class ApiErrorMessage {
  static const Map<String, String> _messages = {
    'PERMIT_LIMIT_EXCEEDED': 'api.PERMIT_LIMIT_EXCEEDED',
    'PERMIT_EXPIRED': 'api.PERMIT_EXPIRED',
    'PERMIT_ATTACHED_FIELD_LOCKED': 'api.PERMIT_ATTACHED_FIELD_LOCKED',
    'INVALID_PERMIT_ID': 'api.INVALID_PERMIT_ID',
    'PERMIT_EXHAUSTED': 'api.PERMIT_EXHAUSTED',
    'ORDER_DATE_MISSING': 'api.ORDER_DATE_MISSING',
    'INTERNAL_ERROR': 'api.INTERNAL_ERROR',
    'PERMIT_NOT_FOUND': 'api.PERMIT_NOT_FOUND',
    'PERMIT_IN_USE': 'api.PERMIT_IN_USE',
    'LINE_NAME_REQUIRED': 'api.LINE_NAME_REQUIRED',
    'QTY_PCS_INVALID': 'api.QTY_PCS_INVALID',
    'NET_KG_INVALID': 'api.NET_KG_INVALID',
    'VALUE_USD_INVALID': 'api.VALUE_USD_INVALID',
    'PERMIT_LINE_EXISTS': 'api.PERMIT_LINE_EXISTS',
    'PERMIT_LINE_NOT_FOUND': 'api.PERMIT_LINE_NOT_FOUND',
    'MATERIAL_NAME_REQUIRED': 'api.MATERIAL_NAME_REQUIRED',
    'MATERIAL_SECTION_INVALID': 'api.MATERIAL_SECTION_INVALID',
    'INVALID_RAW_MATERIAL_ID': 'api.INVALID_RAW_MATERIAL_ID',
    'RAW_MATERIAL_NOT_FOUND': 'api.RAW_MATERIAL_NOT_FOUND',
    'RAW_MATERIAL_IN_USE': 'api.RAW_MATERIAL_IN_USE',
    'MATERIAL_LINE_INVALID': 'api.MATERIAL_LINE_INVALID',
    'MATERIAL_LINE_EXISTS': 'api.MATERIAL_LINE_EXISTS',
    'PERMIT_MATERIAL_IN_USE': 'api.PERMIT_MATERIAL_IN_USE',
    'PERMIT_MATERIAL_NOT_FOUND': 'api.PERMIT_MATERIAL_NOT_FOUND',
    'PRODUCT_BARCODE_REQUIRED': 'api.PRODUCT_BARCODE_REQUIRED',
    'PRODUCT_NOT_FOUND': 'api.PRODUCT_NOT_FOUND',
    'PERMIT_PRODUCT_EXISTS': 'api.PERMIT_PRODUCT_EXISTS',
    'PERMIT_PRODUCT_NOT_FOUND': 'api.PERMIT_PRODUCT_NOT_FOUND',
    'COMPANY_NAME_REQUIRED': 'api.COMPANY_NAME_REQUIRED',
    'COMPANY_EXISTS': 'api.COMPANY_EXISTS',
    'COMPANY_NOT_FOUND': 'api.COMPANY_NOT_FOUND',
    'PARTNER_IN_USE': 'api.PARTNER_IN_USE',
    'PARTNER_NOT_FOUND': 'api.PARTNER_NOT_FOUND',
    'DECLARATION_NUMBER_REQUIRED': 'api.DECLARATION_NUMBER_REQUIRED',
    'DECLARATION_NUMBER_INVALID': 'api.DECLARATION_NUMBER_INVALID',
    'INCOME_SOURCE_INVALID': 'api.INCOME_SOURCE_INVALID',
    'RAW_MATERIAL_DELETE_FORBIDDEN': 'api.RAW_MATERIAL_DELETE_FORBIDDEN',
    'INCOME_LOCAL_REMOVED': 'api.INCOME_LOCAL_REMOVED',
    'DOC_NUMBER_TOO_LONG': 'api.DOC_NUMBER_TOO_LONG',
    'CUSTOMS_POST_UNKNOWN': 'api.CUSTOMS_POST_UNKNOWN',
    'CUSTOMS_POST_CODE_INVALID': 'api.CUSTOMS_POST_CODE_INVALID',
    'CUSTOMS_POST_NAME_REQUIRED': 'api.CUSTOMS_POST_NAME_REQUIRED',
    'CUSTOMS_POST_EXISTS': 'api.CUSTOMS_POST_EXISTS',
    'CUSTOMS_POST_NOT_FOUND': 'api.CUSTOMS_POST_NOT_FOUND',
    'CUSTOMS_POST_IN_USE': 'api.CUSTOMS_POST_IN_USE',
    'PERMIT_CHILDREN_LOCKED': 'api.PERMIT_CHILDREN_LOCKED',
    'PERMIT_NUMBER_REQUIRED': 'api.PERMIT_NUMBER_REQUIRED',
    'PERMIT_NUMBER_EXISTS': 'api.PERMIT_NUMBER_EXISTS',
    'PERMIT_DATE_INVALID': 'api.PERMIT_DATE_INVALID',
    'INVALID_ID': 'api.INVALID_ID',
    'VALIDATION_ERROR': 'api.VALIDATION_ERROR',
    'INCOME_LOCAL_PERMIT_FORBIDDEN': 'api.INCOME_LOCAL_PERMIT_FORBIDDEN',
    'INCOME_IN_USE': 'api.INCOME_IN_USE',
    'INCOME_NOT_FOUND': 'api.INCOME_NOT_FOUND',
    'MATERIAL_NET_KG_INVALID': 'api.MATERIAL_NET_KG_INVALID',
    'PRODUCT_BARCODE_DUPLICATE': 'api.PRODUCT_BARCODE_DUPLICATE',
    'PRODUCT_TNVED_MISSING': 'api.PRODUCT_TNVED_MISSING',
    'PRODUCT_TNVED_NOT_IN_PERMIT': 'api.PRODUCT_TNVED_NOT_IN_PERMIT',
    'PERMIT_TNVED_MISMATCH': 'api.PERMIT_TNVED_MISMATCH',
    'INVALID_PRODUCT_LINE_ID': 'api.INVALID_PRODUCT_LINE_ID',
    'CATEGORY_NOT_FOUND': 'api.CATEGORY_NOT_FOUND',
    'BARCODES_EMPTY': 'api.BARCODES_EMPTY',
    'BARCODES_NOT_IN_CATEGORY': 'api.BARCODES_NOT_IN_CATEGORY',
    'GRAMS_PER_UNIT_INVALID': 'api.GRAMS_PER_UNIT_INVALID',
  };

  /// Ma'lum xato kodlari (testlar uchun).
  static Iterable<String> get knownCodes => _messages.keys;

  static String response(String body, int statusCode) {
    String? code;
    String? error;

    if (body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          code = decoded['code']?.toString().trim();
          error = decoded['error']?.toString().trim();
        } else if (decoded is Map) {
          code = decoded['code']?.toString().trim();
          error = decoded['error']?.toString().trim();
        }
      } catch (_) {}
    }

    if (code != null && code.isNotEmpty) {
      final known = _messages[code];
      if (known != null) {
        return tr(known);
      }
      if (error != null && error.isNotEmpty) {
        return error;
      }
    }

    if (error != null && error.isNotEmpty) {
      return error;
    }

    if (statusCode == 500) {
      return tr('api.server_error');
    }

    return tr('api.request_failed');
  }

  static ApiException exceptionFromResponse(String body, int statusCode) {
    String? code;
    if (body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map) {
          code = decoded['code']?.toString().trim();
        }
      } catch (_) {}
    }
    return ApiException(
      response(body, statusCode),
      statusCode: statusCode,
      code: code,
    );
  }

  static ApiException exceptionFromError(Object error) {
    if (error is TimeoutException) {
      return ApiException(tr('api.timeout'));
    }
    if (error is SocketException) {
      return ApiException(tr('api.network'));
    }
    if (error is http.ClientException) {
      final text = error.message;
      if (text.contains('SocketException') ||
          text.contains('Failed host lookup')) {
        return ApiException(tr('api.network'));
      }
      return ApiException(tr('api.connection'));
    }
    if (error is FileSystemException) {
      return ApiException(_fileError(error));
    }
    if (error is ApiException) {
      return error;
    }
    if (error is Exception) {
      final text = error.toString();
      const prefix = 'Exception: ';
      if (text.startsWith(prefix) && text.length > prefix.length) {
        return ApiException(text.substring(prefix.length));
      }
    }
    debugPrint('ApiErrorMessage: $error');
    return ApiException(tr('api.request_failed'));
  }

  /// Fayl xatosida faqat fayl nomini ko'rsatadi (to'liq yo'lni emas).
  static String _fileError(FileSystemException error) {
    final path = error.path ?? '';
    final name = path.replaceAll('\\', '/').split('/').last;
    final template = tr('api.file_error');
    if (name.isEmpty) {
      return template.replaceFirst(RegExp(r'\s*\(\{0\}\)'), '');
    }
    return template.replaceFirst('{0}', name);
  }

  static List<String> warnings(dynamic body) {
    dynamic decoded = body;
    if (body is String) {
      if (body.trim().isEmpty) return const [];
      try {
        decoded = jsonDecode(body);
      } catch (_) {
        return const [];
      }
    }

    if (decoded is! Map) return const [];

    final warnings = decoded['warnings'];
    if (warnings is List) {
      return warnings
          .map((item) {
            if (item is Map) {
              return item['message']?.toString() ?? item['text']?.toString() ?? '';
            }
            return item?.toString() ?? '';
          })
          .where((text) => text.trim().isNotEmpty)
          .toList();
    }
    if (warnings is String && warnings.trim().isNotEmpty) {
      return [warnings.trim()];
    }
    return const [];
  }
}
