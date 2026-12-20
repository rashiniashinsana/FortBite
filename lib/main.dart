import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/constants/app_colors.dart';
import 'core/storage/hive_boxes.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/custom_status_banner.dart';
import 'core/widgets/fort_brand.dart';
import 'core/widgets/fort_feedback.dart';
import 'features/auth/domain/entities/auth_user.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/profile_screen.dart';
import 'features/brew_guide/presentation/screens/brew_guide_screen.dart';
import 'features/food_directory/presentation/screens/cafe_directory_screen.dart';
import 'features/loyalty/presentation/screens/loyalty_passport_screen.dart';
import 'features/orders/domain/entities/order.dart';
import 'features/orders/presentation/providers/cart_and_order_provider.dart';
import 'features/orders/presentation/screens/order_history_screen.dart';
import 'features/vendor_admin/presentation/screens/vendor_dashboard_screen.dart';
import 'features/vendor_admin/presentation/screens/vendor_orders_screen.dart';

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
    return MaterialApp(
      title: 'FortBite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const AuthGate(),
    );
  }
}

/// Shows sign-in when there is no session, otherwise the role's home shell.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(currentUserProvider.select((u) => u.id), (previous, next) {
      if (previous != next) ref.invalidate(cartProvider);
    });

    final auth = ref.watch(authProvider);
    if (auth.isLoading && !auth.hasValue) return const _SplashScreen();
    final user = auth.value;
    if (user == null) return const LoginScreen();
    return MainLayoutScreen(key: ValueKey(user.id), user: user);
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primaryEspresso,
      body: Center(child: FortWordmark(emblemSize: 56, fontSize: 40)),
    );
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon, this.page);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}

class MainLayoutScreen extends ConsumerStatefulWidget {
  const MainLayoutScreen({super.key, required this.user});

  final AuthUser user;

  @override
  ConsumerState<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends ConsumerState<MainLayoutScreen> {
  int _index = 0;

  late final List<_Tab> _tabs = widget.user.isVendor
      ? const [
          _Tab('Menu', Icons.menu_book_outlined, Icons.menu_book_rounded, VendorDashboardScreen()),
          _Tab('Orders', Icons.receipt_long_outlined, Icons.receipt_long_rounded, VendorOrdersScreen()),
        ]
      : const [
          _Tab('Discover', Icons.storefront_outlined, Icons.storefront_rounded, CafeDirectoryScreen()),
          _Tab('Orders', Icons.qr_code_2_outlined, Icons.qr_code_2_rounded, OrderHistoryScreen()),
          _Tab('Brew Guide', Icons.coffee_outlined, Icons.coffee_rounded, BrewGuideScreen()),
          _Tab('Passport', Icons.loyalty_outlined, Icons.loyalty_rounded, LoyaltyPassportScreen()),
        ];

  @override
  void initState() {
    super.initState();
    if (!widget.user.isVendor) {
      unawaited(ref.read(orderRepositoryProvider).syncOnSessionStart(widget.user.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SyncSummary?>(autoSyncEventProvider, (_, summary) {
      if (summary != null) showFortSnackBar(context, 'Back online. ${summary.describe()}');
    });
    final pending = widget.user.isVendor ? 0 : ref.watch(pendingSyncCountProvider);

    return Scaffold(
      appBar: FortAppBar(
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.accentGold,
              child: widget.user.isGuest
                  ? const Icon(Icons.person_outline_rounded, size: 18, color: AppColors.espressoDark)
                  : Text(
                      widget.user.initials,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.espressoDark,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          const CustomStatusBanner(),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [for (final tab in _tabs) tab.page],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(
              icon: Badge(
                isLabelVisible: tab.label == 'Orders' && pending > 0,
                label: Text('$pending'),
                child: Icon(tab.icon),
              ),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
