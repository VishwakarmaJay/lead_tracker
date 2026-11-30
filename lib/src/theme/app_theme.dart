import 'package:flutter/material.dart';
import 'package:lead_tracker/src/theme/app_color.dart';
import 'package:lead_tracker/src/theme/app_text_theme.dart';

/// Builds the Material 3 light and dark themes with the app extensions.
ThemeData buildAppTheme(Brightness brightness) {
  final colors = brightness == Brightness.dark
      ? AppColors.dark
      : AppColors.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.light.primary,
        brightness: brightness,
      ).copyWith(
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        surface: colors.surface,
        error: colors.danger,
      );

  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.background,
    dividerColor: colors.border,
    // Outlined white fields with rounded corners (docs/design).
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      border: border(colors.border),
      enabledBorder: border(colors.border),
      focusedBorder: border(colors.primary, 1.5),
      errorBorder: border(colors.danger),
      focusedErrorBorder: border(colors.danger, 1.5),
    ),
    // Pill chips: hairline outline, indigo tint + outline when selected.
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      backgroundColor: colors.surface,
      selectedColor: colors.primary.withValues(alpha: 0.12),
      checkmarkColor: colors.primary,
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected)
              ? colors.primary
              : colors.border,
        ),
      ),
    ),
    // Plain surface sheets (no tinted Material 3 container colour).
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      shape: const StadiumBorder(),
    ),
    cardTheme: CardThemeData(
      color: colors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.border),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.background,
      foregroundColor: colors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    extensions: [colors, AppTypography.fromColors(colors)],
  );
}
