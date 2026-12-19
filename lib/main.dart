import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/constants/app_colors.dart';
import 'core/storage/hive_boxes.dart';
import 'core/widgets/custom_status_banner.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'features/brew_guide/presentation/screens/brew_guide_screen.dart';
import 'features/food_directory/presentation/screens/cafe_directory_screen.dart';
import 'features/loyalty/presentation/screens/loyalty_passport_screen.dart';
import 'features/orders/prese ntation/screens/order_history_screen.dart';
import 'features/orders/presentation/screens/order_history_screen.dart';
import 'features/vendor_admin/presentation/screens/vendor_dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await HiveBoxes.initBoxes();

  runApp(const ProviderScope(child: FortBiteApp()));
}

class FortBiteApp extends StatelessWidget {
  const FortBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseColorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primaryEspresso,
          brightness: Brightness.light,
          surface: AppColors.parchmentBackground,
        ).copyWith(
          primary: AppColors.primaryEspresso,
          onPrimary: Colors.white,
          secondary: AppColors.accentGold,
          onSecondary: AppColors.charcoalInk,
          tertiary: AppColors.terracotta,
          onTertiary: Colors.white,
          surface: AppColors.parchmentBackground,
          onSurface: AppColors.charcoalInk,
          surfaceContainerHighest: AppColors.creamSurface,
          outline: AppColors.warmSandBorder,
        );

    final loraFontFamily = GoogleFonts.lora().fontFamily;

    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: baseColorScheme,
      fontFamily: loraFontFamily,
      scaffoldBackgroundColor: AppColors.parchmentBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primaryEspresso,
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.creamSurface,
        indicatorColor: AppColors.primaryEspresso.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: loraFontFamily,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected
                ? AppColors.primaryEspresso
                : AppColors.mutedUmber,
          );
        }),
      ),
    );

    return MaterialApp(
      title: 'FortBite',
      debugShowCheckedModeBanner: false,
      theme: baseTheme.copyWith(
        textTheme: baseTheme.textTheme.apply(
          fontFamily: loraFontFamily,
          bodyColor: AppColors.charcoalInk,
          displayColor: AppColors.espressoDark,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class MainLayoutScreen extends ConsumerStatefulWidget {
  const MainLayoutScreen({super.key});

  @override
  ConsumerState<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends ConsumerState<MainLayoutScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = <Widget>[
    CafeDirectoryScreen(),
    Column(
      children: [
        CustomStatusBanner(),
        Expanded(child: OrderHistoryScreen()),
      ],
    ),
    Column(
      children: [
        CustomStatusBanner(),
        Expanded(child: BrewGuideScreen()),
      ],
    ),
    Column(
      children: [
        CustomStatusBanner(),
        Expanded(child: LoyaltyPassportScreen()),
      ],
    ),
    Column(
      children: [
        CustomStatusBanner(),
        Expanded(child: VendorDashboardScreen()),
      ],
    ),
  ];

  Future<void> _handleLogout() async {
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FortBite • Galle Fort'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Directory',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_outlined),
            selectedIcon: Icon(Icons.qr_code_2_rounded),
            label: 'Orders/QR',
          ),
          NavigationDestination(
            icon: Icon(Icons.coffee_outlined),
            selectedIcon: Icon(Icons.coffee_rounded),
            label: 'Brew Guide',
          ),
          NavigationDestination(
            icon: Icon(Icons.loyalty_outlined),
            selectedIcon: Icon(Icons.loyalty_rounded),
            label: 'Fort Passport',
          ),
          NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings_rounded),
            label: 'Vendor Portal',
          ),
        ],
      ),
    );
  }
}
