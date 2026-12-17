// Kirim o'chirish tasdiq dialogi uchun matn yasash yordamchisi.

import 'package:exim_raw/core/income_source.dart';
import 'package:exim_raw/core/number_format.dart';

/// Kirim o'chirish dialogining matn qismi (sarlavha emas).
String incomeDeleteBody(Map<String, dynamic> income) {
  final name = (income['material_name'] ?? '').toString().trim();
  final doc = (income['doc_number'] ?? '').toString().trim();
  final docText = doc.isEmpty ? 'raqamsiz' : doc;
  final qty = formatQty(income['netto_kg']);
  final date = _fmtIncomeDate(income['income_date']);
  final source = (income['source'] ?? '').toString().trim();
  final sourceText = source == kIncomeSourceLocal ? 'Mahalliy' : 'Import';
  return """Xom ashyo: $name
Hujjat raqami: $docText
Netto: $qty kg
Sana: $date
Manba: $sourceText

Bu amalni qaytarib bo'lmaydi.""";
}

String _fmtIncomeDate(dynamic value) {
  final s = value?.toString().trim() ?? '';
  if (s.isEmpty) return '-';
  return s.length >= 10 ? s.substring(0, 10) : s;
}
