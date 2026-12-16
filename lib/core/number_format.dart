// Ko'rsatish uchun raqam formatlash yordamchilari.

String formatQty(dynamic value) {
  final parsed = _parseNumber(value);
  if (parsed == null) return '-';
  final negative = parsed < 0;
  final absolute = parsed.abs();
  String integerPart;
  String? fractionPart;
  if (absolute is int) {
    integerPart = absolute.toString();
  } else {
    final text = absolute.toStringAsFixed(3);
    final dot = text.indexOf('.');
    if (dot < 0) {
      integerPart = text;
    } else {
      integerPart = text.substring(0, dot);
      var fraction = text.substring(dot + 1);
      while (fraction.endsWith('0')) {
        fraction = fraction.substring(0, fraction.length - 1);
      }
      fractionPart = fraction.isEmpty ? null : fraction;
    }
  }
  final buffer = StringBuffer();
  if (negative) buffer.write('-');
  buffer.write(_groupDigits(integerPart));
  if (fractionPart != null) {
    buffer.write('.');
    buffer.write(fractionPart);
  }
  return buffer.toString();
}

String formatUsd(dynamic value) {
  final parsed = _parseNumber(value);
  if (parsed == null) return '-';
  final negative = parsed < 0;
  final text = parsed.abs().toStringAsFixed(2);
  final dot = text.indexOf('.');
  if (dot < 0) return negative ? '-$text' : text;
  final integerPart = text.substring(0, dot);
  final fraction = text.substring(dot + 1);
  final result = '${_groupDigits(integerPart)}.$fraction';
  return negative ? '-$result' : result;
}

num? _parseNumber(dynamic value) {
  if (value == null) return null;
  num? parsed;
  if (value is num) {
    parsed = value;
  } else {
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    parsed = num.tryParse(text);
  }
  if (parsed == null || !parsed.isFinite) return null;
  return parsed;
}

String _groupDigits(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
