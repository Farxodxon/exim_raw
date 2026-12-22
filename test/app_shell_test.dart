import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/widgets/app_shell.dart';
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await LangController.instance.saveLang(AppLang.uzLatn);
  });

  Future<void> setDesktopSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('sidebar tanlovi faol sahifani almashtiradi', (tester) async {
    await setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_ShellTestHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Buyurtma sahifasi'), findsOneWidget);
    await tester.tap(find.text('Tarix'));
    await tester.pumpAndSettle();
    expect(find.text('Tarix sahifasi'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('sidebar yig\u0027iladi va yoyiladi', (tester) async {
    await setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_ShellTestHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Yon panelni yig\u0027ish'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Buyurtma'), findsOneWidget);

    await tester.tap(find.byTooltip('Yon panelni yoyish'));
    await tester.pumpAndSettle();
    expect(find.text('Buyurtma'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('PageChrome sarlavhasi va asosiy amal ko\u0027rinadi', (tester) async {
    await setDesktopSize(tester);
    final controller = AppShellController();
    var primaryPressed = 0;
    controller.register(
      'order',
      PageChrome(
        title: 'Buyurtma oynasi',
        count: 3,
        primaryLabel: 'Yangi buyurtma',
        onPrimary: () => primaryPressed++,
      ),
    );
    controller.activate('order');

    await tester.pumpWidget(_ShellTestHost(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Buyurtma oynasi'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.text('Yangi buyurtma'));
    expect(primaryPressed, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('PageChrome yo\u0027q bo\u0027lsa eski umumiy AppBar nomi qoladi', (tester) async {
    await setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_ShellTestHost(controller: controller));
    await tester.pumpAndSettle();

    final legacyAppBar = find.byType(AppBar).first;
    expect(
      find.descendant(
        of: legacyAppBar,
        matching: find.text('Exim Raw Control'),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('sidebar yorlig\u0027i til almashganda yangilanadi', (tester) async {
    await setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_ShellTestHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Buyurtma'), findsOneWidget);
    expect(find.byTooltip('Til'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u0417\u0430\u043a\u0430\u0437'), findsOneWidget);
    expect(find.text('Buyurtma'), findsNothing);
    expect(find.byTooltip('\u042f\u0437\u044b\u043a'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}

class _ShellTestHost extends StatefulWidget {
  final AppShellController controller;

  const _ShellTestHost({required this.controller});

  @override
  State<_ShellTestHost> createState() => _ShellTestHostState();
}

class _ShellTestHostState extends State<_ShellTestHost> {
  int _selectedIndex = 0;

  late final List<NavItem> _items = [
    NavItem(
      id: 'order',
      label: 'nav.order',
      icon: Icons.upload_file_outlined,
      builder: (_) => const Scaffold(body: Center(child: Text('Buyurtma sahifasi'))),
    ),
    NavItem(
      id: 'history',
      label: 'nav.history',
      icon: Icons.receipt_long_outlined,
      builder: (_) => const Scaffold(body: Center(child: Text('Tarix sahifasi'))),
    ),
  ];

  @override
  Widget build(BuildContext context) => MaterialApp(
        home: AppShell(
          navItems: _items,
          selectedIndex: _selectedIndex,
          onSelected: (index) => setState(() => _selectedIndex = index),
          controller: widget.controller,
          profileTooltip: 'test@example.com',
          onLogout: () {},
        ),
      );
}
