import 'dart:convert';

import 'package:exim_raw/core/bulk_attach_payload.dart';
import 'package:exim_raw/models/product.dart';
import 'package:exim_raw/models/product_category.dart';
import 'package:flutter_test/flutter_test.dart';

BulkAttachCandidate _candidate(
  String barcode, {
  bool attached = false,
  bool selected = true,
}) {
  return BulkAttachCandidate(
    barcode: barcode,
    name: 'Mahsulot $barcode',
    attached: attached,
    selected: selected,
  );
}

void main() {
  group('buildBulkAttachPayload', () {
    test('vergulli gramm 9,445 ni 9.445 qilib yuboradi', () {
      final result = buildBulkAttachPayload(
        categoryId: 7,
        gramsText: '9,445',
        activeFromText: null,
        isActive: true,
        candidates: [_candidate('111')],
      );

      expect(result.error, isNull);
      expect(result.payload!['grams_per_unit'], 9.445);
      expect(jsonEncode(result.payload), contains('"grams_per_unit":9.445'));
      expect(result.payload!['active_from'], isNull);
    });

    test('belgilanmagan va biriktirilganlarni tashlaydi, takrorlarni dedup qiladi', () {
      final result = buildBulkAttachPayload(
        categoryId: 7,
        gramsText: '2.5',
        activeFromText: '2026-03-01',
        isActive: false,
        candidates: [
          _candidate('111'),
          _candidate('111'),
          _candidate('222', selected: false),
          _candidate('333', attached: true),
          _candidate('444'),
        ],
      );

      expect(result.error, isNull);
      expect(result.payload!['barcodes'], ['111', '444']);
      expect(result.payload!['category_id'], 7);
      expect(result.payload!['active_from'], '2026-03-01');
      expect(result.payload!['is_active'], isFalse);
    });

    test("bo'sh tanlov xato qaytaradi", () {
      final result = buildBulkAttachPayload(
        categoryId: 7,
        gramsText: '1',
        activeFromText: null,
        isActive: true,
        candidates: [
          _candidate('111', selected: false),
          _candidate('222', attached: true),
        ],
      );

      expect(result.payload, isNull);
      expect(result.error, "Kamida bitta mahsulot tanlang");
    });

    test("noto'g'ri gramm va sana rad etiladi", () {
      for (final grams in ['0', '-1', '9,4455', 'abc', '']) {
        final result = buildBulkAttachPayload(
          categoryId: 7,
          gramsText: grams,
          activeFromText: null,
          isActive: true,
          candidates: [_candidate('111')],
        );
        expect(result.payload, isNull, reason: 'grams=$grams');
        expect(result.error, isNotNull, reason: 'grams=$grams');
      }
      final badDate = buildBulkAttachPayload(
        categoryId: 7,
        gramsText: '1',
        activeFromText: '2026-1-1',
        isActive: true,
        candidates: [_candidate('111')],
      );
      expect(badDate.payload, isNull);
      expect(badDate.error, "Sana YYYY-MM-DD formatida bo'lishi kerak");
    });

    test('kategoriya va kandidatlar sof quriladi', () {
      final options = buildCategoryOptions([
        ProductCategory(
          id: 1,
          name: 'Asosiy',
          series: [CategorySeries(id: 2, name: 'Seriya')],
        ),
      ]);
      expect(options.map((option) => option.id), [1, 2]);
      expect(options.last.label, 'Asosiy / Seriya');

      final candidates = buildBulkAttachCandidates(
        [
          Product(id: 1, barcode: '111', name: 'Birinchi'),
          Product(id: 2, barcode: '111', name: 'Takror'),
          Product(id: 3, barcode: '222', name: 'Ikkinchi'),
        ],
        {'222'},
      );
      expect(candidates.map((item) => item.barcode), ['111', '222']);
      expect(candidates.last.attached, isTrue);
      expect(candidates.last.selected, isFalse);
    });

    test('javob xabari lotincha va 0 qiymatlarga bardoshli', () {
      expect(bulkAttachMessage({'created': 3, 'skipped': 2}), "Qo'shildi 3, o'tkazildi 2");
      expect(bulkAttachMessage({}), "Qo'shildi 0, o'tkazildi 0");
    });
  });
}
