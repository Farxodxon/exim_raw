// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/products_screen.dart';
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

  testWidgets('Mahsulotlar ekrani til almashganda darhol yangilanadi',
      (tester) async {
    _useFakeHttp();
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_ProductsHost(controller: controller));
    await _pumpAndSettle(tester);

    expect(find.text('Mahsulotlar'), findsNWidgets(2));
    expect(find.text('Nomi, barkod yoki TN VED...'), findsOneWidget);
    expect(find.text('Hammasi'), findsOneWidget);
    expect(find.text('Barkod: BC-1'), findsOneWidget);
    expect(find.text('10 dona/quti'), findsOneWidget);
    expect(find.text('TN: 6205200000'), findsOneWidget);
    expect(find.text('0.0500 m\u00b3/quti'), findsOneWidget);
    expect(find.text("O'lchami yo'q"), findsOneWidget);
    expect(find.text('Koylak'), findsOneWidget);
    expect(find.text('\$12.50'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await _pumpAndSettle(tester);

    expect(find.text('\u041f\u0440\u043e\u0434\u0443\u043a\u0446\u0438\u044f'),
        findsNWidgets(2));
    expect(
        find.text(
            '\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435, \u0448\u0442\u0440\u0438\u0445\u043a\u043e\u0434 \u0438\u043b\u0438 \u0422\u041d \u0412\u042d\u0414...'),
        findsOneWidget);
    expect(find.text('\u0412\u0441\u0435'), findsOneWidget);
    expect(
        find.text(
            '\u0428\u0442\u0440\u0438\u0445\u043a\u043e\u0434: BC-1'),
        findsOneWidget);
    expect(
        find.text(
            '10 \u0448\u0442/\u043a\u043e\u0440\u043e\u0431\u043a\u0430'),
        findsOneWidget);
    expect(
        find.text(
            '\u0422\u041d \u0412\u042d\u0414: 6205200000'),
        findsOneWidget);
    expect(
        find.text(
            '0.0500 \u043c\u00b3/\u043a\u043e\u0440\u043e\u0431\u043a\u0430'),
        findsOneWidget);
    expect(
        find.text('\u041d\u0435\u0442 \u0440\u0430\u0437\u043c\u0435\u0440\u043e\u0432'),
        findsOneWidget);
    // Mahsulot nomi va barkodi tarjima qilinmaydi.
    expect(find.text('Koylak'), findsOneWidget);
    expect(find.text('Mahsulotlar'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Mahsulot dialogi ochiq turib til almashganda yangilanadi',
      (tester) async {
    _useFakeHttp();
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_ProductsHost(controller: controller));
    await _pumpAndSettle(tester);

    await tester.tap(find.text("Qo'shish"));
    await _pumpAndSettle(tester);

    expect(find.text('Yangi mahsulot'), findsOneWidget);
    expect(find.text('Shtrix kod *'), findsOneWidget);
    expect(find.text('Nomi *'), findsOneWidget);
    expect(find.text('Asosiy toifa'), findsOneWidget);
    expect(find.text('Seriya'), findsOneWidget);
    expect(find.text('TNVED kodi'), findsOneWidget);
    expect(find.text('Qutidagi dona'), findsOneWidget);
    expect(find.text('Narxi (USD)'), findsOneWidget);
    expect(find.text('Netto (1 dona, kg)'), findsOneWidget);
    expect(find.text("Karobka (quti) o'lchamlari \u2014 ixtiyoriy"),
        findsOneWidget);
    expect(find.text('Uzunligi (sm)'), findsOneWidget);
    expect(find.text('Hajm (m3)'), findsOneWidget);
    expect(find.text('Bekor'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.text("Qo'shish")),
        findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await _pumpAndSettle(tester);

    expect(
        find.text('\u041d\u043e\u0432\u044b\u0439 \u0442\u043e\u0432\u0430\u0440'),
        findsOneWidget);
    expect(
        find.text('\u0428\u0442\u0440\u0438\u0445\u043a\u043e\u0434 *'),
        findsOneWidget);
    expect(find.text('\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 *'),
        findsOneWidget);
    expect(
        find.text(
            '\u041e\u0441\u043d\u043e\u0432\u043d\u0430\u044f \u043a\u0430\u0442\u0435\u0433\u043e\u0440\u0438\u044f'),
        findsOneWidget);
    expect(find.text('\u0421\u0435\u0440\u0438\u044f'), findsOneWidget);
    expect(find.text('\u041a\u043e\u0434 \u0422\u041d \u0412\u042d\u0414'),
        findsOneWidget);
    expect(
        find.text(
            '\u0428\u0442\u0443\u043a \u0432 \u043a\u043e\u0440\u043e\u0431\u043a\u0435'),
        findsOneWidget);
    expect(find.text('\u0426\u0435\u043d\u0430 (USD)'), findsOneWidget);
    expect(
        find.text(
            '\u041d\u0435\u0442\u0442\u043e (1 \u0448\u0442, \u043a\u0433)'),
        findsOneWidget);
    expect(
        find.text(
            '\u0420\u0430\u0437\u043c\u0435\u0440\u044b \u043a\u043e\u0440\u043e\u0431\u043a\u0438 \u2014 \u043d\u0435\u043e\u0431\u044f\u0437\u0430\u0442\u0435\u043b\u044c\u043d\u043e'),
        findsOneWidget);
    expect(find.text('\u0414\u043b\u0438\u043d\u0430 (\u0441\u043c)'),
        findsOneWidget);
    expect(find.text('\u041e\u0431\u044a\u0451\u043c (\u043c3)'),
        findsOneWidget);
    expect(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('\u0414\u043e\u0431\u0430\u0432\u0438\u0442\u044c')),
        findsOneWidget);
    expect(find.text('Yangi mahsulot'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("O'chirish tasdig'i tanlangan tilda ko'rsatiladi",
      (tester) async {
    _useFakeHttp();
    await LangController.instance.saveLang(AppLang.ru);
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_ProductsHost(controller: controller));
    await _pumpAndSettle(tester);

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await _pumpAndSettle(tester);
    await tester.tap(find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c'));
    await _pumpAndSettle(tester);

    expect(find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c'), findsNWidgets(2));
    expect(
        find.text(
            '\u0423\u0434\u0430\u043b\u0438\u0442\u044c \u0442\u043e\u0432\u0430\u0440 \u00abKoylak\u00bb?'),
        findsOneWidget);
    expect(
        find.text(
            '\u042d\u0442\u043e \u0434\u0435\u0439\u0441\u0442\u0432\u0438\u0435 \u043d\u0435\u043b\u044c\u0437\u044f \u043e\u0442\u043c\u0435\u043d\u0438\u0442\u044c.'),
        findsOneWidget);
    expect(find.text('\u041d\u0435\u0442'), findsOneWidget);

    await tester.tap(find.text('\u041d\u0435\u0442'));
    await _pumpAndSettle(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}

void _useFakeHttp() {
  final previous = HttpOverrides.current;
  HttpOverrides.global = _ProductsHttpOverrides();
  addTearDown(() => HttpOverrides.global = previous);
}

void _setDesktopSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Mavjud ListTile debug ogohlantirishlarini olib tashlaydi.
void _takeListTileExceptions(WidgetTester tester) {
  for (var error = tester.takeException();
      error != null;
      error = tester.takeException()) {
    expect(error.toString(), contains('ListTile'));
  }
}

/// Pump qilib, ListTile debug ogohlantirishlarini darhol olib tashlaydi.
Future<void> _pumpAndSettle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  _takeListTileExceptions(tester);
}

class _ProductsHost extends StatelessWidget {
  final AppShellController controller;

  const _ProductsHost({required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppShell(
        navItems: [
          NavItem(
            id: 'products',
            label: 'nav.products',
            icon: Icons.inventory_2_outlined,
            builder: (_) => const ProductsScreen(),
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

// --- Soxta HTTP mijozi (jonli API'siz) ---------------------------------------

class _ProductsHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _FakeHttpClient();
}

class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpRequest(url);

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
  _FakeHttpRequest(this.uri);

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
    final path = uri.path;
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
        {
          'id': 11,
          'barcode': 'BC-1',
          'name': 'Koylak',
          'pcs_in_box': 10,
          'tnved': '6205200000',
          'price_usd': 12.5,
          'box_volume_m3': 0.05,
        },
        {
          'id': 12,
          'barcode': 'BC-2',
          'name': 'Shim',
          'box_length_cm': 10,
          'box_width_cm': 10,
          'box_height_cm': 10,
          'box_volume_m3': 0.001,
        },
      ]));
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
