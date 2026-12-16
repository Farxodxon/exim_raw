import 'package:exim_raw/core/permit_lines.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("qatorga bog'langan mahsulotlarni sanaydi", () {
    final products = [
      {'id': 1, 'product_barcode': '111', 'line_id': 10},
      {'id': 2, 'product_barcode': '222', 'line_id': 10},
      {'id': 3, 'product_barcode': '333', 'line_id': 20},
      {'id': 4, 'product_barcode': '444', 'line_id': null},
    ];

    expect(countLinkedProducts(products, 10), 2);
    expect(countLinkedProducts(products, 20), 1);
    expect(countLinkedProducts(products, 30), 0);
  });

  test("line_id matn ko'rinishida ham sanaladi", () {
    final products = [
      {'id': 1, 'line_id': '10'},
      {'id': 2, 'line_id': 10},
      {'id': 3, 'line_id': null},
    ];

    expect(countLinkedProducts(products, 10), 2);
  });

  test("bog'langan mahsulot yo'q bo'lsa oddiy xabar", () {
    expect(
      lineDeleteMessage('Kurtka', 0),
      "\"Kurtka\" qatori o'chiriladi.",
    );
  });

  test("bog'langan mahsulot soni xabarida ko'rsatiladi", () {
    expect(
      lineDeleteMessage('Kurtka', 3),
      "\"Kurtka\" qatori o'chiriladi va unga bog'langan 3 ta mahsulot ham o'chiriladi.",
    );
  });

  test("bo'sh nom bilan ham xabar quriladi", () {
    expect(
      lineDeleteMessage('   ', 2),
      "Qator o'chiriladi va unga bog'langan 2 ta mahsulot ham o'chiriladi.",
    );
  });
}
