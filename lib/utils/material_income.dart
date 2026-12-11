/// Kirim netto_kg uchun musbat son parse qilish.
/// Bo'sh, nol, manfiy yoki noto'g'ri qiymatda null qaytaradi.
double? parsePositiveKg(String? value) {
  final n = double.tryParse(value?.trim() ?? '');
  return n != null && n.isFinite && n > 0 ? n : null;
}
