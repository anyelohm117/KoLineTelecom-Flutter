import 'package:flutter/material.dart';

import 'app_colors.dart';

const appOutline = Color(0xFF334B67);
const appMuted = Color(0xFFAEC1D6);

final ThemeData appTheme = _buildTheme();

ThemeData _buildTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: cyan,
    brightness: Brightness.dark,
  ).copyWith(
    primary: cyan,
    onPrimary: navy,
    surface: panel,
    surfaceContainer: panel,
    surfaceContainerHigh: field,
    onSurface: const Color(0xFFF0F5FA),
    onSurfaceVariant: appMuted,
    outline: appOutline,
    outlineVariant: appOutline,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: 'Open Sans',
    scaffoldBackgroundColor: const Color(0xFF081425),
  );
  final text = base.textTheme;
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  const buttonSize = Size(0, 48);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);

  OutlineInputBorder inputBorder(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return base.copyWith(
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -.6,
      ),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.45),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: panel,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: text.titleLarge?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w700,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        side: const BorderSide(color: appOutline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: field,
      border: inputBorder(appOutline),
      enabledBorder: inputBorder(appOutline),
      focusedBorder: inputBorder(cyan, 1.5),
      errorBorder: inputBorder(colors.error),
      focusedErrorBorder: inputBorder(colors.error, 1.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
  );
}
