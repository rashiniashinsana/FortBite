import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/constants/app_colors.dart';
import 'core/storage/hive_boxes.dart';
import 'core/widgets/custom_status_banner.dart';
import 'features/brew_guide/presentation/brew_guide_screen.dart';
import 'features/food_directory/presentation/screens/cafe_directory_screen.dart';
import 'features/loyalty/presentation/loyalty_screen.dart';
import 'features/orders/presentation/screens/order_history_screen.dart';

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
            fontSize: 12,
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
      home: const MainLayoutScreen(),
    );
  }
}

class MainLayoutScreen extends StatefulWidget {
  const MainLayoutScreen({super.key});

  @override
  State<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends State<MainLayoutScreen> {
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
        Expanded(child: LoyaltyScreen()),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FortBite • Galle Fort')),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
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
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.coffee_outlined),
            selectedIcon: Icon(Icons.coffee_rounded),
            label: 'Brew Guide',
          ),
          NavigationDestination(
            icon: Icon(Icons.loyalty_outlined),
            selectedIcon: Icon(Icons.loyalty_rounded),
            label: 'Passport',
          ),
        ],
      ),
    );
  }
}
