import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/storage/hive_boxes.dart';
import '../../../../main.dart';
import '../../data/datasources/auth_local_datasource.dart';
import '../widgets/auth_hero_art.dart';
import 'login_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _navTimer = Timer(const Duration(seconds: 2), _resolveInitialRoute);
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    super.dispose();
  }

  void _resolveInitialRoute() {
    if (!mounted) return;
    final prefs = HiveBoxes.userPreferences;
    final token = prefs.get(AuthLocalDatasourceImpl.tokenKey) as String?;
    final role = prefs.get(AuthLocalDatasourceImpl.userRoleKey) as String?;
    final hasSession =
        token != null && token.isNotEmpty && role != null && role.isNotEmpty;

    final destination =
        hasSession ? const MainLayoutScreen() : const LoginScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryEspresso,
              AppColors.espressoDark,
              Color(0xFF2D1B10),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FortHeroMedallion(),
                const SizedBox(height: 28),
                Text(
                  'FORTBITE',
                  style: GoogleFonts.cinzel(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4.5,
                    color: AppColors.parchmentBackground,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: 56,
                  height: 2,
                  color: AppColors.accentGold,
                ),
                const SizedBox(height: 14),
                Text(
                  'Galle Fort Artisan Coffee & Food Companion',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.parchmentBackground
                            .withValues(alpha: 0.88),
                        letterSpacing: 0.4,
                      ),
                ),
                const SizedBox(height: 44),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.accentGold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
