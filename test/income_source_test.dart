import 'package:exim_raw/core/income_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('income_source', () {
    test('normalizeIncomeSource qiymatlarni import/local ga keltiradi', () {
      expect(normalizeIncomeSource(null), 'import');
      expect(normalizeIncomeSource(''), 'import');
      expect(normalizeIncomeSource('local'), 'local');
      expect(normalizeIncomeSource('import'), 'import');
      expect(normalizeIncomeSource('x'), 'import');
      expect(normalizeIncomeSource(' local '), 'local');
      expect(kIncomeSourceImport, 'import');
      expect(kIncomeSourceLocal, 'local');
    });

    test('incomeSourceLabel yorliq matnini qaytaradi', () {
      expect(incomeSourceLabel('import'), 'Import (51-rejim)');
      expect(incomeSourceLabel('local'), 'Mahalliy');
    });

    test('validateLocalDocNumber ixtiyoriy va 100 belgi chegarasini tekshiradi', () {
      expect(validateLocalDocNumber(null), isNull);
      expect(validateLocalDocNumber(''), isNull);
      expect(validateLocalDocNumber('   '), isNull);
      expect(validateLocalDocNumber('a' * 100), isNull);
      expect(
        validateLocalDocNumber('a' * 101),
        'Hujjat raqami 100 belgidan oshmasligi kerak',
      );
      expect(validateLocalDocNumber('  abc  '), isNull);
      expect(validateLocalDocNumber('  ${'a' * 100}  '), isNull);
      expect(validateLocalDocNumber('  ${'a' * 101}  '), isNotNull);
    });
  });
}
