// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/screens/customs_posts_screen.dart';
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

  testWidgets('Bojxona ekrani til almashganda darhol yangilanadi',
      (tester) async {
    _installBackend(_FakeBackend(posts: [_postJson()]));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CustomsHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Bojxona'), findsNWidgets(2));
    expect(find.text('Toshkent bojxona posti'), findsOneWidget);
    expect(find.text('Bosh boshqarma'), findsOneWidget);
    expect(find.text('Batafsil'), findsOneWidget);

    await tester.tap(find.text('Batafsil'));
    await tester.pumpAndSettle();

    // Baza ma'lumotlari o'zgarmaydi, faqat yorliqlar tarjima qilinadi.
    expect(find.text('Transport: Avto'), findsOneWidget);
    expect(find.text("Ixtisoslik: Temir yo'l"), findsOneWidget);
    expect(find.text('Manzil: Toshkent sh., Chilonzor'), findsOneWidget);
    expect(find.text('Izoh: Eslatma'), findsOneWidget);
    expect(find.text("Qo'shilgan: 2026-01-02"), findsOneWidget);
    expect(find.text("Yig'ish"), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0422\u0430\u043c\u043e\u0436\u043d\u044f'),
        findsNWidgets(2));
    expect(find.text('Toshkent bojxona posti'), findsOneWidget);
    expect(find.text('Bosh boshqarma'), findsOneWidget);
    expect(
        find.text(
            '\u0422\u0440\u0430\u043d\u0441\u043f\u043e\u0440\u0442: Avto'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u043f\u0435\u0446\u0438\u0430\u043b\u0438\u0437\u0430\u0446\u0438\u044f: Temir yo\'l'),
        findsOneWidget);
    expect(
        find.text(
            '\u0410\u0434\u0440\u0435\u0441: Toshkent sh., Chilonzor'),
        findsOneWidget);
    expect(
        find.text(
            '\u041f\u0440\u0438\u043c\u0435\u0447\u0430\u043d\u0438\u0435: Eslatma'),
        findsOneWidget);
    expect(
        find.text(
            '\u0414\u043e\u0431\u0430\u0432\u043b\u0435\u043d: 2026-01-02'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u0432\u0435\u0440\u043d\u0443\u0442\u044c'),
        findsOneWidget);
    expect(find.text('Batafsil'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Bo'sh holat til almashganda yangilanadi", (tester) async {
    _installBackend(_FakeBackend());
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CustomsHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text("Bojxona postlari yo'q"), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0422\u0430\u043c\u043e\u0436\u0435\u043d\u043d\u044b\u0445 \u043f\u043e\u0441\u0442\u043e\u0432 \u043d\u0435\u0442'),
        findsOneWidget);
    expect(find.text("Bojxona postlari yo'q"), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Xato holati tanlangan tilda chiqadi', (tester) async {
    _installBackend(_FakeBackend(postsStatus: 500));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CustomsHost(controller: controller));
    await tester.pumpAndSettle();

    expect(find.textContaining('Xatolik:'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.textContaining(
            '\u041e\u0448\u0438\u0431\u043a\u0430:'),
        findsOneWidget);
    expect(find.textContaining('Xatolik:'), findsNothing);
    expect(
        find.text(
            '\u041f\u043e\u0432\u0442\u043e\u0440\u0438\u0442\u044c'),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("Qo'shish dialogi ochiq turib til almashganda yangilanadi",
      (tester) async {
    _installBackend(_FakeBackend(posts: [_postJson()]));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CustomsHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Qo'shish"));
    await tester.pumpAndSettle();

    expect(find.text('Yangi bojxona posti'), findsOneWidget);
    expect(find.text('Kod *'), findsOneWidget);
    expect(find.text('5 xonali raqam'), findsOneWidget);
    expect(find.text('Nomi *'), findsOneWidget);
    expect(find.text('Boshqarma'), findsOneWidget);
    expect(find.text('Transport'), findsOneWidget);
    expect(find.text('Ixtisoslik'), findsOneWidget);
    expect(find.text('Manzil'), findsOneWidget);
    expect(find.text('Izoh'), findsOneWidget);
    expect(find.text('Bekor'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u041d\u043e\u0432\u044b\u0439 \u0442\u0430\u043c\u043e\u0436\u0435\u043d\u043d\u044b\u0439 \u043f\u043e\u0441\u0442'),
        findsOneWidget);
    expect(
        find.text(
            '\u041a\u043e\u0434 *'),
        findsOneWidget);
    expect(
        find.text(
            '5-\u0437\u043d\u0430\u0447\u043d\u043e\u0435 \u0447\u0438\u0441\u043b\u043e'),
        findsOneWidget);
    expect(
        find.text(
            '\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 *'),
        findsOneWidget);
    expect(
        find.text(
            '\u0423\u043f\u0440\u0430\u0432\u043b\u0435\u043d\u0438\u0435'),
        findsOneWidget);
    expect(
        find.text(
            '\u0422\u0440\u0430\u043d\u0441\u043f\u043e\u0440\u0442'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u043f\u0435\u0446\u0438\u0430\u043b\u0438\u0437\u0430\u0446\u0438\u044f'),
        findsOneWidget);
    expect(
        find.text(
            '\u0410\u0434\u0440\u0435\u0441'),
        findsOneWidget);
    expect(
        find.text(
            '\u041f\u0440\u0438\u043c\u0435\u0447\u0430\u043d\u0438\u0435'),
        findsOneWidget);
    expect(
        find.text(
            '\u041e\u0442\u043c\u0435\u043d\u0430'),
        findsOneWidget);
    expect(find.text('Yangi bojxona posti'), findsNothing);

    // Validatsiya xabarlari ham tanlangan tilda.
    await tester.tap(
        find.text('\u0414\u043e\u0431\u0430\u0432\u0438\u0442\u044c').last);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u041a\u043e\u0434 \u0442\u0430\u043c\u043e\u0436\u0435\u043d\u043d\u043e\u0433\u043e \u043f\u043e\u0441\u0442\u0430 \u043d\u0435 \u0432\u0432\u0435\u0434\u0435\u043d'),
        findsOneWidget);
    expect(
        find.text(
            '\u041d\u0430\u0437\u0432\u0430\u043d\u0438\u0435 \u043f\u043e\u0441\u0442\u0430 \u043e\u0431\u044f\u0437\u0430\u0442\u0435\u043b\u044c\u043d\u043e'),
        findsOneWidget);

    await tester.tap(
        find.text('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('Tahrirlash dialogi tarjima qilinadi', (tester) async {
    _installBackend(_FakeBackend(posts: [_postJson()]));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CustomsHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Bojxona postini tahrirlash'), findsOneWidget);
    expect(find.text("Kod o'zgartirilmaydi"), findsOneWidget);
    expect(find.text('Saqlash'), findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0420\u0435\u0434\u0430\u043a\u0442\u0438\u0440\u043e\u0432\u0430\u0442\u044c \u0442\u0430\u043c\u043e\u0436\u0435\u043d\u043d\u044b\u0439 \u043f\u043e\u0441\u0442'),
        findsOneWidget);
    expect(
        find.text(
            '\u041a\u043e\u0434 \u043d\u0435\u043b\u044c\u0437\u044f \u0438\u0437\u043c\u0435\u043d\u0438\u0442\u044c'),
        findsOneWidget);
    expect(
        find.text(
            '\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c'),
        findsOneWidget);

    await tester.tap(
        find.text('\u041e\u0442\u043c\u0435\u043d\u0430'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets("O'chirish tasdig'i va SnackBar tanlangan tilda", (tester) async {
    _installBackend(_FakeBackend(posts: [_postJson()]));
    _setDesktopSize(tester);
    final controller = AppShellController();
    await tester.pumpWidget(_CustomsHost(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text("Bojxona postini o'chirish"), findsOneWidget);
    expect(
        find.text(
            "26003 - Toshkent bojxona posti o'chiriladi. Bu amalni qaytarib bo'lmaydi."),
        findsOneWidget);

    await LangController.instance.saveLang(AppLang.ru);
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0423\u0434\u0430\u043b\u0435\u043d\u0438\u0435 \u0442\u0430\u043c\u043e\u0436\u0435\u043d\u043d\u043e\u0433\u043e \u043f\u043e\u0441\u0442\u0430'),
        findsOneWidget);
    expect(
        find.text(
            '26003 - Toshkent bojxona posti \u0431\u0443\u0434\u0435\u0442 \u0443\u0434\u0430\u043b\u0435\u043d. \u042d\u0442\u043e \u0434\u0435\u0439\u0441\u0442\u0432\u0438\u0435 \u043d\u0435\u043b\u044c\u0437\u044f \u043e\u0442\u043c\u0435\u043d\u0438\u0442\u044c.'),
        findsOneWidget);

    await tester.tap(
        find.text('\u0423\u0434\u0430\u043b\u0438\u0442\u044c'));
    await tester.pumpAndSettle();

    expect(
        find.text(
            '\u0422\u0430\u043c\u043e\u0436\u0435\u043d\u043d\u044b\u0439 \u043f\u043e\u0441\u0442 \u0443\u0434\u0430\u043b\u0435\u043d'),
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
  HttpOverrides.global = _CustomsHttpOverrides(backend);
  addTearDown(() => HttpOverrides.global = previous);
}

Map<String, dynamic> _postJson() => {
      'code': '26003',
      'name': 'Toshkent bojxona posti',
      'department': 'Bosh boshqarma',
      'transport': 'Avto',
      'specialization': "Temir yo'l",
      'address': 'Toshkent sh., Chilonzor',
      'note': 'Eslatma',
      'created_at': '2026-01-02T10:00:00',
    };

class _CustomsHost extends StatelessWidget {
  final AppShellController controller;

  const _CustomsHost({required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppShell(
        navItems: [
          NavItem(
            id: 'customs_posts',
            label: 'nav.customs_posts',
            icon: Icons.warehouse_outlined,
            builder: (_) => const CustomsPostsScreen(),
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
  final List<Map<String, dynamic>> posts;
  final int postsStatus;

  _FakeBackend({this.posts = const [], this.postsStatus = 200});
}

class _CustomsHttpOverrides extends HttpOverrides {
  final _FakeBackend backend;

  _CustomsHttpOverrides(this.backend);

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
    if (path == '/api/customs-posts') {
      if (methodName != 'GET') {
        return _FakeHttpResponse('{}');
      }
      if (backend.postsStatus != 200) {
        return _FakeHttpResponse('{"detail":"boom"}',
            statusCode: backend.postsStatus);
      }
      return _FakeHttpResponse(jsonEncode(backend.posts));
    }
    if (path.startsWith('/api/customs-posts/')) {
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
