import 'package:exim_raw/screens/order_screen.dart';
import 'package:exim_raw/screens/products_screen.dart';
import 'package:exim_raw/screens/orders_history_screen.dart';
import 'package:exim_raw/screens/materials_screen.dart';
import 'package:exim_raw/screens/partners_screen.dart';
import 'package:exim_raw/screens/customs_permits_screen.dart';
import 'package:exim_raw/screens/own_company_screen.dart';
import 'package:exim_raw/screens/customs_posts_screen.dart';
import 'package:exim_raw/screens/login_screen.dart';
import 'package:exim_raw/core/app_shell_controller.dart';
import 'package:exim_raw/core/theme_controller.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/theme/app_theme.dart';
import 'package:exim_raw/widgets/app_shell.dart';
import 'package:exim_raw/services/api_service.dart';
import 'package:exim_raw/services/auth_storage.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FilePicker.skipEntitlementsChecks();
  ApiService.onUnauthorized = () {
    navigatorKey.currentState?.pushNamedAndRemoveUntil(
      '/login',
      (route) => false,
    );
  };
  await ThemeController.instance.loadThemeMode();
  await LangController.instance.loadLang();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => ListenableBuilder(
        listenable: ThemeController.instance,
        builder: (context, child) => MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Exim Raw Control',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeController.instance.themeMode,
      home: const AuthGate(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const HomeScreen(),
      },
    ),
    ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: AuthStorage.getToken(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final token = snapshot.data;
        if (token != null && token.isNotEmpty) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _email = '';
  final AppShellController _shellController = AppShellController();

  final List<Widget> _screens = const [
    OrderScreen(),
    OrdersHistoryScreen(),
    MaterialsScreen(),
    ProductsScreen(),
    PartnersScreen(),
    CustomsPermitsScreen(),
    OwnCompanyScreen(),
    CustomsPostsScreen(),
  ];

  late final List<NavItem> _navItems = [
    NavItem(id: 'order', label: 'Buyurtma', icon: Icons.upload_file_outlined,
        builder: (_) => _screens[0]),
    NavItem(id: 'history', label: 'Tarix', icon: Icons.receipt_long_outlined,
        builder: (_) => _screens[1]),
    NavItem(id: 'materials', label: 'Siryolar', icon: Icons.science_outlined,
        builder: (_) => _screens[2]),
    NavItem(id: 'products', label: 'Mahsulotlar', icon: Icons.inventory_2_outlined,
        builder: (_) => _screens[3]),
    NavItem(id: 'partners', label: 'Hamkorlar', icon: Icons.handshake_outlined,
        builder: (_) => _screens[4]),
    NavItem(id: 'permits', label: 'Ruxsatnomalar', icon: Icons.description_outlined,
        builder: (_) => _screens[5], group: "Ma'lumotnomalar"),
    NavItem(id: 'company', label: 'Kompaniya', icon: Icons.business_outlined,
        builder: (_) => _screens[6], group: "Ma'lumotnomalar"),
    NavItem(id: 'customs_posts', label: 'Bojxona', icon: Icons.warehouse_outlined,
        builder: (_) => _screens[7], group: "Ma'lumotnomalar"),
  ];

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await AuthStorage.getUser();
    if (!mounted) return;
    setState(() => _email = (user?['email'] ?? '').toString());
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chiqish'),
        content: const Text('Hisobdan chiqmoqchimisiz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Bekor qilish'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Chiqish'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await AuthStorage.clear();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  @override
  void dispose() {
    _shellController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      navItems: _navItems,
      selectedIndex: _tab,
      onSelected: (i) => setState(() => _tab = i),
      controller: _shellController,
      profileTooltip: _email.isEmpty ? 'Foydalanuvchi' : _email,
      onLogout: _confirmLogout,
      legacyTitle: 'Exim Raw Control',
    );
  }
}
