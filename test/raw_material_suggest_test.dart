import 'package:exim_raw/core/raw_material_suggest.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final catalog = [
    {'id': 1, 'name': 'Polietilen granulalar'},
    {'id': 2, 'name': 'Polipropilen granulalar'},
    {'id': 3, 'name': 'Temir lom'},
  ];

  test("kesishuv bo'lsa topadi", () {
    final result = suggestRawMaterials('polietilen granulalar', catalog);
    expect(result.map((item) => item['id']).toList(), [1, 2]);
  });

  test("kesishuv bo'lmasa bo'sh qaytaradi", () {
    expect(suggestRawMaterials('paxta tolasi', catalog), isEmpty);
  });

  test('limit natijalar sonini cheklaydi', () {
    final many = List<Map<String, dynamic>>.generate(
      7,
      (index) => {'id': index, 'name': 'granula $index'},
    );
    final result = suggestRawMaterials('granula', many, limit: 3);
    expect(result.length, 3);
    expect(result.map((item) => item['id']).toList(), [0, 1, 2]);
  });

  test("bo'sh nom bo'sh natija beradi", () {
    expect(suggestRawMaterials('', catalog), isEmpty);
    expect(suggestRawMaterials('   ', catalog), isEmpty);
  });

  test("3 belgidan qisqa tokenlar tashlanadi", () {
    const shortCatalog = [
      {'id': 10, 'name': 'ab'},
      {'id': 11, 'name': 'abc granula'},
    ];
    expect(suggestRawMaterials('ab', shortCatalog), isEmpty);
    final result = suggestRawMaterials('ab abc', shortCatalog);
    expect(result.map((item) => item['id']).toList(), [11]);
  });

  test('kirill va lotin bir xil ishlanadi', () {
    const cyrillicCatalog = [
      {
        'id': 20,
        'name': '\u041f\u043e\u043b\u0438\u044d\u0442\u0438\u043b\u0435\u043d '
            '\u0433\u0440\u0430\u043d\u0443\u043b\u0430\u043b\u0430\u0440',
      },
    ];
    final result = suggestRawMaterials(
      '\u043f\u043e\u043b\u0438\u044d\u0442\u0438\u043b\u0435\u043d',
      cyrillicCatalog,
    );
    expect(result.map((item) => item['id']).toList(), [20]);
  });
}
