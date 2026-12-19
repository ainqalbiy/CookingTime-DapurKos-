import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Tema terang dan gelap DapurKos.
/// Dipakai oleh MaterialApp (theme / darkTheme) di main.dart.
class AppTheme {
  AppTheme._();

  static const String fontFamily = 'Poppins';

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.mandarin,
    onPrimary: Colors.white,
    secondary: AppColors.tropicana,
    onSecondary: Colors.white,
    tertiary: AppColors.daisyDesi,
    onTertiary: AppColors.textPrimary,
    error: AppColors.sengaSengana,
    onError: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.mandarin,
    onPrimary: Colors.white,
    secondary: AppColors.kiwiColada,
    onSecondary: AppColors.darkBackground,
    tertiary: AppColors.daisyDesi,
    onTertiary: AppColors.darkBackground,
    error: AppColors.darkError,
    onError: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    onSurface: AppColors.darkTextPrimary,
  );

  static ThemeData get light => _build(
        scheme: _lightScheme,
        background: AppColors.vanillaCream,
        textSecondary: AppColors.textSecondary,
      );

  static ThemeData get dark => _build(
        scheme: _darkScheme,
        background: AppColors.darkBackground,
        textSecondary: AppColors.darkTextSecondary,
      );

  static ThemeData _build({
    required ColorScheme scheme,
    required Color background,
    required Color textSecondary,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      fontFamily: fontFamily,
      colorScheme: scheme,
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: base.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: scheme.onPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(0, 48),
          side: BorderSide(color: scheme.primary, width: 1.5),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        backgroundColor: scheme.surface,
        selectedItemColor: scheme.primary,
        unselectedItemColor: textSecondary,
        showUnselectedLabels: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}