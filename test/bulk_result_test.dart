import 'package:exim_raw/core/bulk_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("muvaffaqiyat va xatolarni jamlaydi", () {
    final result = summarizeBulkAdd([
      const BulkAddItemResult.success('111'),
      const BulkAddItemResult.failure('222', 'Xatolik A'),
      const BulkAddItemResult.success('333'),
    ]);

    expect(result.added, 2);
    expect(result.failed, 1);
    expect(result.summary, "2 qo'shildi, 1 xato");
    expect(result.errors.single.barcode, '222');
    expect(result.errors.single.message, 'Xatolik A');
  });

  test("barchasi muvaffaqiyatli bo'lsa xato yo'q", () {
    final result = summarizeBulkAdd([
      const BulkAddItemResult.success('111'),
      const BulkAddItemResult.success('222'),
    ]);

    expect(result.added, 2);
    expect(result.failed, 0);
    expect(result.errors, isEmpty);
    expect(result.summary, "2 qo'shildi, 0 xato");
  });

  test("barchasi xato bo'lsa hech narsa qo'shilmagan", () {
    final result = summarizeBulkAdd([
      const BulkAddItemResult.failure('111', 'Xatolik A'),
      const BulkAddItemResult.failure('222', 'Xatolik B'),
    ]);

    expect(result.added, 0);
    expect(result.failed, 2);
    expect(result.summary, "0 qo'shildi, 2 xato");
    expect(result.errors.map((item) => item.barcode).toList(), ['111', '222']);
  });

  test("bo'sh ro'yxat nol natija beradi", () {
    final result = summarizeBulkAdd(const []);

    expect(result.added, 0);
    expect(result.failed, 0);
    expect(result.errors, isEmpty);
    expect(result.summary, "0 qo'shildi, 0 xato");
  });

  test('xatolar tartibi saqlanadi', () {
    final result = summarizeBulkAdd([
      const BulkAddItemResult.failure('333', 'Uchinchi'),
      const BulkAddItemResult.success('111'),
      const BulkAddItemResult.failure('222', 'Ikkinchi'),
    ]);

    expect(result.errors.map((item) => item.barcode).toList(), ['333', '222']);
    expect(
      result.errors.map((item) => item.message).toList(),
      ['Uchinchi', 'Ikkinchi'],
    );
  });
}
