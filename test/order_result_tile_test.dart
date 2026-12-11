import 'package:exim_raw/widgets/order_result_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets("Topilmadi qatorida ikkita amal tugmasi ko'rinadi",
      (tester) async {
    var addPressed = 0;
    var fixPressed = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: OrderResultTile(
          item: {
            'barcode': '4780023323602',
            'quantity': 12,
            'found': false,
          },
          onAddNewProduct: () => addPressed++,
          onFixExistingProduct: () => fixPressed++,
        ),
      ),
    ));

    expect(find.text("Yangi mahsulot qo'shish"), findsOneWidget);
    expect(find.text('Mavjud mahsulotni tuzatish'), findsOneWidget);

    await tester.tap(find.text("Yangi mahsulot qo'shish"));
    await tester.tap(find.text('Mavjud mahsulotni tuzatish'));
    expect(addPressed, 1);
    expect(fixPressed, 1);
  });

  testWidgets("Topilgan qatorda amal tugmalari ko'rinmaydi", (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: OrderResultTile(
          item: {
            'barcode': '4780023323602',
            'quantity': 12,
            'found': true,
            'product': {'name': 'Test mahsulot'},
          },
          onAddNewProduct: () {},
          onFixExistingProduct: () {},
        ),
      ),
    ));

    expect(find.text("Yangi mahsulot qo'shish"), findsNothing);
    expect(find.text('Mavjud mahsulotni tuzatish'), findsNothing);
    expect(find.text('Test mahsulot'), findsOneWidget);
  });
}
