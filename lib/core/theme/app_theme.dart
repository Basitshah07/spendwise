import 'package:flutter/material.dart';

/// SpendWise design system — premium dark navy fintech palette.
class AppColors {
  AppColors._();

  // Dark palette (from design spec)
  static const Color bgDark = Color(0xFF0B1220);
  static const Color bgSecondaryDark = Color(0xFF111827);
  static const Color cardDark = Color(0xFF172033);
  static const Color borderDark = Color(0xFF263247);
  static const Color textDark = Color(0xFFF8FAFC);
  static const Color subtextDark = Color(0xFF94A3B8);

  // Light palette
  static const Color bgLight = Color(0xFFF4F7FC);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color textLight = Color(0xFF0F172A);
  static const Color subtextLight = Color(0xFF64748B);

  // Brand / semantic
  static const Color primary = Color(0xFF3B82F6);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color primaryDeep = Color(0xFF1D4ED8);
  static const Color income = Color(0xFF22C55E);
  static const Color expense = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color orange = Color(0xFFF97316);

  static const LinearGradient balanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF3B82F6), Color(0xFF60A5FA)],
  );

  static const double radiusCard = 20;
  static const double radiusSmall = 14;
}

class AppTheme {
  AppTheme._();

  static ThemeData dark() => _build(Brightness.dark);
  static ThemeData light() => _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final ColorScheme scheme = isDark
        ? const ColorScheme.dark(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            secondary: AppColors.primaryLight,
            onSecondary: Colors.white,
            tertiary: AppColors.income,
            onTertiary: Colors.white,
            error: AppColors.expense,
            onError: Colors.white,
            surface: AppColors.cardDark,
            surfaceContainerHighest: AppColors.bgSecondaryDark,
            onSurface: AppColors.textDark,
            onSurfaceVariant: AppColors.subtextDark,
            outline: AppColors.borderDark,
            outlineVariant: AppColors.borderDark,
          )
        : const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            secondary: AppColors.primaryLight,
            onSecondary: Colors.white,
            tertiary: AppColors.income,
            onTertiary: Colors.white,
            error: AppColors.expense,
            onError: Colors.white,
            surface: AppColors.cardLight,
            surfaceContainerHighest: Color(0xFFEDF2F9),
            onSurface: AppColors.textLight,
            onSurfaceVariant: AppColors.subtextLight,
            outline: AppColors.borderLight,
            outlineVariant: AppColors.borderLight,
          );

    final Color textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final Color subColor =
        isDark ? AppColors.subtextDark : AppColors.subtextLight;

    TextStyle heading(double size, FontWeight weight) => TextStyle(
          fontFamily: 'Space Grotesk',
          fontSize: size,
          fontWeight: weight,
          color: textColor,
          letterSpacing: -0.3,
        );
    TextStyle body(double size, [Color? color, FontWeight? weight]) =>
        TextStyle(
          fontFamily: 'Inter',
          fontSize: size,
          fontWeight: weight ?? FontWeight.w400,
          color: color ?? textColor,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      fontFamily: 'Inter',
      dividerColor: scheme.outlineVariant,
      iconTheme: IconThemeData(color: textColor),
      textTheme: TextTheme(
        displaySmall: heading(32, FontWeight.w700),
        headlineMedium: heading(26, FontWeight.w700),
        headlineSmall: heading(22, FontWeight.w700),
        titleLarge: heading(19, FontWeight.w600),
        titleMedium: body(16, textColor, FontWeight.w600),
        titleSmall: body(14, textColor, FontWeight.w600),
        bodyLarge: body(16),
        bodyMedium: body(14),
        bodySmall: body(12.5, subColor),
        labelLarge: body(14, textColor, FontWeight.w600),
        labelMedium: body(12, subColor, FontWeight.w500),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors.cardDark : AppColors.textLight,
        contentTextStyle: body(14, isDark ? AppColors.textDark : Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      // Explicit button text styles so buttons always use Inter, even where
      // a local styleFrom(textStyle:) overrides size/weight.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 6,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
    );
  }
}

/// Shared input decoration so every form field looks consistent.
InputDecoration appInputDecoration(
  BuildContext context, {
  required String hint,
  IconData? icon,
  String? prefixText,
}) {
  final scheme = Theme.of(context).colorScheme;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusSmall),
        borderSide: BorderSide(color: color),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: scheme.onSurfaceVariant),
    prefixIcon:
        icon == null ? null : Icon(icon, color: scheme.onSurfaceVariant),
    prefixText: prefixText,
    filled: true,
    fillColor: scheme.surfaceContainerHighest,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: border(scheme.outlineVariant),
    enabledBorder: border(scheme.outlineVariant),
    focusedBorder: border(AppColors.primary),
  );
}
