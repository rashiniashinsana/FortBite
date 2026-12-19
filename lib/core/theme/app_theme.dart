import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';

abstract final class AppTheme {
  static const double radius = 12;

  static TextStyle serif({
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w700,
    Color color = AppColors.espressoDark,
  }) {
    return GoogleFonts.playfairDisplay(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  static ThemeData light() {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primaryEspresso,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primaryEspresso,
          onPrimary: Colors.white,
          secondary: AppColors.accentGold,
          onSecondary: AppColors.espressoDark,
          tertiary: AppColors.terracotta,
          onTertiary: Colors.white,
          error: AppColors.terracotta,
          surface: AppColors.parchmentBackground,
          onSurface: AppColors.charcoalInk,
          surfaceContainerHighest: AppColors.creamSurface,
          outline: AppColors.warmSandBorder,
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.parchmentBackground,
    );

    final bodyText = base.textTheme.apply(
      fontFamily: GoogleFonts.inter().fontFamily,
      bodyColor: AppColors.charcoalInk,
      displayColor: AppColors.espressoDark,
    );
    final textTheme = bodyText.copyWith(
      displaySmall: serif(fontSize: 34),
      headlineMedium: serif(fontSize: 30),
      headlineSmall: serif(fontSize: 24),
      titleLarge: serif(fontSize: 21),
    );

    OutlineInputBorder inputBorder(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primaryEspresso,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: serif(fontSize: 22, color: AppColors.accentGold),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: textTheme.bodyLarge?.copyWith(color: AppColors.mutedUmber),
        prefixIconColor: AppColors.mutedUmber,
        suffixIconColor: AppColors.mutedUmber,
        border: inputBorder(AppColors.warmSandBorder),
        enabledBorder: inputBorder(AppColors.warmSandBorder),
        focusedBorder: inputBorder(AppColors.accentGold, 1.6),
        errorBorder: inputBorder(AppColors.terracotta),
        focusedErrorBorder: inputBorder(AppColors.terracotta, 1.6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accentGold,
          foregroundColor: AppColors.espressoDark,
          disabledBackgroundColor: AppColors.accentGold.withValues(alpha: 0.4),
          minimumSize: const Size.fromHeight(52),
          shape: buttonShape,
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryEspresso,
          side: const BorderSide(color: AppColors.warmSandBorder),
          shape: buttonShape,
          minimumSize: const Size(0, 44),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.goldText,
          textStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.accentGold,
        foregroundColor: AppColors.espressoDark,
      ),
      cardTheme: CardThemeData(
        color: AppColors.creamSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.warmSandBorder),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.creamSurface,
        selectedColor: AppColors.goldSoft,
        side: const BorderSide(color: AppColors.warmSandBorder),
        labelStyle: textTheme.labelLarge?.copyWith(color: AppColors.charcoalInk),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      dividerTheme: const DividerThemeData(color: AppColors.warmSandBorder),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.creamSurface,
        indicatorColor: AppColors.goldSoft,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.primaryEspresso
                : AppColors.mutedUmber,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primaryEspresso : AppColors.mutedUmber,
          );
        }),
      ),
    );
  }
}
