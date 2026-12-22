// BYuD (deklaratsiya) raqamini tekshirish va tahlil qilish.

/// Tahlil natijasi: normallashgan raqam, bojxona posti kodi va sana.
class DeclarationNumber {
  const DeclarationNumber({
    required this.normalized,
    required this.postCode,
    required this.date,
  });

  /// Barcha bo'shliqlar olib tashlangan raqam.
  final String normalized;

  /// Raqam boshidagi 5 xonali bojxona posti kodi.
  final String postCode;

  /// Raqam tarkibidagi haqiqiy sana.
  final DateTime date;
}

final RegExp _declarationPattern = RegExp(
  r'^([0-9]{5})/([0-9]{2})\.([0-9]{2})\.([0-9]{4})/([0-9]{7})$',
);

final RegExp _whitespacePattern = RegExp(r'\s+');

/// [input] dan barcha bo'shliqlarni olib tashlab, BYuD formatini tekshiradi.
///
/// Format: `26003/22.06.2026/0051840`
/// (`^[0-9]{5}/[0-9]{2}\.[0-9]{2}\.[0-9]{4}/[0-9]{7}$`).
/// Sana haqiqiy kalendar sanasi bo'lishi shart (masalan, `31.02` rad etiladi).
/// Noto'g'ri bo'lsa `null` qaytaradi.
DeclarationNumber? parseDeclarationNumber(String? input) {
  if (input == null) return null;
  final normalized = input.replaceAll(_whitespacePattern, '');
  final match = _declarationPattern.firstMatch(normalized);
  if (match == null) return null;

  final day = int.parse(match.group(2)!);
  final month = int.parse(match.group(3)!);
  final year = int.parse(match.group(4)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;

  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }

  return DeclarationNumber(
    normalized: normalized,
    postCode: match.group(1)!,
    date: date,
  );
}

final RegExp _nonDigitPattern = RegExp(r'[^0-9]');

/// [input] dagi raqamlardan BYuD qolipini maskalaydi.
///
/// Raqam bo'lmagan belgilar olib tashlanadi, ko'pi bilan 20 raqam qoldiriladi
/// va ajratgichlar qo'yiladi: 5-raqamdan keyin `/`, 7-raqamdan keyin `.`,
/// 9-raqamdan keyin `.`, 13-raqamdan keyin `/`.
String maskDeclarationDigits(String input) {
  final digits = input.replaceAll(_nonDigitPattern, '');
  final limited = digits.length > 20 ? digits.substring(0, 20) : digits;
  final buffer = StringBuffer();
  for (var i = 0; i < limited.length; i++) {
    if (i == 5 || i == 13) {
      buffer.write('/');
    }
    if (i == 7 || i == 9) {
      buffer.write('.');
    }
    buffer.write(limited[i]);
  }
  return buffer.toString();
}

/// Deklaratsiya maydoni uchun jonli tekshiruv xabari.
///
/// Yaroqli bo'lsa `null` qaytaradi.
String? declarationLiveError(
  String? input, {
  String requiredMessage = 'Deklaratsiya raqami majburiy',
  String incompleteMessage =
      "Raqam to'liq emas. Namuna: 26003/22.06.2026/0051840",
  String invalidDateMessage = "Sana noto'g'ri",
}) {
  final normalized = (input ?? '').replaceAll(_whitespacePattern, '');
  if (normalized.isEmpty) {
    return requiredMessage;
  }
  if (parseDeclarationNumber(normalized) != null) {
    return null;
  }
  final digits = normalized.replaceAll(_nonDigitPattern, '');
  if (digits.length < 20) {
    return incompleteMessage;
  }
  return invalidDateMessage;
}
