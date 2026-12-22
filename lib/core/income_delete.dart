// Kirim o'chirish tasdiq dialogi uchun ma'lumotlar yordamchisi.

import 'package:exim_raw/core/income_source.dart';
import 'package:exim_raw/core/number_format.dart';

/// Kirim o'chirish dialogi uchun (label, value) juftliklarini qaytaradi.
/// Ikki ustunli ko'rsatish uchun mo'ljallanmagan.
List<Map<String, String>> incomeDeleteInfo(
  Map<String, dynamic> income, {
  String materialLabel = 'Xom ashyo',
  String docLabel = 'Hujjat raqami',
  String nettoLabel = 'Netto',
  String dateLabel = 'Sana',
  String sourceLabel = 'Manba',
  String noDocText = 'raqamsiz',
  String localText = 'Mahalliy',
  String importText = 'Import',
}) {
  final name = (income['material_name'] ?? '').toString().trim();
  final doc = (income['doc_number'] ?? '').toString().trim();
  final docText = doc.isEmpty ? noDocText : doc;
  final qty = formatQty(income['netto_kg']);
  final date = _fmtIncomeDate(income['income_date']);
  final source = (income['source'] ?? '').toString().trim();
  final sourceText = source == kIncomeSourceLocal ? localText : importText;

  return [
    {'label': materialLabel, 'value': name},
    {'label': docLabel, 'value': docText},
    {'label': nettoLabel, 'value': '$qty kg'},
    {'label': dateLabel, 'value': date},
    {'label': sourceLabel, 'value': sourceText},
  ];
}

String _fmtIncomeDate(dynamic value) {
  final s = value?.toString().trim() ?? '';
  if (s.isEmpty) return '-';
  return s.length >= 10 ? s.substring(0, 10) : s;
}
