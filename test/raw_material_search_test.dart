import 'package:exim_raw/core/raw_material_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final catalog = [
    {'id': 1, 'name': 'Polietilen granulalar', 'code': 'C-007'},
    {'id': 2, 'name': 'Polipropilen granulalar', 'code': 'C 008'},
    {'id': 3, 'name': '\u0422\u0435\u043c\u0438\u0440 \u043b\u043e\u043c', 'code': 'T-10'},
    {'id': 4, 'name': 'Yonmo', 'code': 'Y-1'},
  ];

  test('nom bo\'yicha qidiruv (lotin)', () {
    final result = searchRawMaterials(query: 'polietilen', catalog: catalog);
    expect(result.map((i) => i['id']).toList(), [1]);
  });

  test('nom bo\'yicha qidiruv (kirill, \\u)', () {
    final result = searchRawMaterials(query: '\u0442\u0435\u043c\u0438\u0440', catalog: catalog);
    expect(result.map((i) => i['id']).toList(), [3]);
  });

  test('kodi bo\'yicha qidiruv, bo\'shliq va defis e\'tiborsiz', () {
    final result = searchRawMaterials(query: 'c007', catalog: catalog);
    expect(result.map((i) => i['id']).toList(), [1]);
    final result2 = searchRawMaterials(query: 'C 008', catalog: catalog);
    expect(result2.map((i) => i['id']).toList(), [2]);
  });

  test('o\'xshash kirill/lotin harf (C == \u0421)', () {
    final result = searchRawMaterials(query: '\u0421007', catalog: catalog);
    expect(result.map((i) => i['id']).toList(), [1]);
  });

  test('registrga bag\'riqsiz', () {
    final result = searchRawMaterials(query: 'POL', catalog: catalog);
    expect(result.map((i) => i['id']).toList(), [1, 2]);
  });

  test('bo\'sh so\'rov bo\'sh natija beradi', () {
    expect(searchRawMaterials(query: '', catalog: catalog), isEmpty);
    expect(searchRawMaterials(query: '   ', catalog: catalog), isEmpty);
  });

  test('topilmadi bo\'lsa bo\'sh natija', () {
    expect(searchRawMaterials(query: 'xyz123', catalog: catalog), isEmpty);
  });

  test('formatMaterialNameCode kod bor -> "Nom (C-007)"', () {
    final r = formatMaterialNameCode('Polietilen granulalar', 'C-007');
    expect(r, 'Polietilen granulalar (C-007)');
    expect(r.contains('\$'), isFalse);
  });

  test('formatMaterialNameCode kod bo\'sh -> faqat nom', () {
    final r = formatMaterialNameCode('Yonmo', '');
    expect(r, 'Yonmo');
    expect(r.contains('\$'), isFalse);
  });

  test('formatMaterialNameCode kod null -> faqat nom', () {
    final r = formatMaterialNameCode('Temir lom', null);
    expect(r, 'Temir lom');
    expect(r.contains('\$'), isFalse);
  });
}
