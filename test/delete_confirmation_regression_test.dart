import 'package:exim_raw/widgets/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets("Dialog tashqarisi bosilganda tasdiq null, o'chirish bajarilmaydi",
      (WidgetTester tester) async {
    bool? confirmed;
    int deleteCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  confirmed = await showConfirmDeleteDialog(
                    context: context,
                    title: "O'chirish",
                    children: const [Text('Element')],
                    confirmText: "O'chirish",
                    cancelText: "Yo'q",
                  );
                  if (confirmed != true) return;
                  deleteCalls++;
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(confirmed, isNull);
    expect(deleteCalls, 0);
  });
}
