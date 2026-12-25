// Hujjatlar ekrani maydonlari uchun sof validatsiya funksiyalari.

/// Invoys/CMR raqami va mashina raqami uchun maksimal uzunlik.
const int documentFieldMaxLength = 30;

/// Paletta soni chegaralari.
const int palletCountMin = 1;
const int palletCountMax = 999;

/// Validatsiya xabarlarining tarjima kalitlari.
abstract final class DocumentValidation {
  static const String required = 'documents.validation.required';
  static const String dateFormat = 'documents.validation.date_format';
  static const String dateInvalid = 'documents.validation.date_invalid';
  static const String dateYear = 'documents.validation.date_year';
  static const String palletsRange = 'documents.validation.pallets_range';
  static const String maxLength = 'documents.validation.max_length';
  static const String vehicleChars = 'documents.validation.vehicle_chars';
}

final RegExp _nonDigitPattern = RegExp(r'[^0-9]');
final RegExp _datePattern = RegExp(r'^([0-9]{2})\.([0-9]{2})\.([0-9]{4})$');
final RegExp _digitsPattern = RegExp(r'^[0-9]+$');
final RegExp _vehiclePattern = RegExp(r'^[A-Za-z\u0400-\u04FF0-9 /-]+$');

/// Matnni kk.oo.yyyy maskasiga keltiradi: faqat raqamlar qoladi,
/// nuqtalar 2 va 4 raqamdan keyin avtomatik qo'yiladi (ko'pi bilan 8 raqam).
String maskDocumentDate(String input) {
  final digits = input.replaceAll(_nonDigitPattern, '');
  final limited = digits.length > 8 ? digits.substring(0, 8) : digits;
  final buffer = StringBuffer();
  for (var i = 0; i < limited.length; i++) {
    if (i == 2 || i == 4) buffer.write('.');
    buffer.write(limited[i]);
  }
  return buffer.toString();
}

/// Sanani tekshiradi: kk.oo.yyyy, mavjud kalendar sanasi, yil 2020-2100.
///
/// Maydon majburiy: bo'sh (yoki faqat probel) qiymat uchun [DocumentValidation.required] qaytaradi.
/// Xato bo'lsa tarjima kalitini qaytaradi.
String? validateDocumentDate(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return DocumentValidation.required;

  final match = _datePattern.firstMatch(text);
  if (match == null) return DocumentValidation.dateFormat;

  final day = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final year = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return DocumentValidation.dateInvalid;
  }

  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return DocumentValidation.dateInvalid;
  }
  if (year < 2020 || year > 2100) {
    return DocumentValidation.dateYear;
  }
  return null;
}

/// Paletta sonini tekshiradi: majburiy, butun son, 1..999.
String? validatePalletCount(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return DocumentValidation.required;
  final count = _digitsPattern.hasMatch(text) ? int.tryParse(text) : null;
  if (count == null || count < palletCountMin || count > palletCountMax) {
    return DocumentValidation.palletsRange;
  }
  return null;
}

/// Hujjat raqamini tekshiradi: trim, majburiy, 30 belgidan oshmaydi.
String? validateDocumentNumber(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return DocumentValidation.required;
  if (text.length > documentFieldMaxLength) {
    return DocumentValidation.maxLength;
  }
  return null;
}

/// Mashina/tirkama raqamini tekshiradi: trim, majburiy, 30 belgidan oshmaydi,
/// faqat lotin/kirill harf, raqam, bo'sh joy, "/" va "-".
String? validateVehicleNumber(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return DocumentValidation.required;
  if (text.length > documentFieldMaxLength) {
    return DocumentValidation.maxLength;
  }
  if (!_vehiclePattern.hasMatch(text)) {
    return DocumentValidation.vehicleChars;
  }
  return null;
}
