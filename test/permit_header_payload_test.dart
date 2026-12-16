import 'package:exim_raw/core/permit_header_payload.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('payload aynan 5 ta sarlavha kalitidan iborat', () {
    final payload = buildPermitHeaderPayload({
      'permit_number': '26003/22.06.2026/0051840',
      'permit_date': '2026-06-22',
      'valid_until': '2026-12-31',
      'contract_ids': ['A-1'],
      'notes': 'Izoh',
    });

    expect(payload.length, 5);
    expect(payload.keys.toSet(), permitHeaderPayloadKeys.toSet());
  });

  test("materials, products, product_lines, lines kalitlari yo'q", () {
    final payload = buildPermitHeaderPayload({
      'permit_number': '26003/22.06.2026/0051840',
      'materials': [
        {'line_no': 1},
      ],
      'products': [
        {'product_barcode': '123'},
      ],
      'product_lines': [
        {'id': 1},
      ],
      'lines': [
        {'id': 1},
      ],
    });

    expect(payload.containsKey('materials'), isFalse);
    expect(payload.containsKey('products'), isFalse);
    expect(payload.containsKey('product_lines'), isFalse);
    expect(payload.containsKey('lines'), isFalse);
  });

  test("bo'sh valid_until va notes null bo'ladi", () {
    final payload = buildPermitHeaderPayload({
      'permit_number': '26003/22.06.2026/0051840',
      'valid_until': '   ',
      'notes': '',
    });

    expect(payload['valid_until'], isNull);
    expect(payload['notes'], isNull);
  });

  test('permit_number trim qilinadi', () {
    final payload = buildPermitHeaderPayload({
      'permit_number': '  26003/22.06.2026/0051840  ',
    });

    expect(payload['permit_number'], '26003/22.06.2026/0051840');
  });

  test("manbada bolalar maydonlari bo'lsa ham payloadga o'tmaydi", () {
    final payload = buildPermitHeaderPayload({
      'permit_number': ' 26003/22.06.2026/0051840 ',
      'permit_date': '2026-06-22',
      'valid_until': '2026-12-31',
      'contract_ids': ['A-1', 'B-2'],
      'notes': '  Izoh  ',
      'materials': [
        {'line_no': 1},
      ],
      'products': [
        {'product_barcode': '123'},
      ],
      'product_lines': [
        {'id': 1},
      ],
      'lines': [
        {'id': 1},
      ],
    });

    expect(payload.length, 5);
    expect(payload['contract_ids'], ['A-1', 'B-2']);
    expect(payload['notes'], 'Izoh');
  });
}
