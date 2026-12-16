import 'package:exim_raw/core/own_company_form.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("payload 13 kalitni to'liq qamrab oladi", () {
    final payload = buildOwnCompanyPayload(nomi: 'Kompaniya');

    expect(payload.length, 13);
    expect(payload.keys.toSet(), ownCompanyPayloadKeys.toSet());
    expect(payload['yuridik_manzil'], isNull);
  });

  test('matnlar trim qilinadi', () {
    final payload = buildOwnCompanyPayload(
      nomi: '  Eclair  ',
      yuridikManzil: '  Toshkent  ',
      direktorIsmi: '  Ali  ',
      inn: ' 123456789 ',
      okpo: ' 12345 ',
      okonx: ' 67890 ',
      bankNomi: '  Bank  ',
      bankManzili: '  Bank manzili  ',
      hisobRaqami: ' 12345678901234567890 ',
      swiftBik: '  ABCUZ  ',
      korrespondentBank: '  Korrespondent  ',
      korrespondentSwift: '  DEFUZ  ',
      korrespondentAss: '  0001  ',
    );

    expect(payload['nomi'], 'Eclair');
    expect(payload['yuridik_manzil'], 'Toshkent');
    expect(payload['direktor_ismi'], 'Ali');
    expect(payload['inn'], '123456789');
    expect(payload['okpo'], '12345');
    expect(payload['okonx'], '67890');
    expect(payload['bank_nomi'], 'Bank');
    expect(payload['bank_manzili'], 'Bank manzili');
    expect(payload['hisob_raqami'], '12345678901234567890');
    expect(payload['swift_bik'], 'ABCUZ');
    expect(payload['korrespondent_bank'], 'Korrespondent');
    expect(payload['korrespondent_swift'], 'DEFUZ');
    expect(payload['korrespondent_ass'], '0001');
  });

  test('boshidagi nollar saqlanadi', () {
    final payload = buildOwnCompanyPayload(
      nomi: 'Eclair',
      inn: '001234567890',
      okpo: '00012345',
      hisobRaqami: '00001234567890123456',
    );

    expect(payload['inn'], '001234567890');
    expect(payload['okpo'], '00012345');
    expect(payload['hisob_raqami'], '00001234567890123456');
  });

  test('bosh nomi rad etiladi', () {
    expect(validateOwnCompanyName(null), isNotNull);
    expect(validateOwnCompanyName('   '), isNotNull);
    expect(validateOwnCompanyName('Eclair'), isNull);
    expect(
      () => buildOwnCompanyPayload(nomi: '   '),
      throwsArgumentError,
    );
  });
}
