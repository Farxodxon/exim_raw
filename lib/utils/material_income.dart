/// Kirim netto_kg uchun musbat son parse qilish.
/// Bo'sh, nol, manfiy yoki noto'g'ri qiymatda null qaytaradi.
double? parsePositiveKg(String? value) {
  final n = double.tryParse(value?.trim() ?? '');
  return n != null && n.isFinite && n > 0 ? n : null;
}

/// Vergulni nuqtaga aylantirib, kg qiymatini parse qiladi.
/// Bo'sh yoki noto'g'ri qiymatda null qaytaradi.
double? parseKgInput(String? value) {
  final text = (value ?? '').trim().replaceAll(',', '.');
  if (text.isEmpty) return null;
  final n = double.tryParse(text);
  return n != null && n.isFinite ? n : null;
}

/// Netto (kg) maydoni uchun tekshiruv: majburiy va > 0.
String? validateNettoKg(String? value) {
  final n = parseKgInput(value);
  if (n == null || n <= 0) {
    return 'Musbat son kiriting';
  }
  return null;
}

/// Brutto (kg) maydoni uchun tekshiruv: ixtiyoriy, kiritilsa >= netto.
String? validateBruttoKg(String? value, String? nettoValue) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final brutto = parseKgInput(text);
  if (brutto == null) {
    return 'Musbat son kiriting';
  }
  final netto = parseKgInput(nettoValue);
  if (netto != null && netto > 0 && brutto < netto) {
    return "Brutto nettodan kichik bo'lmasin";
  }
  return null;
}
