// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/customs_permits_screen.dart';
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

  testWidgets("Ruxsatnomalar ro'yxati til almashganda yangilanadi",
      (tester) async {
    _installBackend(_FakeBackend(permits: [
      _permitJson(
        id: 1,
        number: 'P-001',
        date: '2026-01-01',
        validUntil: '2099-01-01',
        lines: 2,
        materials: 3,
        products: 4,
      ),
      _permitJson(
        id: 2,
        number: 'P-002',
        date: '2025-05-05',
        validUntil: '2000-01-01',
      ),
      _permitJson(id: 3, number: 'P-003'),
    ]));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PermitsHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Ruxsatnomalar'), findsNWidgets(2));
    expect(find.text('Ruxsatnoma'), findsOneWidget);
    expect(find.text("Raqam bo'yicha qidirish"), findsOneWidget);
    expect(find.text('Ruxsatnoma P-001'), findsOneWidget);
    expect(find.text('Sana: 01.01.2026'), findsOneWidget);
    expect(find.text('Amal qiladi: 01.01.2099'), findsOneWidget);
    expect(find.text('Qatorlar: 2 / Xom ashyo: 3 / Mahsulot: 4'), findsOneWidget);
    expect(find.text('Faol'), findsOneWidget);
    expect(find.text('Muddati tugagan'), findsOneWidget);
    expect(find.text("Sana yo'q"), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    // Baza ma'lumotlari o'zgarmaydi, faqat yorliqlar tarjima qilinadi.
    expect(
        find.text(
            '\u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u044f'),
        findsNWidgets(2));
    expect(
        find.text(
            '\u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u0435 P-001'),
        findsOneWidget);
    expect(find.text('\u0414\u0430\u0442\u0430: 01.01.2026'),
        findsOneWidget);
    expect(
        find.text(
            '\u0414\u0435\u0439\u0441\u0442\u0432\u0443\u0435\u0442 \u0434\u043e: 01.01.2099'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u0442\u0440\u043e\u043a\u0438: 2 / \u0421\u044b\u0440\u044c\u0451: 3 / \u041f\u0440\u043e\u0434\u0443\u043a\u0446\u0438\u044f: 4'),
        findsOneWidget);
    expect(find.text('\u0410\u043a\u0442\u0438\u0432\u043d\u043e'),
        findsOneWidget);
    expect(find.text('\u0421\u0440\u043e\u043a \u0438\u0441\u0442\u0451\u043a'),
        findsOneWidget);
    expect(find.text('\u041d\u0435\u0442 \u0434\u0430\u0442\u044b'),
        findsOneWidget);
    expect(
        find.text(
            '\u041f\u043e\u0438\u0441\u043a \u043f\u043e \u043d\u043e\u043c\u0435\u0440\u0443'),
        findsOneWidget);
    expect(find.text('Faol'), findsNothing);

    await LangController.instance.saveLang(AppLang.en);
    await tester.pumpAndSettle();

    expect(find.text('Permits'), findsNWidgets(2));
    expect(find.text('Permit P-001'), findsOneWidget);
    expect(find.text('Date: 01.01.2026'), findsOneWidget);
    expect(find.text('Valid until: 01.01.2099'), findsOneWidget);
    expect(find.text('Lines: 2 / Materials: 3 / Products: 4'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Expired'), findsOneWidget);
    expect(find.text('No date'), findsOneWidget);
    expect(find.text('Search by number'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.uzCyrl);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0420\u0443\u0445\u0441\u0430\u0442\u043d\u043e\u043c\u0430\u043b\u0430\u0440'),
        findsNWidgets(2));
    expect(
        find.text(
            '\u0420\u0443\u0445\u0441\u0430\u0442\u043d\u043e\u043c\u0430 P-001'),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Qidiruv va bo'sh holat tarjima qilinadi", (tester) async {
    _installBackend(_FakeBackend(permits: [
      _permitJson(id: 1, number: 'P-001'),
    ]));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PermitsHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('Ruxsatnomalar topilmadi'), findsOneWidget);
    expect(find.byTooltip('Tozalash'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u044f \u043d\u0435 \u043d\u0430\u0439\u0434\u0435\u043d\u044b'),
        findsOneWidget);
    expect(
        find.byTooltip('\u041e\u0447\u0438\u0441\u0442\u0438\u0442\u044c'),
        findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u0435 P-001'),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Bo'sh ro'yxat holati tarjima qilinadi", (tester) async {
    _installBackend(_FakeBackend());
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PermitsHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text("Ruxsatnomalar yo'q"), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u0439 \u043d\u0435\u0442'),
        findsOneWidget);
    expect(find.text("Ruxsatnomalar yo'q"), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("O'chirish tasdig'i va SnackBar tanlangan tilda", (tester) async {
    _installBackend(_FakeBackend(permits: [
      _permitJson(id: 1, number: 'P-001'),
    ]));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PermitsHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text("Ruxsatnomani o'chirish"), findsOneWidget);
    expect(
        find.text(
            "Ruxsatnoma P-001 va uning barcha qatorlari, xom ashyolari, mahsulotlari o'chiriladi. Bu amalni qaytarib bo'lmaydi."),
        findsOneWidget);
    expect(find.text('Bekor qilish'), findsOneWidget);
    expect(find.text("O'chirish"), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0423\u0434\u0430\u043b\u0435\u043d\u0438\u0435 \u0440\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u044f'),
        findsOneWidget);
    expect(
        find.text(
            '\u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u0435 P-001 \u0438 \u0432\u0441\u0435 \u0435\u0433\u043e \u0441\u0442\u0440\u043e\u043a\u0438, \u0441\u044b\u0440\u044c\u0451 \u0438 \u043f\u0440\u043e\u0434\u0443\u043a\u0446\u0438\u044f \u0431\u0443\u0434\u0443\u0442 \u0443\u0434\u0430\u043b\u0435\u043d\u044b. \u042d\u0442\u043e \u0434\u0435\u0439\u0441\u0442\u0432\u0438\u0435 \u043d\u0435\u043b\u044c\u0437\u044f \u043e\u0442\u043c\u0435\u043d\u0438\u0442\u044c.'),
        findsOneWidget);
    expect(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);
    expect(find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c'),
        findsOneWidget);

    await tester.tap(find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c'));
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0420\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u0435 \u0443\u0434\u0430\u043b\u0435\u043d\u043e'),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Yangi ruxsatnoma dialogi va validatsiyasi tarjima qilinadi',
      (tester) async {
    _installBackend(_FakeBackend());
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PermitsHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ruxsatnoma'));
    await tester.pumpAndSettle();

    expect(find.text('Yangi ruxsatnoma'), findsOneWidget);
    expect(find.text('Ruxsatnoma raqami *'), findsOneWidget);
    expect(find.text('Sana'), findsOneWidget);
    expect(find.text('Amal qilish muddati'), findsOneWidget);
    expect(find.text('Tanlanmagan'), findsNWidgets(2));
    expect(find.text('Shartnoma raqamlari'), findsOneWidget);
    expect(find.text('Har qatorda bitta raqam'), findsOneWidget);
    expect(find.text('Izoh'), findsOneWidget);
    expect(find.text('Bekor qilish'), findsOneWidget);
    expect(find.text('Yaratish'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u041d\u043e\u0432\u043e\u0435 \u0440\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u0435'),
        findsOneWidget);
    expect(
        find.text(
            '\u041d\u043e\u043c\u0435\u0440 \u0440\u0430\u0437\u0440\u0435\u0448\u0435\u043d\u0438\u044f *'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u0440\u043e\u043a \u0434\u0435\u0439\u0441\u0442\u0432\u0438\u044f'),
        findsOneWidget);
    expect(
        find.text('\u041d\u0435 \u0432\u044b\u0431\u0440\u0430\u043d\u043e'),
        findsNWidgets(2));
    expect(
        find.text(
            '\u041d\u043e\u043c\u0435\u0440\u0430 \u0434\u043e\u0433\u043e\u0432\u043e\u0440\u043e\u0432'),
        findsOneWidget);
    expect(
        find.text(
            '\u041f\u043e \u043e\u0434\u043d\u043e\u043c\u0443 \u043d\u043e\u043c\u0435\u0440\u0443 \u0432 \u0441\u0442\u0440\u043e\u043a\u0435'),
        findsOneWidget);
    expect(find.text('\u041f\u0440\u0438\u043c\u0435\u0447\u0430\u043d\u0438\u0435'),
        findsOneWidget);
    expect(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'), findsOneWidget);
    expect(find.text('\u0421\u043e\u0437\u0434\u0430\u0442\u044c'),
        findsOneWidget);

    await tester.tap(find.text('\u0421\u043e\u0437\u0434\u0430\u0442\u044c'));
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u041e\u0431\u044f\u0437\u0430\u0442\u0435\u043b\u044c\u043d\u043e'),
        findsOneWidget);

    await tester.tap(find.text('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Xato xabari tanlangan tilda chiqadi', (tester) async {
    _installBackend(_FakeBackend(permitsStatus: 500));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_PermitsHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Xatolik: boom'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    await tester.tap(
        find.byTooltip('\u041e\u0431\u043d\u043e\u0432\u0438\u0442\u044c'));
    await tester.pumpAndSettle();

    expect(find.text('\u041e\u0448\u0438\u0431\u043a\u0430: boom'),
        findsOneWidget);
    expect(find.text('Xatolik: boom'), findsNothing);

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
  HttpOverrides.global = _PermitsHttpOverrides(backend);
  addTearDown(() => HttpOverrides.global = previous);
}

Map<String, dynamic> _permitJson({
  required int id,
  required String number,
  String? date,
  String? validUntil,
  int? lines,
  int? materials,
  int? products,
}) {
  final json = <String, dynamic>{
    'id': id,
    'permit_number': number,
  };
  if (date != null) json['permit_date'] = date;
  if (validUntil != null) json['valid_until'] = validUntil;
  if (lines != null) json['lines_count'] = lines;
  if (materials != null) json['materials_count'] = materials;
  if (products != null) json['products_count'] = products;
  return json;
}

class _PermitsHost extends StatelessWidget {
  final AppShellController controller;

  const _PermitsHost({required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppShell(
        navItems: [
          NavItem(
            id: 'permits',
            label: 'nav.permits',
            icon: Icons.description_outlined,
            builder: (_) => const CustomsPermitsScreen(),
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
  final List<Map<String, dynamic>> permits;
  final int permitsStatus;

  _FakeBackend({
    this.permits = const [],
    this.permitsStatus = 200,
  });
}

class _PermitsHttpOverrides extends HttpOverrides {
  final _FakeBackend backend;

  _PermitsHttpOverrides(this.backend);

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
    if (path == '/api/permits') {
      if (methodName == 'GET') {
        if (backend.permitsStatus != 200) {
          return _FakeHttpResponse('{"error":"boom"}',
              statusCode: backend.permitsStatus);
        }
        return _FakeHttpResponse(
            jsonEncode({'permits': backend.permits}));
      }
      if (methodName == 'POST') {
        return _FakeHttpResponse('{"id": 99}');
      }
      return _FakeHttpResponse('{}');
    }
    if (path.startsWith('/api/permits/')) {
      return _FakeHttpResponse('{}');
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
