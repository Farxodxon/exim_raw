import 'package:exim_raw/core/product_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('barkod aniq bo\'yicha topilishi kerak', () {
    expect(
      matchesProductQuery('iPhone 15', '4780141191121', null, '4780141191121'),
      isTrue,
    );
  });

  test('barkod bo\'lak bo\'yicha topilishi kerak', () {
    expect(
      matchesProductQuery('iPhone 15', '4780141191121', null, '478014'),
      isTrue,
    );
    expect(
      matchesProductQuery('iPhone 15', '4780141191121', null, '1121'),
      isTrue,
    );
    expect(
      matchesProductQuery('iPhone 15', '4780141191121', null, '999'),
      isFalse,
    );
  });

  test('barkodda bo\'shliq, nuqta va tirnoq e\'tiborsiz', () {
    expect(
      matchesProductQuery('iPhone 15', '478 014 119 1121', null, '4780141191121'),
      isTrue,
    );
    expect(
      matchesProductQuery('iPhone 15', '4780141191121', null, '478.014-119'),
      isTrue,
    );
  });

  test('nom bo\'yicha qidiruv (lotin)', () {
    expect(
      matchesProductQuery('Apple iPhone 15', '123', null, 'iphone'),
      isTrue,
    );
    expect(
      matchesProductQuery('Apple iPhone 15', '123', null, 'samsung'),
      isFalse,
    );
  });

  test('nom bo\'yicha qidiruv (kirill, \\u)', () {
    expect(
      matchesProductQuery(
        '\u042f\u0431\u043b\u043e\u043a\u043e',
        '123',
        null,
        '\u044f\u0431\u043b\u043e\u043a\u043e',
      ),
      isTrue,
    );
    expect(
      matchesProductQuery(
        '\u042f\u0431\u043b\u043e\u043a\u043e',
        '123',
        null,
        '\u0430\u043d\u043e\u043c\u0430\u043b\u0438\u044f',
      ),
      isFalse,
    );
  });

  test('harf registri e\'tiborsiz (lotin va kirill)', () {
    expect(
      matchesProductQuery('Apple iPhone', '123', null, 'APPLE'),
      isTrue,
    );
    expect(
      matchesProductQuery(
        '\u042f\u0431\u043b\u043e\u043a\u043e',
        '123',
        null,
        '\u042f\u0411\u041b\u041e\u041a\u041e',
      ),
      isTrue,
    );
  });

  test('TN VED bo\'yicha qidiruv', () {
    expect(
      matchesProductQuery('Mahsulot', '123', '010121', '010121'),
      isTrue,
    );
    expect(
      matchesProductQuery('Mahsulot', '123', '010121', '0101'),
      isTrue,
    );
    expect(
      matchesProductQuery('Mahsulot', '123', '010121', '9999'),
      isFalse,
    );
  });

  test('bo\'sh so\'rov barcha mahsulotlarga mos keladi', () {
    expect(
      matchesProductQuery('Apple iPhone', '123', null, ''),
      isTrue,
    );
    expect(
      matchesProductQuery('Apple iPhone', '123', null, '   '),
      isTrue,
    );
  });

  test('kirill/lotin o\'xshash harf (C == \\u0421)', () {
    expect(
      matchesProductQuery('Product \u0421ode', '123', null, 'Code'),
      isTrue,
    );
  });
}
