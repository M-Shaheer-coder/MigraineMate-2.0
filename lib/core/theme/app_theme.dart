import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../studio/style.dart';

class AppColors {
  // ORIGINAL THEME: OCEANIC NOIR
  static const modernLavender = Color(0xFFA9ABB2);
  static const oceanicNoir = Color(0xFF182B37);
  static const deepseaCore = Color(0xFF303F4B);
  static const darkSea = Color(0xFF4A5560);
  static const perfectStorm = Color(0xFF9799A1);
  static const blueSari = Color(0xFF656B76);
  static const seriousCloud = Color(0xFF7D8088);

  static const background = oceanicNoir;
  static const surface = deepseaCore;
  static const elevatedSurface = darkSea;
  static const primary = modernLavender;
  static const secondary = perfectStorm;
  static const accent = modernLavender;
  static const text = Color(0xFFFFFFFF);
  static const muted = modernLavender;
  static const border = darkSea;

  // Compatibility with existing screens
  static const spaceIndigo = oceanicNoir;
  static const dustyGrape = deepseaCore;
  static const almondSilk = perfectStorm;
  static const lilacAsh = modernLavender;
  static const parchment = text;
  static const purple = deepseaCore;
  static const pink = perfectStorm;
  static const cyan = modernLavender;
  static const roseGold = perfectStorm;
}

class ComfortColors {
  // COMFORT MODE: WARM IVORY & DEEP MOCHA
  static const background = Color(0xFFF7F1E8);
  static const surface = Color(0xFFFFFDF8);
  static const elevatedSurface = Color(0xFFEDE0D0);

  // Darker colours for better readability
  static const primary = Color(0xFF806047);
  static const secondary = Color(0xFF92765F);
  static const champagne = Color(0xFFC5A46F);
  static const text = Color(0xFF35291F);
  static const muted = Color(0xFF6F5B4D);
  static const border = Color(0xFFD9C9B7);

  // Compatibility with existing screens
  static const purple = primary;
  static const pink = champagne;
  static const cyan = secondary;
}

class ThemeController {
  static final ValueNotifier<bool> comfortMode = ValueNotifier<bool>(false);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    comfortMode.value = prefs.getBool('comfortMode') ?? false;
  }

  static Future<void> setComfortMode(bool value) async {
    comfortMode.value = value;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('comfortMode', value);
  }
}

class AppTheme {
  static ThemeData get dark => _buildTheme(
        isLight: false,
        background: studio.background,
        surface: studio.surface,
        elevatedSurface: AppColors.elevatedSurface,
        primary: studio.accent,
        secondary: studio.secondary,
        text: studio.safe('Text'),
        muted: AppColors.muted,
        border: AppColors.border,
      );

  static ThemeData get comfort => _buildTheme(
        isLight: true,
        background: ComfortColors.background,
        surface: ComfortColors.surface,
        elevatedSurface: ComfortColors.elevatedSurface,
        primary: ComfortColors.primary,
        secondary: ComfortColors.secondary,
        text: ComfortColors.text,
        muted: ComfortColors.muted,
        border: ComfortColors.border,
      );

  static ThemeData _buildTheme({
    required bool isLight,
    required Color background,
    required Color surface,
    required Color elevatedSurface,
    required Color primary,
    required Color secondary,
    required Color text,
    required Color muted,
    required Color border,
  }) {
    final brightness = isLight ? Brightness.light : Brightness.dark;

    final base = isLight
        ? ThemeData.light(useMaterial3: true)
        : ThemeData.dark(useMaterial3: true);

    final onPrimary = isLight ? Colors.white : AppColors.oceanicNoir;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: secondary,
      onSecondary: onPrimary,
      surface: surface,
      onSurface: text,
      outline: border,
      outlineVariant: border,
    );

    final heading = TextStyle(
      color: text,
      fontWeight: FontWeight.w700,
    );

    final body = TextStyle(
      color: text,
      fontWeight: FontWeight.w500,
    );

    OutlineInputBorder inputBorder(
      Color color, [
      double width = 1,
    ]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: color,
          width: width,
        ),
      );
    }

    return base.copyWith(
      brightness: brightness,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      colorScheme: colorScheme,
      textTheme: base.textTheme.copyWith(
        displayLarge: heading.copyWith(fontSize: 32),
        displayMedium: heading.copyWith(fontSize: 28),
        displaySmall: heading.copyWith(fontSize: 24),
        headlineLarge: heading.copyWith(fontSize: 26),
        headlineMedium: heading.copyWith(fontSize: 23),
        headlineSmall: heading.copyWith(fontSize: 20),
        titleLarge: heading.copyWith(fontSize: 19),
        titleMedium: heading.copyWith(fontSize: 16),
        titleSmall: heading.copyWith(fontSize: 14),
        bodyLarge: body.copyWith(fontSize: 16),
        bodyMedium: body.copyWith(fontSize: 14),
        bodySmall: body.copyWith(fontSize: 12, color: muted),
        labelLarge: heading.copyWith(fontSize: 14),
        labelMedium: heading.copyWith(fontSize: 12),
        labelSmall: heading.copyWith(fontSize: 11, color: muted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: heading.copyWith(fontSize: 20),
        iconTheme: IconThemeData(color: text),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: border, width: 1.2),
        ),
      ),
      iconTheme: IconThemeData(color: primary),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 15,
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: elevatedSurface,
          foregroundColor: text,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: border),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary, width: 1.4),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? Colors.white : AppColors.oceanicNoir,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 17,
        ),
        hintStyle: TextStyle(color: muted),
        labelStyle: TextStyle(color: text),
        floatingLabelStyle: TextStyle(
          color: primary,
          fontWeight: FontWeight.w700,
        ),
        helperStyle: TextStyle(color: muted),
        prefixIconColor: primary,
        suffixIconColor: primary,
        border: inputBorder(border),
        enabledBorder: inputBorder(border),
        focusedBorder: inputBorder(primary, 2),
        errorBorder: inputBorder(
          const Color(0xFFCF5148),
          1.5,
        ),
        focusedErrorBorder: inputBorder(
          const Color(0xFFCF5148),
          2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: primary.withValues(alpha: 0.22),
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            color: states.contains(WidgetState.selected) ? primary : muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected) ? primary : muted,
          );
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? primary : muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? primary.withValues(alpha: 0.38)
              : muted.withValues(alpha: 0.24);
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? primary
              : Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(onPrimary),
        side: BorderSide(color: muted, width: 1.5),
      ),
      dividerTheme: DividerThemeData(color: border),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: muted.withValues(alpha: 0.25),
        circularTrackColor: muted.withValues(alpha: 0.25),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: elevatedSurface,
        contentTextStyle: TextStyle(color: text),
        actionTextColor: primary,
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      listTileTheme: ListTileThemeData(
        textColor: text,
        iconColor: primary,
        subtitleTextStyle: TextStyle(color: muted),
      ),
    );
  }
}
