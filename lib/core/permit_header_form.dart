final RegExp _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

String? validatePermitNumber(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) {
    return 'Ruxsatnoma raqami majburiy';
  }
  return null;
}

String? validatePermitDate(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) {
    return 'Ruxsatnoma sanasi majburiy';
  }
  if (_parseUtcDate(text) == null) {
    return "Sana YYYY-MM-DD formatida va haqiqiy bo'lishi kerak";
  }
  return null;
}

String? validateValidUntil(String? validUntil, String? permitDate) {
  final text = validUntil?.trim() ?? '';
  if (text.isEmpty) return null;
  final end = _parseUtcDate(text);
  if (end == null) {
    return "Amal qilish muddati YYYY-MM-DD formatida va haqiqiy bo'lishi kerak";
  }
  final startText = permitDate?.trim() ?? '';
  if (startText.isEmpty) return null;
  final start = _parseUtcDate(startText);
  if (start == null) return null;
  if (end.isBefore(start)) {
    return "Amal qilish muddati ruxsatnoma sanasidan oldin bo'lishi mumkin emas";
  }
  return null;
}

List<String> parseContractIds(String value) {
  return value
      .split(',')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();
}

DateTime? _parseUtcDate(String text) {
  if (!_datePattern.hasMatch(text)) return null;
  final parts = text.split('-');
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}
