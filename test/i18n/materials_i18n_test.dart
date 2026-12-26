// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/materials_screen.dart';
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

  testWidgets('Siryolar ekrani til almashganda darhol yangilanadi',
      (tester) async {
    _setDesktopSize(tester);
    final previous = HttpOverrides.current;
    HttpOverrides.global = _MaterialsHttpOverrides(empty: true);
    addTearDown(() => HttpOverrides.global = previous);
    final controller = AppShellController();
    await tester.pumpWidget(_MaterialsHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Siryolar'), findsNWidgets(2));
    expect(find.text('Katalog'), findsOneWidget);
    expect(find.text('Kirimlar'), findsOneWidget);
    expect(find.text('Hammasi'), findsOneWidget);
    expect(find.text('Qoldiqda bor'), findsOneWidget);
    expect(find.text("Siryo yo'q"), findsOneWidget);
    expect(find.text('Qayta urinish'), findsNothing);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u041c\u0430\u0442\u0435\u0440\u0438\u0430\u043b\u044b'),
        findsNWidgets(2));
    expect(find.text('\u041a\u0430\u0442\u0430\u043b\u043e\u0433'), findsOneWidget);
    expect(find.text('\u041f\u0440\u0438\u0445\u043e\u0434\u044b'), findsOneWidget);
    expect(find.text('\u0412\u0441\u0435'), findsOneWidget);
    expect(find.text('\u0412 \u043d\u0430\u043b\u0438\u0447\u0438\u0438'),
        findsOneWidget);
    expect(find.text('\u0421\u044b\u0440\u044c\u044f \u043d\u0435\u0442'),
        findsOneWidget);
    expect(find.text("Siryo yo'q"), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Siryo qo'shish dialogi ochiq turib til almashganda yangilanadi",
      (tester) async {
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_MaterialsHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Siryo'));
    await tester.pumpAndSettle();

    expect(find.text('Yangi siryo'), findsOneWidget);
    expect(find.text('Nomi *'), findsOneWidget);
    expect(find.text('Maxsus kod'), findsOneWidget);
    expect(find.text('Birlik'), findsOneWidget);
    expect(find.text("Qo'shish"), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u041d\u043e\u0432\u043e\u0435 \u0441\u044b\u0440\u044c\u0451'),
        findsOneWidget);
    expect(find.text('\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 *'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u043f\u0435\u0446\u0438\u0430\u043b\u044c\u043d\u044b\u0439 \u043a\u043e\u0434'),
        findsOneWidget);
    expect(find.text('\u0415\u0434\u0438\u043d\u0438\u0446\u0430'), findsOneWidget);
    expect(find.text('\u0414\u043e\u0431\u0430\u0432\u0438\u0442\u044c'),
        findsOneWidget);
    expect(find.text('Yangi siryo'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Kirim dialogi, qidiruv va o'chirish tasdig'i tanlangan tilda",
      (tester) async {
    final previous = HttpOverrides.current;
    HttpOverrides.global = _MaterialsHttpOverrides();
    addTearDown(() => HttpOverrides.global = previous);
    _setDesktopSize(tester);
    await LangController.instance.saveLang(AppLang.ru);
    final controller = AppShellController();
    await tester.pumpWidget(_MaterialsHost(controller: controller));
    await tester.pumpAndSettle();

    // Katalog kartasi: yorliqlar tarjima, nom/kod esa o'zgarmaydi.
    expect(find.text('Paxta'), findsOneWidget);
    expect(find.text('\u041a\u043e\u0434: P-1'), findsOneWidget);
    expect(find.text('\u041f\u0440\u0438\u0445\u043e\u0434: 10.0 kg'),
        findsOneWidget);
    expect(find.text('\u0420\u0430\u0441\u0445\u043e\u0434: 2.0 kg'),
        findsOneWidget);
    expect(find.text('\u041e\u0441\u0442\u0430\u0442\u043e\u043a: 8.0 kg'),
        findsOneWidget);

    // Kirimlar tabi.
    await tester.tap(find.text('\u041f\u0440\u0438\u0445\u043e\u0434\u044b'));
    await tester.pumpAndSettle();
    // Mavjud karta tuzilishi ListTile debug ogohlantirishini beradi - uni olib tashlaymiz.
    expect(tester.takeException(), isNull);

    expect(
        find.text(
            '\u041d\u0435\u0442\u0442\u043e: 5 \u043a\u0433  |  \u0411\u0440\u0443\u0442\u0442\u043e: 6 \u043a\u0433'),
        findsOneWidget);
    expect(
        find.text(
            '\u0414\u0435\u043a\u043b\u0430\u0440\u0430\u0446\u0438\u044f: 26003/22.06.2026/0051840  |  \u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u0435: R-1'),
        findsOneWidget);
    expect(find.text('\u0414\u0430\u0442\u0430: 2026-06-22'), findsOneWidget);

    // Kirim qo'shish dialogi.
    await tester.tap(find.text('\u041f\u0440\u0438\u0445\u043e\u0434'));
    await tester.pumpAndSettle();

    expect(find.text('\u041d\u043e\u0432\u044b\u0439 \u043f\u0440\u0438\u0445\u043e\u0434'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u044b\u0440\u044c\u0451 \u0438 \u043a\u043e\u043b\u0438\u0447\u0435\u0441\u0442\u0432\u043e'),
        findsOneWidget);
    expect(find.text('\u0421\u044b\u0440\u044c\u0451 *'), findsOneWidget);
    expect(find.text('\u041d\u0435\u0442\u0442\u043e (\u043a\u0433) *'),
        findsOneWidget);
    expect(find.text('\u0411\u0440\u0443\u0442\u0442\u043e (\u043a\u0433)'),
        findsOneWidget);
    expect(find.text('\u0414\u043e\u043a\u0443\u043c\u0435\u043d\u0442'), findsOneWidget);
    expect(
        find.text(
            '\u041d\u043e\u043c\u0435\u0440 \u0434\u0435\u043a\u043b\u0430\u0440\u0430\u0446\u0438\u0438 *'),
        findsOneWidget);
    expect(
        find.text(
            '\u041d\u043e\u043c\u0435\u0440 \u0440\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u044f *'),
        findsOneWidget);
    expect(find.text('\u0414\u0430\u0442\u0430'), findsOneWidget);
    expect(find.text('\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'),
        findsOneWidget);

    // Xom ashyo qidiruv dialogi.
    await tester.tap(find.byType(TextFormField).first);
    await tester.pumpAndSettle();

    expect(find.text('\u0412\u044b\u0431\u043e\u0440 \u0441\u044b\u0440\u044c\u044f'),
        findsOneWidget);
    expect(
        find.text(
            '\u041f\u043e\u0438\u0441\u043a \u043f\u043e \u043d\u0430\u0437\u0432\u0430\u043d\u0438\u044e \u0438\u043b\u0438 \u043a\u043e\u0434\u0443'),
        findsOneWidget);
    expect(find.text('\u041d\u0430\u0439\u0434\u0435\u043d\u043e: 1'), findsOneWidget);

    await tester.tap(find.text('\u041e\u0442\u043c\u0435\u043d\u0430').last);
    await tester.pumpAndSettle();

    // Kirim dialogini yopish.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // O'chirish tasdig'i.
    await tester.tap(find.byIcon(Icons.delete_outlined));
    await tester.pumpAndSettle();

    expect(find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c \u043f\u0440\u0438\u0445\u043e\u0434'),
        findsOneWidget);
    expect(
        find.text(
            '\u042d\u0442\u043e \u0434\u0435\u0439\u0441\u0442\u0432\u0438\u0435 \u043d\u0435\u043b\u044c\u0437\u044f \u043e\u0442\u043c\u0435\u043d\u0438\u0442\u044c.'),
        findsOneWidget);
    expect(find.text('\u0421\u044b\u0440\u044c\u0451'), findsOneWidget);
    expect(
        find.text(
            '\u041d\u043e\u043c\u0435\u0440 \u0434\u043e\u043a\u0443\u043c\u0435\u043d\u0442\u0430'),
        findsOneWidget);
    expect(find.text('\u041d\u0435\u0442\u0442\u043e'), findsOneWidget);
    expect(find.text('\u0414\u0430\u0442\u0430'), findsOneWidget);
    expect(find.text('\u0418\u0441\u0442\u043e\u0447\u043d\u0438\u043a'), findsOneWidget);
    expect(find.text('\u0418\u043c\u043f\u043e\u0440\u0442'), findsOneWidget);

    await tester.tap(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Xom ashyo tafsiloti til almashganda darhol yangilanadi',
      (tester) async {
    final previous = HttpOverrides.current;
    HttpOverrides.global = _MaterialsHttpOverrides();
    addTearDown(() => HttpOverrides.global = previous);
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_MaterialsHost(controller: controller));
    await _pumpAndSettle(tester);

    await tester.tap(find.text('Paxta'));
    await _pumpAndSettle(tester);

    expect(find.text('Kod: P-1'), findsOneWidget);
    expect(find.text('Kirim'), findsOneWidget);
    expect(find.text('Rasxod'), findsOneWidget);
    expect(find.text('Qoldiq'), findsOneWidget);
    expect(find.text('Biriktirilgan mahsulotlar'), findsOneWidget);
    expect(find.text('1 ta'), findsOneWidget);
    expect(find.text('Rasxod tarixi'), findsOneWidget);
    expect(find.text('Buyurtma: ORD-5'), findsOneWidget);
    expect(find.text('2.5 g/dona'), findsOneWidget);
    expect(find.text('2026-03-01 dan'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await _pumpAndSettle(tester);

    expect(find.text('\u041a\u043e\u0434: P-1'), findsOneWidget);
    expect(find.text('\u041f\u0440\u0438\u0445\u043e\u0434'), findsOneWidget);
    expect(find.text('\u0420\u0430\u0441\u0445\u043e\u0434'), findsOneWidget);
    expect(find.text('\u041e\u0441\u0442\u0430\u0442\u043e\u043a'), findsOneWidget);
    expect(
        find.text(
            '\u041f\u0440\u0438\u0432\u044f\u0437\u0430\u043d\u043d\u044b\u0435 \u0442\u043e\u0432\u0430\u0440\u044b'),
        findsOneWidget);
    expect(find.text('1 \u0448\u0442.'), findsOneWidget);
    expect(
        find.text(
            '\u0418\u0441\u0442\u043e\u0440\u0438\u044f \u0440\u0430\u0441\u0445\u043e\u0434\u0430'),
        findsOneWidget);
    expect(find.text('\u0417\u0430\u043a\u0430\u0437: ORD-5'), findsOneWidget);
    expect(find.text('2.5 \u0433/\u0448\u0442.'), findsOneWidget);
    expect(find.text('\u0441 2026-03-01'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Mahsulot biriktirish dialogi til almashganda yangilanadi',
      (tester) async {
    final previous = HttpOverrides.current;
    HttpOverrides.global = _MaterialsHttpOverrides();
    addTearDown(() => HttpOverrides.global = previous);
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_MaterialsHost(controller: controller));
    await _pumpAndSettle(tester);

    await tester.tap(find.text('Paxta'));
    await _pumpAndSettle(tester);

    await tester.tap(find.byIcon(Icons.link));
    await _pumpAndSettle(tester);

    expect(find.text('Mahsulot biriktirish'), findsOneWidget);
    expect(find.text('Bitta mahsulot'), findsOneWidget);
    expect(find.text("Kategoriya bo'yicha"), findsOneWidget);
    expect(find.text('Mahsulot nomi *'), findsOneWidget);
    expect(find.text('Qidirish uchun yozing...'), findsOneWidget);
    expect(find.text('1 dona uchun necha gram *'), findsOneWidget);
    expect(find.text('Rasxod boshlanish sanasi'), findsOneWidget);
    expect(find.text('Faol'), findsOneWidget);
    expect(find.text('Rasxod hisoblanadi'), findsOneWidget);
    expect(find.text('Bekor'), findsOneWidget);
    expect(find.text('Biriktirish'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await _pumpAndSettle(tester);

    expect(
        find.text(
            '\u041f\u0440\u0438\u0432\u044f\u0437\u0430\u0442\u044c \u0442\u043e\u0432\u0430\u0440'),
        findsOneWidget);
    expect(find.text('\u041e\u0434\u0438\u043d \u0442\u043e\u0432\u0430\u0440'),
        findsOneWidget);
    expect(find.text('\u041f\u043e \u043a\u0430\u0442\u0435\u0433\u043e\u0440\u0438\u0438'),
        findsOneWidget);
    expect(
        find.text('\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 \u0442\u043e\u0432\u0430\u0440\u0430 *'),
        findsOneWidget);
    expect(
        find.text(
            '\u0412\u0432\u0435\u0434\u0438\u0442\u0435 \u0434\u043b\u044f \u043f\u043e\u0438\u0441\u043a\u0430...'),
        findsOneWidget);
    expect(
        find.text('\u0413\u0440\u0430\u043c\u043c \u043d\u0430 1 \u0448\u0442. *'),
        findsOneWidget);
    expect(
        find.text(
            '\u0414\u0430\u0442\u0430 \u043d\u0430\u0447\u0430\u043b\u0430 \u0440\u0430\u0441\u0445\u043e\u0434\u0430'),
        findsOneWidget);
    expect(find.text('\u0410\u043a\u0442\u0438\u0432\u0435\u043d'), findsOneWidget);
    expect(
        find.text(
            '\u0420\u0430\u0441\u0445\u043e\u0434 \u0443\u0447\u0438\u0442\u044b\u0432\u0430\u0435\u0442\u0441\u044f'),
        findsOneWidget);
    expect(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);
    expect(find.text('\u041f\u0440\u0438\u0432\u044f\u0437\u0430\u0442\u044c'),
        findsOneWidget);

    // Kategoriya rejimi.
    await tester
        .tap(find.text('\u041f\u043e \u043a\u0430\u0442\u0435\u0433\u043e\u0440\u0438\u0438'));
    await _pumpAndSettle(tester);

    expect(
        find.text(
            '\u0412\u044b\u0431\u0435\u0440\u0438\u0442\u0435 \u043a\u0430\u0442\u0435\u0433\u043e\u0440\u0438\u044e *'),
        findsOneWidget);
    expect(
        find.text('\u041d\u0430\u0436\u043c\u0438\u0442\u0435 \u0434\u043b\u044f \u043f\u043e\u0438\u0441\u043a\u0430'),
        findsOneWidget);
    expect(
        find.text(
            '\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 \u0438\u043b\u0438 \u0448\u0442\u0440\u0438\u0445-\u043a\u043e\u0434 \u0442\u043e\u0432\u0430\u0440\u0430'),
        findsOneWidget);
    expect(find.text('\u0412\u044b\u0431\u0440\u0430\u043d\u043e: 0 / 0'),
        findsOneWidget);
    expect(find.text('\u0412\u044b\u0431\u0440\u0430\u0442\u044c \u0432\u0441\u0435'),
        findsOneWidget);

    // Kategoriya tanlash dialogi.
    await tester.tap(
        find.text('\u0412\u044b\u0431\u0435\u0440\u0438\u0442\u0435 \u043a\u0430\u0442\u0435\u0433\u043e\u0440\u0438\u044e *'));
    await _pumpAndSettle(tester);

    expect(find.text('\u0412\u044b\u0431\u043e\u0440 \u043a\u0430\u0442\u0435\u0433\u043e\u0440\u0438\u0438'),
        findsOneWidget);
    expect(
        find.text('\u041f\u043e\u0438\u0441\u043a \u043f\u043e \u043d\u0430\u0437\u0432\u0430\u043d\u0438\u044e'),
        findsOneWidget);
    expect(find.text('Asosiy'), findsOneWidget);
    expect(find.text('Asosiy / Seriya'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.en);
    await _pumpAndSettle(tester);

    expect(find.text('Select category'), findsOneWidget);
    expect(find.text('Search by name'), findsOneWidget);
    expect(find.text('Asosiy'), findsOneWidget);

    await tester.tap(find.text('Asosiy / Seriya'));
    await _pumpAndSettle(tester);
    await tester.tap(find.text('Select'));
    await _pumpAndSettle(tester);

    expect(find.text('1 / 2 selected'), findsOneWidget);
    expect(find.text('Unselect all'), findsOneWidget);
    expect(find.text('Attach 1 pcs'), findsOneWidget);
    expect(find.text('Attached'), findsOneWidget);

    await tester.tap(find.text('Attach 1 pcs'));
    await _pumpAndSettle(tester);
    expect(find.text('Positive number, at most 3 decimals'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '2');
    await tester.tap(find.text('Attach 1 pcs'));
    await _pumpAndSettle(tester);

    expect(find.text('Added 1, skipped 0'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Biriktirilgan mahsulot dialoglari til almashganda yangilanadi",
      (tester) async {
    final previous = HttpOverrides.current;
    HttpOverrides.global = _MaterialsHttpOverrides();
    addTearDown(() => HttpOverrides.global = previous);
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_MaterialsHost(controller: controller));
    await _pumpAndSettle(tester);

    await tester.tap(find.text('Paxta'));
    await _pumpAndSettle(tester);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await _pumpAndSettle(tester);

    expect(find.text('Grammni tahrirlash'), findsOneWidget);
    expect(find.text('1 dona uchun necha gram *'), findsOneWidget);
    expect(find.text('Saqlash'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await _pumpAndSettle(tester);

    expect(
        find.text('\u0418\u0437\u043c\u0435\u043d\u0438\u0442\u044c \u0433\u0440\u0430\u043c\u043c\u044b'),
        findsOneWidget);
    expect(
        find.text('\u0413\u0440\u0430\u043c\u043c \u043d\u0430 1 \u0448\u0442. *'),
        findsOneWidget);
    expect(find.text('\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'),
        findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '12.5');
    await tester.tap(find.text('\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'));
    await _pumpAndSettle(tester);

    expect(
        find.text('\u0413\u0440\u0430\u043c\u043c\u044b \u043e\u0431\u043d\u043e\u0432\u043b\u0435\u043d\u044b'),
        findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await _pumpAndSettle(tester);

    expect(
        find.text(
            '\u0423\u0434\u0430\u043b\u0438\u0442\u044c \u043f\u0440\u0438\u0432\u044f\u0437\u043a\u0443?'),
        findsOneWidget);

    await LangController.instance.saveLang(AppLang.uzLatn);
    await _pumpAndSettle(tester);

    expect(find.text('Biriktirish olib tashlansinmi?'), findsOneWidget);

    await tester.tap(find.text("O'chirish"));
    await _pumpAndSettle(tester);

    expect(find.text("Bog'lanishni o'chirish"), findsOneWidget);
    expect(find.text('Nomi'), findsOneWidget);
    expect(find.text("Bog'lanish"), findsOneWidget);
    expect(find.text("Bu amalni qaytarib bo'lmaydi."), findsOneWidget);

    await tester.tap(find.text('Bekor'));
    await _pumpAndSettle(tester);

    await LangController.instance.saveLang(AppLang.ru);
    await _pumpAndSettle(tester);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await _pumpAndSettle(tester);

    expect(
        find.text(
            '\u0423\u0434\u0430\u043b\u0438\u0442\u044c \u043f\u0440\u0438\u0432\u044f\u0437\u043a\u0443?'),
        findsOneWidget);

    await tester.tap(find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c'));
    await _pumpAndSettle(tester);

    expect(
        find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c \u0441\u0432\u044f\u0437\u044c'),
        findsOneWidget);
    expect(find.text('\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435'),
        findsOneWidget);
    expect(find.text('\u0421\u0432\u044f\u0437\u044c'), findsOneWidget);
    expect(
        find.text(
            '\u042d\u0442\u043e \u0434\u0435\u0439\u0441\u0442\u0432\u0438\u0435 \u043d\u0435\u043b\u044c\u0437\u044f \u043e\u0442\u043c\u0435\u043d\u0438\u0442\u044c.'),
        findsOneWidget);

    await tester.tap(find.text('\u041e\u0442\u043c\u0435\u043d\u0430').last);
    await _pumpAndSettle(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Xatodan keyin qayta urinish ma'lumotni qayta yuklaydi",
      (tester) async {
    _setDesktopSize(tester);
    var failCatalog = true;
    final previous = HttpOverrides.current;
    HttpOverrides.global = _RetryMaterialsHttpOverrides(
      shouldFail: () => failCatalog,
    );
    addTearDown(() => HttpOverrides.global = previous);
    final controller = AppShellController();
    await tester.pumpWidget(_MaterialsHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Qayta urinish'), findsOneWidget);
    expect(find.text('Paxta'), findsNothing);

    failCatalog = false;
    await tester.tap(find.text('Qayta urinish'));
    await tester.pumpAndSettle();

    expect(find.text('Paxta'), findsOneWidget);
    expect(find.text('Qayta urinish'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}

void _setDesktopSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Mavjud ListTile debug ogohlantirishlarini olib tashlaydi.
void _takeListTileExceptions(WidgetTester tester) {
  expect(tester.takeException(), isNull);
}

/// Pump qilib, ListTile debug ogohlantirishlarini darhol olib tashlaydi.
Future<void> _pumpAndSettle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  _takeListTileExceptions(tester);
}

class _MaterialsHost extends StatelessWidget {
  final AppShellController controller;

  const _MaterialsHost({required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppShell(
        navItems: [
          NavItem(
            id: 'materials',
            label: 'nav.materials',
            icon: Icons.science_outlined,
            builder: (_) => const MaterialsScreen(),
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

// ─── Soxta HTTP mijozi (jonli API'siz) ───────────────────────────────────────

class _MaterialsHttpOverrides extends HttpOverrides {
  final bool empty;
  _MaterialsHttpOverrides({this.empty = false});

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _FakeHttpClient(empty: empty);
}

class _FakeHttpClient implements HttpClient {
  final bool empty;
  _FakeHttpClient({this.empty = false});

  @override
  bool autoUncompress = true;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpRequest(url, empty: empty);

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void forEach(void Function(String name, List<String> values) action) {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _FakeHttpRequest implements HttpClientRequest {
  _FakeHttpRequest(this.uri, {this.empty = false});

  final bool empty;

  @override
  final Uri uri;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  bool bufferOutput = true;

  @override
  Encoding encoding = utf8;

  @override
  String get method => 'GET';

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  void add(List<int> data) {}

  @override
  Future<HttpClientResponse> close() async {
    if (empty) {
      return _FakeHttpResponse('[]');
    }
    final path = uri.path;
    if (path == '/api/raw-materials-catalog') {
      return _FakeHttpResponse(jsonEncode([
        {
          'id': 1,
          'name': 'Paxta',
          'code': 'P-1',
          'unit': 'kg',
          'total_income': 10,
          'total_expense': 2,
        },
      ]));
    }
    if (path == '/api/material-incomes') {
      return _FakeHttpResponse(jsonEncode([
        {
          'id': 7,
          'material_name': 'Paxta',
          'netto_kg': 5,
          'brutto_kg': 6,
          'doc_number': '26003/22.06.2026/0051840',
          'permit_number': 'R-1',
          'income_date': '2026-06-22',
          'source': 'import',
        },
      ]));
    }
    if (path == '/api/material-expenses') {
      return _FakeHttpResponse(jsonEncode([
        {
          'order_id': 5,
          'order_number': 'ORD-5',
          'expense_date': '2026-06-20',
          'quantity_kg': 1.5,
        },
        {
          'order_id': 5,
          'order_number': 'ORD-5',
          'expense_date': '2026-06-20',
          'quantity_kg': 0.5,
        },
      ]));
    }
    if (path == '/api/product-materials-by-material/1') {
      return _FakeHttpResponse(jsonEncode([
        {
          'id': 3,
          'product_barcode': 'BC-1',
          'product_name': 'Koylak',
          'grams_per_unit': 2.5,
          'is_active': true,
          'active_from': '2026-03-01',
        },
      ]));
    }
    if (path == '/api/products/categories') {
      return _FakeHttpResponse(jsonEncode([
        {
          'id': 1,
          'name': 'Asosiy',
          'series': [
            {'id': 2, 'name': 'Seriya'},
          ],
        },
      ]));
    }
    if (path == '/api/products') {
      return _FakeHttpResponse(jsonEncode([
        {'id': 11, 'barcode': 'BC-1', 'name': 'Koylak'},
        {'id': 12, 'barcode': 'BC-2', 'name': 'Shim'},
      ]));
    }
    if (path == '/api/raw-materials-catalog/1/products/bulk') {
      return _FakeHttpResponse(jsonEncode({'created': 1, 'skipped': 0}));
    }
    if (path == '/api/product-materials/3') {
      return _FakeHttpResponse('{}');
    }
    return _FakeHttpResponse('[]');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _FakeHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpResponse(this.body);

  final String body;

  @override
  int get statusCode => 200;

  @override
  String get reasonPhrase => 'OK';

  @override
  int get contentLength => utf8.encode(body).length;

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => false;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  X509Certificate? get certificate => null;

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  List<Cookie> get cookies => const [];

  @override
  Future<Socket> detachSocket() => throw UnimplementedError();

  @override
  Future<HttpClientResponse> redirect(
          [String? method, Uri? url, bool? followLoops]) =>
      throw UnimplementedError();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([utf8.encode(body)]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

/// Xatadan keyin "Qayta urinish" bosilganda ma'lumotni qayta yuklashni sinov
/// qiladigan holatli soxta HTTP backend.
class _RetryMaterialsHttpOverrides extends HttpOverrides {
  final bool Function() shouldFail;
  _RetryMaterialsHttpOverrides({required this.shouldFail});

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _RetryHttpClient(shouldFail: shouldFail);
}

class _RetryHttpClient implements HttpClient {
  final bool Function() shouldFail;
  _RetryHttpClient({required this.shouldFail});

  @override
  bool autoUncompress = true;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _RetryHttpRequest(url, shouldFail: shouldFail);

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RetryHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void forEach(void Function(String name, List<String> values) action) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RetryHttpRequest implements HttpClientRequest {
  _RetryHttpRequest(this.uri, {required this.shouldFail});

  @override
  final Uri uri;

  @override
  final HttpHeaders headers = _RetryHttpHeaders();

  final bool Function() shouldFail;

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  bool bufferOutput = true;

  @override
  Encoding encoding = utf8;

  @override
  String get method => 'GET';

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  void add(List<int> data) {}

  @override
  Future<HttpClientResponse> close() async {
    final path = uri.path;
    final fail = shouldFail();
    if (path == '/api/raw-materials-catalog') {
      if (fail) {
        return _RetryHttpResponse('', statusCode: 500);
      }
      return _RetryHttpResponse(jsonEncode([
        {'id': 1, 'name': 'Paxta', 'code': 'P-1', 'unit': 'kg',
         'total_income': 10, 'total_expense': 2},
      ]));
    }
    if (path == '/api/material-incomes') {
      return _RetryHttpResponse(jsonEncode([
        {
          'id': 7,
          'material_name': 'Paxta',
          'netto_kg': 5,
          'brutto_kg': 6,
          'doc_number': '26003/22.06.2026/0051840',
          'permit_number': 'R-1',
          'income_date': '2026-06-22',
          'source': 'import',
        },
      ]));
    }
    return _RetryHttpResponse('[]');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RetryHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _RetryHttpResponse(this.body, {this.statusCode = 200});

  final String body;

  @override
  final int statusCode;

  @override
  String get reasonPhrase => 'OK';

  @override
  int get contentLength => utf8.encode(body).length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  HttpHeaders get headers => _RetryHttpHeaders();

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => false;

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  List<Cookie> get cookies => const [];

  @override
  X509Certificate? get certificate => null;

  @override
  Future<Socket> detachSocket() => throw UnimplementedError();

  @override
  Future<HttpClientResponse> redirect(
          [String? method, Uri? url, bool? followLoops]) =>
      throw UnimplementedError();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([utf8.encode(body)]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}
