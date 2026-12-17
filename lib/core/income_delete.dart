// Kirim o'chirish tasdiq dialogi uchun ma'lumotlar yordamchisi.

import 'package:exim_raw/core/income_source.dart';
import 'package:exim_raw/core/number_format.dart';

/// Kirim o'chirish dialogi uchun (label, value) juftliklarini qaytaradi.
/// Ikki ustunli ko'rsatish uchun mo'ljallanmagan.
List<Map<String, String>> incomeDeleteInfo(Map<String, dynamic> income) {
  final name = (income['material_name'] ?? '').toString().trim();
  final doc = (income['doc_number'] ?? '').toString().trim();
  final docText = doc.isEmpty ? 'raqamsiz' : doc;
  final qty = formatQty(income['netto_kg']);
  final date = _fmtIncomeDate(income['income_date']);
  final source = (income['source'] ?? '').toString().trim();
  final sourceText = source == kIncomeSourceLocal ? 'Mahalliy' : 'Import';

  return [
    {'label': 'Xom ashyo', 'value': name},
    {'label': 'Hujjat raqami', 'value': docText},
    {'label': 'Netto', 'value': '$qty kg'},
    {'label': 'Sana', 'value': date},
    {'label': 'Manba', 'value': sourceText},
  ];
}

String _fmtIncomeDate(dynamic value) {
  final s = value?.toString().trim() ?? '';
  if (s.isEmpty) return '-';
  return s.length >= 10 ? s.substring(0, 10) : s;
}
