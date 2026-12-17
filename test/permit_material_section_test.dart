import 'package:exim_raw/core/permit_material_section.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveMaterialSection', () {
    test("yangi qator uchun doim 'import' qaytaradi", () {
      expect(resolveMaterialSection(null), 'import');
    });

    test("tahrirda mavjud 'import' sectionni o'zgartirmaydi", () {
      final material = <String, dynamic>{'id': 1, 'section': 'import'};

      expect(resolveMaterialSection(material), 'import');
    });

    test("tahrirda mavjud 'local' sectionni o'zgartirmaydi", () {
      final material = <String, dynamic>{'id': 2, 'section': 'local'};

      expect(resolveMaterialSection(material), 'local');
    });

    test('tahrirda null section null holicha qaytadi', () {
      final material = <String, dynamic>{'id': 3, 'section': null};

      expect(resolveMaterialSection(material), isNull);
    });

    test("section maydoni yo'q bo'lsa null qaytadi", () {
      final material = <String, dynamic>{'id': 4};

      expect(resolveMaterialSection(material), isNull);
    });

    test("bo'sh matn section o'zgartirilmaydi", () {
      final material = <String, dynamic>{'id': 5, 'section': ''};

      expect(resolveMaterialSection(material), '');
    });

    test("material mapini o'zgartirmaydi", () {
      final material = <String, dynamic>{'id': 6, 'section': 'local'};

      resolveMaterialSection(material);

      expect(material, hasLength(2));
      expect(material['section'], 'local');
    });
  });
}
