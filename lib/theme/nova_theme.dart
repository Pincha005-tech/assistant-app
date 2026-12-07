import 'package:flutter/material.dart';

abstract final class NovaColors {
  static const background = Color(0xFF070B18);
  static const backgroundRaised = Color(0xFF100E22);
  static const card = Color(0xFF17132E);
  static const cardBorder = Color(0xFF2C2650);
  static const primary = Color(0xFF7C5CFF);
  static const primarySoft = Color(0xFF2A2158);
  static const blue = Color(0xFF6CB6FF);
  static const violet = Color(0xFFB15CFF);
  static const textMuted = Color(0xFFB7B3D6);
  static const textFaint = Color(0xFF8E89A8);
  static const success = Color(0xFF3DDC97);
  static const userBubble = Color(0xFF6D4DFF);
  static const assistantBubble = Color(0xFF1C1836);
}

ThemeData buildNovaTheme() {
  const scheme = ColorScheme.dark(
    surface: NovaColors.background,
    primary: NovaColors.primary,
    onPrimary: Colors.white,
    secondary: NovaColors.blue,
    onSecondary: Colors.white,
    primaryContainer: NovaColors.primarySoft,
    onPrimaryContainer: Colors.white,
    surfaceContainerHighest: NovaColors.card,
    onSurface: Colors.white,
    onSurfaceVariant: NovaColors.textMuted,
    outline: NovaColors.cardBorder,
    error: Color(0xFFFF6B8A),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: NovaColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: NovaColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(22)),
        side: BorderSide(color: NovaColors.cardBorder),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: NovaColors.backgroundRaised,
      indicatorColor: NovaColors.primarySoft,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? Colors.white : NovaColors.textFaint,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? NovaColors.blue : NovaColors.textFaint,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: NovaColors.card,
      hintStyle: const TextStyle(color: NovaColors.textFaint),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: NovaColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: NovaColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: NovaColors.primary),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: NovaColors.card,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
    dividerColor: NovaColors.cardBorder,
  );
}
