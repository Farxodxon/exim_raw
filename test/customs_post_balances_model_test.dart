import 'package:exim_raw/models/customs_post_balances.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('balances JSON parse', () {
    final json = <String, dynamic>{
      'code': '26003',
      'materials': <dynamic>[
        <String, dynamic>{
          'raw_material_id': 1,
          'name': 'Pamir',
          'code': 'PAM-1',
          'unit': 'kg',
          'netto_kg': '0.000000000000000000000000',
          'spent_kg': '0.000000000000000000000000',
          'remaining_kg': '16080.000000',
          'incomes': <dynamic>[
            <String, dynamic>{
              'income_id': 7,
              'doc_number': '26003/22.06.2026/0051840',
              'income_date': '2026-06-22T00:00:00',
              'permit_number': 'R-1',
              'netto_kg': '16080.000000',
              'spent_kg': '0.000000',
              'remaining_kg': '16080.000000',
            },
          ],
        },
      ],
    };

    final balances = CustomsPostBalances.fromJson(json);

    expect(balances.code, '26003');
    expect(balances.materials.length, 1);

    final material = balances.materials.first;
    expect(material.rawMaterialId, 1);
    expect(material.name, 'Pamir');
    expect(material.code, 'PAM-1');
    expect(material.unit, 'kg');
    expect(material.nettoKg, '0.000000000000000000000000');
    expect(material.spentKg, '0.000000000000000000000000');
    expect(material.remainingKg, '16080.000000');
    expect(material.incomes.length, 1);

    final income = material.incomes.first;
    expect(income.incomeId, 7);
    expect(income.docNumber, '26003/22.06.2026/0051840');
    expect(income.incomeDate, '2026-06-22T00:00:00');
    expect(income.permitNumber, 'R-1');
    expect(income.nettoKg, '16080.000000');
    expect(income.spentKg, '0.000000');
    expect(income.remainingKg, '16080.000000');
  });

  test('material without incomes and numeric values', () {
    final json = <String, dynamic>{
      'code': '26003',
      'materials': <dynamic>[
        <String, dynamic>{
          'raw_material_id': 2,
          'name': 'Chirp',
          'code': 'CHP-2',
          'unit': 'kg',
          'netto_kg': 0,
          'spent_kg': 0,
          'remaining_kg': 5,
        },
      ],
    };

    final balances = CustomsPostBalances.fromJson(json);

    expect(balances.code, '26003');
    expect(balances.materials.length, 1);

    final material = balances.materials.first;
    expect(material.rawMaterialId, 2);
    expect(material.name, 'Chirp');
    expect(material.code, 'CHP-2');
    expect(material.nettoKg, '0');
    expect(material.spentKg, '0');
    expect(material.remainingKg, '5');
    expect(material.incomes, isEmpty);
  });

  test('empty materials list', () {
    final balances = CustomsPostBalances.fromJson(<String, dynamic>{
      'code': '26003',
      'materials': <dynamic>[],
    });
    expect(balances.code, '26003');
    expect(balances.materials, isEmpty);
  });
}
