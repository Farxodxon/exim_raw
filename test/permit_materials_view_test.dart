import 'package:exim_raw/core/permit_materials_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('permit_materials_view', () {
    test('local qatorlarni tashlaydi, qolganlar tartibini saqlaydi', () {
      final input = <dynamic>[
        {'id': 1, 'section': 'import', 'raw_material_id': 10},
        {'id': 2, 'section': 'local', 'raw_material_id': null},
        {'id': 3, 'section': '', 'raw_material_id': 0},
        {'id': 4, 'section': null, 'raw_material_id': null},
      ];

      final visible = visiblePermitMaterials(input);

      expect(visible.map((item) => item['id']).toList(), [1, 3, 4]);
      expect(visible[0]['section'], 'import');
      expect(visible[1]['section'], '');
      expect(visible[2]['section'], isNull);
    });

    test('bo\u0027sh ro\u0027yxat uchun bo\u0027sh natija qaytaradi', () {
      expect(visiblePermitMaterials(const []), isEmpty);
    });

    test('hammasi local bo\u0027lsa bo\u0027sh natija qaytaradi', () {
      final input = <dynamic>[
        {'id': 1, 'section': 'local', 'raw_material_id': 1},
        {'id': 2, 'section': 'local', 'raw_material_id': null},
      ];

      expect(visiblePermitMaterials(input), isEmpty);
    });

    test('unlinkedMaterialCount null, 0 va raqamni to\u0027g\u0027ri sanaydi', () {
      final visible = <Map<String, dynamic>>[
        {'id': 1, 'raw_material_id': null},
        {'id': 2, 'raw_material_id': 0},
        {'id': 3, 'raw_material_id': 42},
      ];

      expect(unlinkedMaterialCount(visible), 1);
      expect(unlinkedMaterialCount(const []), 0);
    });

    test('kirish ro\u0027yxati o\u0027zgarmaydi', () {
      final first = <String, dynamic>{
        'id': 1,
        'section': 'import',
        'raw_material_id': 10,
      };
      final second = <String, dynamic>{
        'id': 2,
        'section': 'local',
        'raw_material_id': null,
      };
      final input = <dynamic>[first, second];

      visiblePermitMaterials(input);

      expect(input, hasLength(2));
      expect(input[0], same(first));
      expect(input[1], same(second));
      expect(first['section'], 'import');
      expect(second['section'], 'local');
      expect(second['raw_material_id'], isNull);
    });
  });
}
