// ignore_for_file: deprecated_member_use

import 'package:exim_raw/core/income_delete.dart';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('raqamli hujjat raqami va import manba', () {
    final info = incomeDeleteInfo({
      'material_name': 'Yonmo',
      'doc_number': 'INV-100',
      'netto_kg': 1000,
      'income_date': '2026-06-22',
      'source': 'import',
    });

    expect(info.any((r) => r['label'] == 'Xom ashyo' && r['value'] == 'Yonmo'), isTrue);
    expect(info.any((r) => r['label'] == 'Hujjat raqami' && r['value'] == 'INV-100'), isTrue);
    expect(info.any((r) => r['label'] == 'Netto' && r['value'] == '1 000 kg'), isTrue);
    expect(info.any((r) => r['label'] == 'Sana' && r['value'] == '2026-06-22'), isTrue);
    expect(info.any((r) => r['label'] == 'Manba' && r['value'] == 'Import'), isTrue);
  });

  test('raqamsiz hujjat raqami va mahalliy manba', () {
    final info = incomeDeleteInfo({
      'material_name': "Qog'oz",
      'doc_number': '',
      'netto_kg': 500,
      'income_date': '2026-01-05',
      'source': 'local',
    });

    expect(info.any((r) => r['label'] == 'Xom ashyo' && r['value'] == "Qog'oz"), isTrue);
    expect(info.any((r) => r['label'] == 'Hujjat raqami' && r['value'] == 'raqamsiz'), isTrue);
    expect(info.any((r) => r['label'] == 'Netto' && r['value'] == '500 kg'), isTrue);
    expect(info.any((r) => r['label'] == 'Sana' && r['value'] == '2026-01-05'), isTrue);
    expect(info.any((r) => r['label'] == 'Manba' && r['value'] == 'Mahalliy'), isTrue);
  });

  test('kasrli netto qiymati', () {
    final info = incomeDeleteInfo({
      'material_name': 'Yonmo',
      'doc_number': 'D-1',
      'netto_kg': 1234.5,
      'income_date': '2026-03-10',
      'source': 'import',
    });

    expect(info.any((r) => r['label'] == 'Netto' && r['value'] == '1 234.5 kg'), isTrue);
    expect(info.any((r) => r['label'] == 'Hujjat raqami' && r['value'] == 'D-1'), isTrue);
  });
}
