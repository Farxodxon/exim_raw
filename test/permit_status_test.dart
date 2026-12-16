import 'package:exim_raw/core/permit_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 16);

  test("o'tgan sana expired bo'ladi", () {
    expect(permitStatus('2026-12-15', today), PermitStatus.expired);
  });

  test("bugungi sana soon bo'ladi", () {
    expect(permitStatus('2026-12-16', today), PermitStatus.soon);
  });

  test("30 kun ichidagi sana soon bo'ladi", () {
    expect(permitStatus('2027-01-15', today), PermitStatus.soon);
  });

  test("30 kundan keyingi sana active bo'ladi", () {
    expect(permitStatus('2027-01-16', today), PermitStatus.active);
  });

  test("uzoq kelajakdagi sana active bo'ladi", () {
    expect(permitStatus('2027-06-30', today), PermitStatus.active);
  });

  test("null sana unknown bo'ladi", () {
    expect(permitStatus(null, today), PermitStatus.unknown);
  });

  test("noto'g'ri format unknown bo'ladi", () {
    expect(permitStatus('not-a-date', today), PermitStatus.unknown);
    expect(permitStatus('', today), PermitStatus.unknown);
  });

  test("vaqt qismi bor sana hisoblanadi", () {
    expect(permitStatus('2026-12-16T10:30:00', today), PermitStatus.soon);
  });
}
