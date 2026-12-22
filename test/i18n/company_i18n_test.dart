// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/own_company_screen.dart';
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

  testWidgets('Kompaniya ekrani til almashganda darhol yangilanadi',
      (tester) async {
    _installBackend(_FakeBackend(company: _companyJson()));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CompanyHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Kompaniya'), findsNWidgets(2));
    expect(find.text('Kompaniya rekvizitlari'), findsOneWidget);
    expect(find.text('Asosiy'), findsOneWidget);
    expect(find.text('Nomi *'), findsOneWidget);
    expect(find.text('Yuridik manzil'), findsOneWidget);
    expect(find.text('Direktor ismi'), findsOneWidget);
    expect(find.text('Rekvizitlar'), findsOneWidget);
    expect(find.text('Bank'), findsOneWidget);
    expect(find.text('Bank nomi'), findsOneWidget);
    expect(find.text('Korrespondent'), findsOneWidget);
    expect(find.text('Saqlash'), findsOneWidget);

    // Baza qiymatlari o'zgarmaydi, faqat yorliqlar tarjima qilinadi.
    expect(find.text('Eclair MChJ'), findsOneWidget);
    expect(find.text('Toshkent sh., Yunusobod'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u041a\u043e\u043c\u043f\u0430\u043d\u0438\u044f'),
        findsNWidgets(2));
    expect(
        find.text(
            '\u0420\u0435\u043a\u0432\u0438\u0437\u0438\u0442\u044b \u043a\u043e\u043c\u043f\u0430\u043d\u0438\u0438'),
        findsOneWidget);
    expect(find.text('\u041e\u0441\u043d\u043e\u0432\u043d\u043e\u0435'),
        findsOneWidget);
    expect(find.text('\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 *'),
        findsOneWidget);
    expect(
        find.text(
            '\u042e\u0440\u0438\u0434\u0438\u0447\u0435\u0441\u043a\u0438\u0439 \u0430\u0434\u0440\u0435\u0441'),
        findsOneWidget);
    expect(
        find.text(
            '\u0418\u043c\u044f \u0434\u0438\u0440\u0435\u043a\u0442\u043e\u0440\u0430'),
        findsOneWidget);
    expect(find.text('\u0420\u0435\u043a\u0432\u0438\u0437\u0438\u0442\u044b'),
        findsOneWidget);
    expect(find.text('\u0411\u0430\u043d\u043a'), findsOneWidget);
    expect(
        find.text(
            '\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 \u0431\u0430\u043d\u043a\u0430'),
        findsOneWidget);
    expect(
        find.text(
            '\u041a\u043e\u0440\u0440\u0435\u0441\u043f\u043e\u043d\u0434\u0435\u043d\u0442'),
        findsOneWidget);
    expect(find.text('\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'),
        findsOneWidget);

    expect(find.text('Eclair MChJ'), findsOneWidget);
    expect(find.text('Toshkent sh., Yunusobod'), findsOneWidget);
    expect(find.text('Kompaniya rekvizitlari'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Bo'sh holat til almashganda yangilanadi", (tester) async {
    _installBackend(_FakeBackend(companyStatus: 404));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CompanyHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text("Kompaniya ma'lumotlari kiritilmagan"), findsOneWidget);
    expect(find.text('+ Kompaniya'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0414\u0430\u043d\u043d\u044b\u0435 \u043a\u043e\u043c\u043f\u0430\u043d\u0438\u0438 \u043d\u0435 \u0432\u0432\u0435\u0434\u0435\u043d\u044b'),
        findsOneWidget);
    expect(
        find.text('+ \u041a\u043e\u043c\u043f\u0430\u043d\u0438\u044f'), findsOneWidget);
    expect(find.text("Kompaniya ma'lumotlari kiritilmagan"), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Xato holati tanlangan tilda chiqadi', (tester) async {
    _installBackend(_FakeBackend(companyStatus: 500));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CompanyHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.textContaining('Xatolik:'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.textContaining('\u041e\u0448\u0438\u0431\u043a\u0430:'),
        findsOneWidget);
    expect(find.textContaining('Xatolik:'), findsNothing);
    expect(find.text('\u041f\u043e\u0432\u0442\u043e\u0440\u0438\u0442\u044c'),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("O'chirish tasdig'i va SnackBar tanlangan tilda", (tester) async {
    _installBackend(_FakeBackend(company: _companyJson()));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CompanyHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(find.descendant(of: dialog, matching: find.text("O'chirish")),
        findsNWidgets(2));
    expect(
        find.text(
            "Bu rekvizitlar Hujjatlar (Excel) da ishlatiladi; o'chirilsa hujjatlarda sotuvchi rekvizitlari ko'rsatilmagan holida chiqadi."),
        findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.descendant(
            of: dialog,
            matching: find.text('\u0423\u0434\u0430\u043b\u0435\u043d\u0438\u0435')),
        findsOneWidget);
    expect(
        find.text(
            '\u042d\u0442\u0438 \u0440\u0435\u043a\u0432\u0438\u0437\u0438\u0442\u044b \u0438\u0441\u043f\u043e\u043b\u044c\u0437\u0443\u044e\u0442\u0441\u044f \u0432 \u0434\u043e\u043a\u0443\u043c\u0435\u043d\u0442\u0430\u0445 (Excel); \u043f\u0440\u0438 \u0443\u0434\u0430\u043b\u0435\u043d\u0438\u0438 \u0434\u043e\u043a\u0443\u043c\u0435\u043d\u0442\u044b \u0431\u0443\u0434\u0443\u0442 \u0432\u044b\u0432\u0435\u0434\u0435\u043d\u044b \u0431\u0435\u0437 \u0440\u0435\u043a\u0432\u0438\u0437\u0438\u0442\u043e\u0432 \u043f\u0440\u043e\u0434\u0430\u0432\u0446\u0430.'),
        findsOneWidget);
    expect(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);

    await tester.tap(find.descendant(
        of: dialog,
        matching: find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c')));
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u041a\u043e\u043c\u043f\u0430\u043d\u0438\u044f \u0443\u0434\u0430\u043b\u0435\u043d\u0430'),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Yangi kompaniya formasi va validatsiyasi tarjima qilinadi',
      (tester) async {
    _installBackend(_FakeBackend(companyStatus: 404));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CompanyHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Kompaniya'));
    await tester.pumpAndSettle();

    expect(find.text('Yangi kompaniya'), findsOneWidget);
    expect(find.text('Bekor qilish'), findsOneWidget);
    expect(find.text('Saqlash'), findsOneWidget);

    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    expect(find.text('Kompaniya nomi kiritilmagan'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u041d\u043e\u0432\u0430\u044f \u043a\u043e\u043c\u043f\u0430\u043d\u0438\u044f'),
        findsOneWidget);
    expect(find.text('\u041e\u0442\u043c\u0435\u043d\u0438\u0442\u044c'),
        findsOneWidget);
    expect(find.text('\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'),
        findsOneWidget);

    await tester.ensureVisible(
        find.text('\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'));
    await tester.tap(find.text('\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'));
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 \u043a\u043e\u043c\u043f\u0430\u043d\u0438\u0438 \u043d\u0435 \u0432\u0432\u0435\u0434\u0435\u043d\u043e'),
        findsOneWidget);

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

void _installBackend(_FakeBackend backend) {
  final previous = HttpOverrides.current;
  HttpOverrides.global = _CompanyHttpOverrides(backend);
  addTearDown(() => HttpOverrides.global = previous);
}

Map<String, dynamic> _companyJson() => {
      'id': 1,
      'nomi': 'Eclair MChJ',
      'yuridik_manzil': 'Toshkent sh., Yunusobod',
      'direktor_ismi': 'Ali Valiyev',
      'inn': '123456789',
      'okpo': '12345',
      'okonx': '67890',
      'bank_nomi': 'Asaka bank',
      'bank_manzili': 'Toshkent',
      'hisob_raqami': '12345678901234567890',
      'swift_bik': 'ASACUZ',
      'korrespondent_bank': 'Markaziy bank',
      'korrespondent_swift': 'CBUZUZ',
      'korrespondent_ass': '0001',
    };

class _CompanyHost extends StatelessWidget {
  final AppShellController controller;

  const _CompanyHost({required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppShell(
        navItems: [
          NavItem(
            id: 'company',
            label: 'nav.company',
            icon: Icons.business_outlined,
            builder: (_) => const OwnCompanyScreen(),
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

// --- Soxta HTTP mijozi (jonli API'siz) --------------------------------------

class _FakeBackend {
  final Map<String, dynamic>? company;
  final int companyStatus;

  _FakeBackend({this.company, this.companyStatus = 200});
}

class _CompanyHttpOverrides extends HttpOverrides {
  final _FakeBackend backend;

  _CompanyHttpOverrides(this.backend);

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _FakeHttpClient(backend);
}

class _FakeHttpClient implements HttpClient {
  _FakeHttpClient(this.backend);

  final _FakeBackend backend;

  @override
  bool autoUncompress = true;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpRequest(backend, method, url);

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
  _FakeHttpRequest(this.backend, this.methodName, this.uri);

  final _FakeBackend backend;
  final String methodName;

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
  String get method => methodName;

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  void add(List<int> data) {}

  @override
  Future<HttpClientResponse> close() async {
    final path = uri.path;
    if (path == '/api/own-company') {
      if (methodName == 'GET') {
        final status = backend.companyStatus == 200 && backend.company == null
            ? 404
            : backend.companyStatus;
        if (status != 200) {
          return _FakeHttpResponse('{"detail":"topilmadi"}',
              statusCode: status);
        }
        return _FakeHttpResponse(jsonEncode(backend.company));
      }
      return _FakeHttpResponse(jsonEncode(backend.company ?? {}));
    }
    if (path.startsWith('/api/own-company/')) {
      if (methodName == 'DELETE') return _FakeHttpResponse('{}');
      return _FakeHttpResponse(jsonEncode(backend.company ?? {}));
    }
    return _FakeHttpResponse('{}');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _FakeHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpResponse(this.body, {this.statusCode = 200});

  final String body;

  @override
  final int statusCode;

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
