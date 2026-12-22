// ignore_for_file: deprecated_member_use

import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/orders_history_screen.dart';
import 'package:exim_raw/widgets/app_shell.dart';
import 'package:exim_raw/widgets/expense_report_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await LangController.instance.saveLang(AppLang.uzLatn);
  });

  testWidgets('Tarix ekrani til almashganda darhol yangilanadi',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppShellController();
    await tester.pumpWidget(_HistoryHost(controller: controller));
    await tester.pumpAndSettle();

    // API so'rovi test muhitida bloklangan (jonli serverga chiqmaydi),
    // shuning uchun bo'sh holat ko'rinadi.
    expect(find.text('Tarix'), findsNWidgets(2));
    expect(find.text("Buyurtmalar yo'q"), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u0418\u0441\u0442\u043e\u0440\u0438\u044f'),
        findsNWidgets(2));
    expect(find.text('\u0417\u0430\u043a\u0430\u0437\u043e\u0432 \u043d\u0435\u0442'),
        findsOneWidget);
    expect(find.text("Buyurtmalar yo'q"), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Rasxod ko'rinishi tanlangan tilda chiqadi", (tester) async {
    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExpenseReportView(
              materials: [
                {
                  'material_name': 'Paxta',
                  'material_code': 'P-1',
                  'total_kg': 2.5,
                  'items': const [],
                },
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Paxta'), findsOneWidget);
    expect(find.text('2.500 kg'), findsOneWidget);
    expect(
        find.text('\u041a\u043e\u0434: P-1'), findsOneWidget);
  });
}

class _HistoryHost extends StatelessWidget {
  final AppShellController controller;

  const _HistoryHost({required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppShell(
        navItems: [
          NavItem(
            id: 'history',
            label: 'nav.history',
            icon: Icons.receipt_long_outlined,
            builder: (_) => const OrdersHistoryScreen(),
          ),
        ],
        selectedIndex: 0,
        onSelected: (_) {},
        controller: controller,
        profileTooltip: '',
        onLogout: () {},
      ),
    );
  }
}
