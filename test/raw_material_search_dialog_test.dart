// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:exim_raw/widgets/raw_material_search_dialog.dart';

void main() {
  final catalog = [
    {'id': 1, 'name': 'Polietilen granulalar', 'code': 'C-007'},
    {'id': 2, 'name': 'Polipropilen granulalar', 'code': 'C 008'},
    {'id': 3, 'name': 'Temir lom', 'code': 'T-10'},
    {'id': 4, 'name': 'Yonmo', 'code': ''},
  ];

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.text('Ochish'));
    await tester.pumpAndSettle();
  }

  testWidgets('"Bog\'lashni olib tashlash" va "Tanlash" tugmalari yo\'q', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                await showRawMaterialSearchDialog(
                  context: tester.element(find.byType(Scaffold)),
                  catalog: catalog,
                );
              },
              child: const Text('Ochish'),
            ),
          ),
        ),
      ),
    );
    await openDialog(tester);

    expect(find.text("Bog'lashni olib tashlash"), findsNothing);
    expect(find.text('Tanlash'), findsNothing);
    expect(find.text('Bekor'), findsOneWidget);
  });

  testWidgets('"c007" kiritilganda C-007 qatori qoladi', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                await showRawMaterialSearchDialog(
                  context: tester.element(find.byType(Scaffold)),
                  catalog: catalog,
                );
              },
              child: const Text('Ochish'),
            ),
          ),
        ),
      ),
    );
    await openDialog(tester);

    await tester.enterText(find.byType(TextField), 'c007');
    await tester.pump();

    expect(find.text('Polietilen granulalar'), findsOneWidget);
    expect(find.text('Polipropilen granulalar'), findsNothing);
    expect(find.text('Temir lom'), findsNothing);
    expect(find.text('Yonmo'), findsNothing);
    expect(find.text('C-007'), findsOneWidget);
  });

  testWidgets('qator bosilganda o\'sha id qaytadi', (tester) async {
    int? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                result = await showRawMaterialSearchDialog(
                  context: tester.element(find.byType(Scaffold)),
                  catalog: catalog,
                );
              },
              child: const Text('Ochish'),
            ),
          ),
        ),
      ),
    );
    await openDialog(tester);

    await tester.tap(find.text('Polipropilen granulalar'));
    await tester.pumpAndSettle();

    expect(result, 2);
  });

  testWidgets('kodsiz qator uchun kod yorliqi yo\'q', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                await showRawMaterialSearchDialog(
                  context: tester.element(find.byType(Scaffold)),
                  catalog: catalog,
                );
              },
              child: const Text('Ochish'),
            ),
          ),
        ),
      ),
    );
    await openDialog(tester);

    await tester.enterText(find.byType(TextField), 'yonmo');
    await tester.pump();

    expect(find.text('Yonmo'), findsOneWidget);
    // Kod bo'sh bo'lgan sabab kod chipi ko'rinmasligi kerak
    expect(find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration,
    ), findsNothing);
  });
}
