// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/permit_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await LangController.instance.saveLang(AppLang.uzLatn);
  });

  testWidgets('Ruxsatnoma tafsiloti ochiq turib til almashganda yangilanadi',
      (tester) async {
    await _pumpDetail(tester);

    expect(find.text('Ruxsatnoma P-001'), findsNWidgets(2));
    expect(find.text('Ruxsatnoma qatorlari'), findsOneWidget);
    expect(find.text('Xom ashyo qatorlari'), findsOneWidget);
    expect(find.text('Mahsulotlar'), findsOneWidget);
    expect(find.text('Faol'), findsOneWidget);
    expect(find.text("Bog'lanmagan: 1 / 2"), findsOneWidget);
    expect(find.text('Amallar'), findsNWidgets(3));
    expect(find.text("Bog'langan"), findsOneWidget);
    expect(find.text("Bog'lanmagan"), findsOneWidget);
    expect(find.text('Sana'), findsOneWidget);
    expect(find.text('Shartnomalar'), findsOneWidget);
    expect(find.text('Izoh'), findsOneWidget);
    expect(find.byTooltip('Yangilash'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u0435 P-001'),
        findsNWidgets(2));
    expect(
        find.text(
            '\u0421\u0442\u0440\u043e\u043a\u0438 \u0440\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u044f'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u0442\u0440\u043e\u043a\u0438 \u0441\u044b\u0440\u044c\u044f'),
        findsOneWidget);
    expect(find.text('\u041f\u0440\u043e\u0434\u0443\u043a\u0446\u0438\u044f'),
        findsOneWidget);
    expect(find.text('\u0410\u043a\u0442\u0438\u0432\u043d\u043e'), findsOneWidget);
    expect(
        find.text(
            '\u041d\u0435 \u0441\u0432\u044f\u0437\u0430\u043d\u043e: 1 / 2'),
        findsOneWidget);
    expect(find.text('\u0414\u0435\u0439\u0441\u0442\u0432\u0438\u044f'),
        findsNWidgets(3));
    expect(find.text('\u0421\u0432\u044f\u0437\u0430\u043d\u043e'), findsOneWidget);
    expect(find.text('\u041d\u0435 \u0441\u0432\u044f\u0437\u0430\u043d\u043e'),
        findsOneWidget);
    expect(find.text('\u0414\u0430\u0442\u0430'), findsOneWidget);
    expect(find.text('\u0414\u043e\u0433\u043e\u0432\u043e\u0440\u044b'),
        findsOneWidget);
    expect(find.text('\u041f\u0440\u0438\u043c\u0435\u0447\u0430\u043d\u0438\u0435'),
        findsOneWidget);
    expect(find.byTooltip('\u041e\u0431\u043d\u043e\u0432\u0438\u0442\u044c'),
        findsOneWidget);
    expect(find.text('Ruxsatnoma qatorlari'), findsNothing);

    await LangController.instance.saveLang(AppLang.en);
    await tester.pumpAndSettle();

    expect(find.text('Permit P-001'), findsNWidgets(2));
    expect(find.text('Permit lines'), findsOneWidget);
    expect(find.text('Material lines'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Unlinked: 1 / 2'), findsOneWidget);
    expect(find.text('Actions'), findsNWidgets(3));
    expect(find.text('Linked'), findsOneWidget);
    expect(find.text('Unlinked'), findsOneWidget);
    expect(find.byTooltip('Refresh'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.uzCyrl);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0420\u0443\u0445\u0441\u0430\u0442\u043d\u043e\u043c\u0430 P-001'),
        findsNWidgets(2));
  });

  testWidgets('Sarlavha dialogi ochiq turib til almashganda yangilanadi',
      (tester) async {
    await _pumpDetail(tester);

    await tester.tap(find.text('Tahrirlash'));
    await tester.pumpAndSettle();

    expect(_inDialog('Sarlavhani tahrirlash'), findsOneWidget);
    expect(_inDialog('Ruxsatnoma raqami *'), findsOneWidget);
    expect(_inDialog('Sana (YYYY-MM-DD) *'), findsOneWidget);
    expect(_inDialog('Amal qilish muddati (YYYY-MM-DD)'), findsOneWidget);
    expect(_inDialog("Vergul bilan ajratilgan ro'yxat"), findsOneWidget);
    expect(_inDialog('Bekor'), findsOneWidget);
    expect(_inDialog('Saqlash'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        _inDialog(
            '\u0420\u0435\u0434\u0430\u043a\u0442\u0438\u0440\u043e\u0432\u0430\u043d\u0438\u0435 \u0437\u0430\u0433\u043e\u043b\u043e\u0432\u043a\u0430'),
        findsOneWidget);
    expect(
        _inDialog(
            '\u041d\u043e\u043c\u0435\u0440 \u0440\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u044f *'),
        findsOneWidget);
    expect(
        _inDialog(
            '\u0414\u0430\u0442\u0430 (YYYY-MM-DD) *'),
        findsOneWidget);
    expect(
        _inDialog(
            '\u0421\u0440\u043e\u043a \u0434\u0435\u0439\u0441\u0442\u0432\u0438\u044f (YYYY-MM-DD)'),
        findsOneWidget);
    expect(
        _inDialog(
            '\u0421\u043f\u0438\u0441\u043e\u043a \u0447\u0435\u0440\u0435\u0437 \u0437\u0430\u043f\u044f\u0442\u0443\u044e'),
        findsOneWidget);
    expect(_inDialog('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);
    expect(_inDialog('\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'),
        findsOneWidget);
    expect(find.text('Sarlavhani tahrirlash'), findsNothing);

    await tester.tap(_inDialog('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();
  });

  testWidgets('Xom ashyo dialogi va tanlash oynasi tarjima qilinadi',
      (tester) async {
    await _pumpDetail(tester);

    await tester.tap(find.byTooltip('Tahrirlash').at(2));
    await tester.pumpAndSettle();

    expect(_inDialog('Xom ashyo qatorini tahrirlash'), findsOneWidget);
    expect(_inDialog('Qator raqami'), findsOneWidget);
    expect(_inDialog('Nomi *'), findsOneWidget);
    expect(_inDialog("Bog'lanmagan"), findsOneWidget);
    expect(_inDialog('Tanlash'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        _inDialog(
            '\u0420\u0435\u0434\u0430\u043a\u0442\u0438\u0440\u043e\u0432\u0430\u043d\u0438\u0435 \u0441\u0442\u0440\u043e\u043a\u0438 \u0441\u044b\u0440\u044c\u044f'),
        findsOneWidget);
    expect(
        _inDialog('\u041d\u043e\u043c\u0435\u0440 \u0441\u0442\u0440\u043e\u043a\u0438'),
        findsOneWidget);
    expect(
        _inDialog('\u041d\u0430\u0438\u043c\u0435\u043d\u043e\u0432\u0430\u043d\u0438\u0435 *'),
        findsOneWidget);
    expect(_inDialog('\u0421\u044b\u0440\u044c\u0451'), findsWidgets);
    expect(_inDialog('\u041d\u0435 \u0441\u0432\u044f\u0437\u0430\u043d\u043e'),
        findsOneWidget);
    expect(_inDialog('\u0412\u044b\u0431\u0440\u0430\u0442\u044c'), findsOneWidget);

    await tester.tap(_inDialog('\u0412\u044b\u0431\u0440\u0430\u0442\u044c'));
    await tester.pumpAndSettle();

    expect(
        _inTopDialog('\u0412\u044b\u0431\u043e\u0440 \u0441\u044b\u0440\u044c\u044f'),
        findsOneWidget);
    expect(
        _inTopDialog(
            '\u041f\u043e\u0438\u0441\u043a \u043f\u043e \u043d\u0430\u0437\u0432\u0430\u043d\u0438\u044e \u0438\u043b\u0438 \u043a\u043e\u0434\u0443'),
        findsOneWidget);
    expect(_inTopDialog('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);
    expect(_inTopDialog('\u0412\u044b\u0431\u0440\u0430\u0442\u044c'), findsOneWidget);

    await tester.tap(_inTopDialog('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();
    await tester.tap(_inDialog('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();
  });

  testWidgets("O'chirish tasdig'i tanlangan tilda", (tester) async {
    await _pumpDetail(tester);

    await tester.tap(find.byTooltip("O'chirish").first);
    await tester.pumpAndSettle();

    expect(_inDialog("Qatorni o'chirish"), findsOneWidget);
    expect(
        _inDialog(
            '"Kurtka" qatori o\'chiriladi va unga bog\'langan 1 ta mahsulot ham o\'chiriladi.'),
        findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        _inDialog('\u0423\u0434\u0430\u043b\u0435\u043d\u0438\u0435 \u0441\u0442\u0440\u043e\u043a\u0438'),
        findsOneWidget);
    expect(
        _inDialog(
            '\u0421\u0442\u0440\u043e\u043a\u0430 "Kurtka" \u0431\u0443\u0434\u0435\u0442 \u0443\u0434\u0430\u043b\u0435\u043d\u0430 \u0432\u043c\u0435\u0441\u0442\u0435 \u0441\u043e \u0441\u0432\u044f\u0437\u0430\u043d\u043d\u043e\u0439 \u043f\u0440\u043e\u0434\u0443\u043a\u0446\u0438\u0435\u0439: 1.'),
        findsOneWidget);
    expect(_inDialog('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);
    expect(_inDialog('\u0423\u0434\u0430\u043b\u0438\u0442\u044c'), findsOneWidget);

    await tester.tap(_inDialog('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();
  });

  testWidgets("Mahsulot tanlash va qo'shish natijasi tarjima qilinadi",
      (tester) async {
    await _pumpDetail(tester);
    await LangController.instance.saveLang(AppLang.en);
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Product'));
    await tester.pumpAndSettle();

    expect(_inDialog('Add product'), findsOneWidget);
    expect(_inDialog('Search by name or barcode'), findsOneWidget);
    expect(_inDialog('Line'), findsOneWidget);
    expect(
        _inDialog(
            'If no line is selected, the product is added without a line'),
        findsOneWidget);

    await tester.tap(find.text('Shim'));
    await tester.pumpAndSettle();

    await tester.tap(_inDialog('Add (1)'));
    await tester.pumpAndSettle();

    expect(_inDialog('Add result'), findsOneWidget);
    expect(_inDialog('1 added, 0 failed'), findsOneWidget);
    expect(_inDialog('Close'), findsOneWidget);

    await tester.tap(_inDialog('Close'));
    await tester.pumpAndSettle();
  });
}

Finder _inDialog(String text) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(text),
    );

Finder _inTopDialog(String text) => find.descendant(
      of: find.byType(AlertDialog).last,
      matching: find.text(text),
    );

Future<void> _pumpDetail(WidgetTester tester) async {
  _installBackend();
  _setDesktopSize(tester);
  await tester.pumpWidget(
    const MaterialApp(home: PermitDetailScreen(permitId: 1)),
  );
  await tester.pumpAndSettle();
}

void _setDesktopSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void _installBackend() {
  final previous = HttpOverrides.current;
  HttpOverrides.global = _DetailHttpOverrides();
  addTearDown(() => HttpOverrides.global = previous);
}

Map<String, dynamic> _permitJson() => {
      'id': 1,
      'permit_number': 'P-001',
      'permit_date': '2026-01-01',
      'valid_until': '2099-01-01',
      'contract_ids': ['C-1'],
      'notes': 'Eslatma',
      'product_lines': [
        {'id': 10, 'line_name': 'Kurtka'},
      ],
      'materials': [
        {
          'id': 1,
          'line_no': 1,
          'name': 'Paxta',
          'tnved': '1234567890',
          'net_kg': 2.5,
          'value_usd': 10,
          'section': 'import',
          'raw_material_id': 5,
        },
        {
          'id': 2,
          'line_no': 2,
          'name': 'Ip',
          'tnved': '',
          'net_kg': 1,
          'value_usd': 5,
          'section': 'import',
          'raw_material_id': null,
        },
      ],
      'products': [
        {'id': 3, 'product_barcode': '111', 'line_id': 10},
      ],
    };

const List<Map<String, dynamic>> _products = [
  {'id': 7, 'barcode': '111', 'name': 'Koylak', 'tnved': '1234567890'},
  {'id': 8, 'barcode': '222', 'name': 'Shim', 'tnved': '1234567890'},
];

const List<Map<String, dynamic>> _catalog = [
  {'id': 5, 'name': 'Paxta', 'code': 'C-005'},
];

// --- Soxta HTTP mijozi (jonli API'siz) --------------------------------------

class _DetailHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpRequest(method, url);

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
  _FakeHttpRequest(this.methodName, this.uri);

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
    if (path == '/api/permits/1' && methodName == 'GET') {
      return _FakeHttpResponse(jsonEncode(_permitJson()));
    }
    if (path == '/api/products' && methodName == 'GET') {
      return _FakeHttpResponse(jsonEncode(_products));
    }
    if (path == '/api/raw-materials-catalog' && methodName == 'GET') {
      return _FakeHttpResponse(jsonEncode(_catalog));
    }
    if (path == '/api/permits/1/products' && methodName == 'POST') {
      return _FakeHttpResponse('{"id": 2}');
    }
    return _FakeHttpResponse('{}');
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
