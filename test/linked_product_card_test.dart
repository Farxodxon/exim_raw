import 'package:exim_raw/widgets/linked_product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('40 ta biriktirilgan mahsulot kartochkasi toshib ketmaydi',
      (WidgetTester tester) async {
    final products = List<Map<String, dynamic>>.generate(
      40,
      (i) => {
        'product_barcode': 'BARCODE-${i + 1}',
        'product_name':
            "Juda uzun mahsulot nomi ${i + 1} - qo'shimcha tavsif bilan",
        'grams_per_unit': 2.5,
        'is_active': i.isEven,
        'active_from': '2026-03-01',
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: products
                  .map((product) => LinkedProductCard(product: product))
                  .toList(),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(LinkedProductCard), findsNWidgets(40));

    final nameFinder = find.text(
      "Juda uzun mahsulot nomi 1 - qo'shimcha tavsif bilan",
    );
    expect(nameFinder, findsOneWidget);
    final nameWidget = tester.widget<Text>(nameFinder);
    expect(nameWidget.maxLines, isNull);
    expect(nameWidget.overflow, isNot(TextOverflow.ellipsis));
  });

  testWidgets('tahrirlash dialogi grammni callback orqali qaytaradi',
      (WidgetTester tester) async {
    double? editedGrams;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LinkedProductCard(
            product: {
              'product_barcode': 'BARCODE-EDIT',
              'product_name': 'Tahrirlanadigan mahsulot',
              'grams_per_unit': 2.5,
              'is_active': true,
              'active_from': '2026-03-01',
            },
            onEdit: (grams) async {
              editedGrams = grams;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Tahrirlash'));
    await tester.pumpAndSettle();
    expect(find.text('Grammni tahrirlash'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '0');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Musbat son kiriting'), findsOneWidget);
    expect(editedGrams, isNull);

    await tester.enterText(find.byType(TextFormField), '12.5');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    expect(editedGrams, 12.5);
    expect(find.text('Grammni tahrirlash'), findsNothing);
  });

  testWidgets("o'chirish callbacki faqat tasdiqlanganda chaqiriladi",
      (WidgetTester tester) async {
    var deleted = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LinkedProductCard(
            product: {
              'product_barcode': 'BARCODE-DELETE',
              'product_name': "O'chiriladigan mahsulot",
              'grams_per_unit': 3,
              'is_active': true,
              'active_from': null,
            },
            onDelete: () async {
              deleted++;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip("O'chirish"));
    await tester.pumpAndSettle();
    expect(find.text('Biriktirish olib tashlansinmi?'), findsOneWidget);

    await tester.tap(find.text('Bekor'));
    await tester.pumpAndSettle();
    expect(deleted, 0);

    await tester.tap(find.byTooltip("O'chirish"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("O'chirish"));
    await tester.pumpAndSettle();

    expect(deleted, 1);
  });
}
