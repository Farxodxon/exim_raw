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

// Ko'rsatish uchun xom (string) sonni formatlaydi: ortiqcha nollarni
// olib tashlaydi, mingliklarni bo'shliq bilan ajratadi va 6 tadan ortiq
// kasr xonani yaxlitlaydi. Sonni double'ga o'girmaydi.
String formatQtyDisplay(String value) {
  final text = value.trim();
  if (text.isEmpty) return '-';
  var body = text;
  var negative = false;
  if (body.startsWith('-')) {
    negative = true;
    body = body.substring(1);
  } else if (body.startsWith('+')) {
    body = body.substring(1);
  }
  final dot = body.indexOf('.');
  final rawInteger = dot < 0 ? body : body.substring(0, dot);
  final rawFraction = dot < 0 ? '' : body.substring(dot + 1);
  if (rawInteger.isEmpty && rawFraction.isEmpty) return '-';
  if (!_isDigits(rawInteger) || !_isDigits(rawFraction)) return '-';
  var integer = rawInteger.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  if (integer.isEmpty) integer = '0';
  var fraction = rawFraction;
  if (fraction.length > _qtyFractionDigits) {
    final kept = fraction.substring(0, _qtyFractionDigits);
    final next = fraction.codeUnitAt(_qtyFractionDigits);
    final rounded = next < 0x35 ? kept : _incrementDigits(kept);
    if (rounded.length > _qtyFractionDigits) {
      integer = _incrementDigits(integer);
      fraction = List<String>.filled(_qtyFractionDigits, '0').join();
    } else {
      fraction = rounded;
    }
  }
  while (fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  if (integer == '0' && fraction.isEmpty) return '0';
  final buffer = StringBuffer();
  if (negative) buffer.write('-');
  buffer.write(_groupDigits(integer));
  if (fraction.isNotEmpty) {
    buffer.write('.');
    buffer.write(fraction);
  }
  return buffer.toString();
}

const int _qtyFractionDigits = 6;

bool _isDigits(String text) {
  for (var i = 0; i < text.length; i++) {
    final code = text.codeUnitAt(i);
    if (code < 0x30 || code > 0x39) return false;
  }
  return true;
}

String _incrementDigits(String digits) {
  final chars = digits.split('');
  for (var i = chars.length - 1; i >= 0; i--) {
    final code = chars[i].codeUnitAt(0);
    if (code < 0x39) {
      chars[i] = String.fromCharCode(code + 1);
      return chars.join();
    }
    chars[i] = '0';
  }
  return '1${chars.join()}';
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
