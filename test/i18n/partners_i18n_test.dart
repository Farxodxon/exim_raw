// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/partners_screen.dart';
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

  testWidgets('Hamkorlar ekrani til almashganda darhol yangilanadi',
      (tester) async {
    _installBackend(_FakeBackend(
      partners: [_partnerJson()],
      orders: [_orderJson()],
    ));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PartnersHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Hamkorlar'), findsNWidgets(2));
    expect(find.text('Hamkor'), findsOneWidget);
    expect(find.text('Alpha Trade'), findsOneWidget);
    // Baza ma'lumotlari o'zgarmaydi, faqat "Shartnoma" yorlig'i tarjima.
    expect(find.text('MCHJ \u2022 Uzbekistan \u2022 Shartnoma: C-77'),
        findsOneWidget);
    expect(find.text('Buyurtmalar: 1'), findsOneWidget);
    expect(find.text('Nofaol'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u041f\u0430\u0440\u0442\u043d\u0435\u0440\u044b'),
        findsNWidgets(2));
    expect(find.text('\u041f\u0430\u0440\u0442\u043d\u0435\u0440'), findsOneWidget);
    expect(find.text('Alpha Trade'), findsOneWidget);
    expect(find.text('MCHJ \u2022 Uzbekistan \u2022 \u0414\u043e\u0433\u043e\u0432\u043e\u0440: C-77'),
        findsOneWidget);
    expect(find.text('\u0417\u0430\u043a\u0430\u0437\u044b: 1'), findsOneWidget);
    expect(find.text('\u041d\u0435\u0430\u043a\u0442\u0438\u0432\u0435\u043d'),
        findsOneWidget);
    expect(find.text('Hamkorlar'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Bo'sh holat til almashganda yangilanadi", (tester) async {
    _installBackend(_FakeBackend());
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PartnersHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Hamkorlar mavjud emas'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u041d\u0435\u0442 \u043f\u0430\u0440\u0442\u043d\u0435\u0440\u043e\u0432'),
        findsOneWidget);
    expect(find.text('Hamkorlar mavjud emas'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Xato holati tanlangan tilda chiqadi', (tester) async {
    _installBackend(_FakeBackend(partnersStatus: 500));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PartnersHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.textContaining('Xatolik:'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.textContaining('\u041e\u0448\u0438\u0431\u043a\u0430:'),
        findsOneWidget);
    expect(find.textContaining('Xatolik:'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Qo'shish dialogi ochiq turib til almashganda yangilanadi",
      (tester) async {
    _installBackend(_FakeBackend());
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PartnersHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hamkor'));
    await tester.pumpAndSettle();

    expect(find.text('Yangi hamkor'), findsOneWidget);
    expect(find.text('Firma nomi *'), findsOneWidget);
    expect(find.text('Firma turi'), findsOneWidget);
    expect(find.text('MCHJ (OOO)'), findsOneWidget);
    expect(find.text('Shartnoma raqami'), findsOneWidget);
    expect(find.text('Davlati'), findsOneWidget);
    expect(find.text('Faol'), findsOneWidget);
    expect(find.text('Bekor'), findsOneWidget);
    expect(find.text("Qo'shish"), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u041d\u043e\u0432\u044b\u0439 \u043f\u0430\u0440\u0442\u043d\u0435\u0440'),
        findsOneWidget);
    expect(find.text('\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 \u0444\u0438\u0440\u043c\u044b *'),
        findsOneWidget);
    expect(find.text('\u0422\u0438\u043f \u0444\u0438\u0440\u043c\u044b'), findsOneWidget);
    expect(find.text('\u041e\u041e\u041e'), findsOneWidget);
    expect(find.text('\u041d\u043e\u043c\u0435\u0440 \u0434\u043e\u0433\u043e\u0432\u043e\u0440\u0430'),
        findsOneWidget);
    expect(find.text('\u0421\u0442\u0440\u0430\u043d\u0430'), findsOneWidget);
    expect(find.text('\u0410\u043a\u0442\u0438\u0432\u0435\u043d'), findsOneWidget);
    expect(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);
    expect(find.text('\u0414\u043e\u0431\u0430\u0432\u0438\u0442\u044c'), findsOneWidget);
    expect(find.text('Yangi hamkor'), findsNothing);

    await tester.tap(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("O'chirish tasdig'i va SnackBar tanlangan tilda", (tester) async {
    _installBackend(_FakeBackend(partners: [_partnerJson()]));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PartnersHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text("O'chirish"), findsNWidgets(2));
    expect(find.text('"Alpha Trade" hamkorini o\'chirmoqchimisiz?'),
        findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c'),
        findsNWidgets(2));
    expect(
        find.text(
            '\u0423\u0434\u0430\u043b\u0438\u0442\u044c \u043f\u0430\u0440\u0442\u043d\u0435\u0440\u0430 "Alpha Trade"?'),
        findsOneWidget);

    await tester.tap(find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c').last);
    await tester.pumpAndSettle();

    expect(find.text('\u041f\u0430\u0440\u0442\u043d\u0435\u0440 \u0443\u0434\u0430\u043b\u0435\u043d'),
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
  HttpOverrides.global = _PartnersHttpOverrides(backend);
  addTearDown(() => HttpOverrides.global = previous);
}

Map<String, dynamic> _partnerJson() => {
      'id': 1,
      'firma_nomi': 'Alpha Trade',
      'firma_turi': 'MCHJ',
      'shartnoma_raqami': 'C-77',
      'davlati': 'Uzbekistan',
      'faolligi': false,
    };

Map<String, dynamic> _orderJson() => {
      'id': 5,
      'order_number': 'ORD-5',
      'partner_id': 1,
    };

class _PartnersHost extends StatelessWidget {
  final AppShellController controller;

  const _PartnersHost({required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppShell(
        navItems: [
          NavItem(
            id: 'partners',
            label: 'nav.partners',
            icon: Icons.handshake_outlined,
            builder: (_) => const PartnersScreen(),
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
  final List<Map<String, dynamic>> partners;
  final List<Map<String, dynamic>> orders;
  final int partnersStatus;

  _FakeBackend({
    this.partners = const [],
    this.orders = const [],
    this.partnersStatus = 200,
  });
}

class _PartnersHttpOverrides extends HttpOverrides {
  final _FakeBackend backend;

  _PartnersHttpOverrides(this.backend);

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
    if (path == '/api/partners') {
      if (methodName != 'GET') {
        return _FakeHttpResponse('{}');
      }
      if (backend.partnersStatus != 200) {
        return _FakeHttpResponse('{"detail":"boom"}',
            statusCode: backend.partnersStatus);
      }
      return _FakeHttpResponse(jsonEncode(backend.partners));
    }
    if (path.startsWith('/api/partners/')) {
      return _FakeHttpResponse('{}');
    }
    if (path == '/api/orders') {
      return _FakeHttpResponse(jsonEncode(backend.orders));
    }
    return _FakeHttpResponse('[]');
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
