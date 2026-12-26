import 'package:exim_raw/core/number_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("butun qiymat mingliklar bilan", () {
    expect(formatQty("16080.000000"), "16 080");
    expect(formatQty(16080), "16 080");
  });

  test("kasr qismi uch xonagacha", () {
    expect(formatQty(4532.5), "4 532.5");
    expect(formatQty(4532.500), "4 532.5");
  });

  test("null va yaroqsiz qiymat", () {
    expect(formatQty(null), "-");
    expect(formatQty("abc"), "-");
    expect(formatQty(""), "-");
    expect(formatUsd(null), "-");
  });

  test("nol", () {
    expect(formatQty(0), "0");
  });

  test("usd doim ikki kasr", () {
    expect(formatUsd(3180000), "3 180 000.00");
    expect(formatUsd("3180000.000000"), "3 180 000.00");
    expect(formatUsd(0), "0.00");
  });

  test("xom string ko'rsatishda", () {
    expect(formatQtyDisplay("21600.000000000000000000000000"), "21 600");
    expect(formatQtyDisplay("0.000000000000000000000000"), "0");
    expect(formatQtyDisplay("1234.500"), "1 234.5");
    expect(formatQtyDisplay("0.0005"), "0.0005");
  });

  test("manfiy son va yaxlitlash", () {
    expect(formatQtyDisplay("-1234.500"), "-1 234.5");
    expect(formatQtyDisplay("-21600.000000000000000000000000"), "-21 600");
    expect(formatQtyDisplay("-0.000000000000000000000000"), "0");
    expect(formatQtyDisplay("1.9999999"), "2");
    expect(formatQtyDisplay(""), "-");
    expect(formatQtyDisplay("abc"), "-");
  });
}
