// ignore_for_file: deprecated_member_use

import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/order_screen.dart';
import 'package:exim_raw/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await LangController.instance.saveLang(AppLang.uzLatn);
  });

  testWidgets('Buyurtma ekrani til almashganda darhol yangilanadi',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppShellController();
    await tester.pumpWidget(_OrderHost(controller: controller));
    await tester.pumpAndSettle();

    // uz_latn: sarlavha, tugmalar va bo'sh holat kartalari.
    expect(find.text('Buyurtma'), findsNWidgets(2));
    expect(find.text('Yangi buyurtma'), findsNWidgets(2));
    expect(find.text('Tezkor amal'), findsOneWidget);
    expect(find.text('Excel faylni tanlash uchun bosing'), findsOneWidget);

    // Ekran ochiq turib til almashadi (qayta ochilmaydi).
    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u0417\u0430\u043a\u0430\u0437'), findsNWidgets(2));
    expect(find.text('\u041d\u043e\u0432\u044b\u0439 \u0437\u0430\u043a\u0430\u0437'),
        findsNWidgets(2));
    expect(
        find.text(
            '\u0411\u044b\u0441\u0442\u0440\u043e\u0435 \u0434\u0435\u0439\u0441\u0442\u0432\u0438\u0435'),
        findsOneWidget);
    expect(
        find.text(
            '\u041d\u0430\u0436\u043c\u0438\u0442\u0435, \u0447\u0442\u043e\u0431\u044b \u0432\u044b\u0431\u0440\u0430\u0442\u044c Excel-\u0444\u0430\u0439\u043b'),
        findsOneWidget);
    expect(find.text('Tezkor amal'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}

class _OrderHost extends StatelessWidget {
  final AppShellController controller;

  const _OrderHost({required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppShell(
        navItems: [
          NavItem(
            id: 'order',
            label: 'nav.order',
            icon: Icons.upload_file_outlined,
            builder: (_) => const OrderScreen(),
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
