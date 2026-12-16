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
}
