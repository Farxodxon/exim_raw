/// L/W/H (sm) dan karobka hajmini m3 da hisoblaydi.
/// Uchalasi ham > 0 bo'lmasa, null qaytaradi.
double? boxVolumeM3(dynamic length, dynamic width, dynamic height) {
  double? positive(dynamic value) {
    final n = double.tryParse(value?.toString().trim() ?? '');
    return n != null && n.isFinite && n > 0 ? n : null;
  }

  final l = positive(length);
  final w = positive(width);
  final h = positive(height);
  if (l == null || w == null || h == null) return null;
  return double.parse((l * w * h / 1000000).toStringAsFixed(3));
}
