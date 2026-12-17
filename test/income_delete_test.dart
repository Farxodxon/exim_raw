import 'package:exim_raw/core/income_delete.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('raqamli hujjat raqami va import manba', () {
    final body = incomeDeleteBody({
      'material_name': 'Yonmo',
      'doc_number': 'INV-100',
      'netto_kg': 1000,
      'income_date': '2026-06-22',
      'source': 'import',
    });

    expect(body.contains('Xom ashyo: Yonmo'), isTrue);
    expect(body.contains('Hujjat raqami: INV-100'), isTrue);
    expect(body.contains('Netto: 1 000 kg'), isTrue);
    expect(body.contains('Sana: 2026-06-22'), isTrue);
    expect(body.contains('Manba: Import'), isTrue);
    expect(body.contains("Bu amalni qaytarib bo'lmaydi."), isTrue);
  });

  test('raqamsiz hujjat raqami va mahalliy manba', () {
    final body = incomeDeleteBody({
      'material_name': "Qog'oz",
      'doc_number': '',
      'netto_kg': 500,
      'income_date': '2026-01-05',
      'source': 'local',
    });

    expect(body.contains("Xom ashyo: Qog'oz"), isTrue);
    expect(body.contains('Hujjat raqami: raqamsiz'), isTrue);
    expect(body.contains('Netto: 500 kg'), isTrue);
    expect(body.contains('Sana: 2026-01-05'), isTrue);
    expect(body.contains('Manba: Mahalliy'), isTrue);
  });

  test('kasrli netto qiymati', () {
    final body = incomeDeleteBody({
      'material_name': 'Yonmo',
      'doc_number': 'D-1',
      'netto_kg': 1234.5,
      'income_date': '2026-03-10',
      'source': 'import',
    });

    expect(body.contains('Netto: 1 234.5 kg'), isTrue);
    expect(body.contains('Hujjat raqami: D-1'), isTrue);
  });
}
