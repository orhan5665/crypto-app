import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';
import 'app_spacing.dart';

/// Uygulama teması
///
/// Design system componentlerini (colors, typography, spacing)
/// birleştirerek tutarlı bir ThemeData oluşturur.
///
/// Kullanım:
/// ```dart
/// MaterialApp(
///   theme: buildAppTheme(),
///   ...
/// )
/// ```
ThemeData buildAppTheme() {
  return ThemeData(
    // Brightness
    brightness: Brightness.dark,

    // Color scheme
    colorScheme: ColorScheme.dark(
      primary: AppColors.primary,
      primaryContainer: AppColors.primaryDark,
      secondary: AppColors.info,
      surface: AppColors.surface,
      error: AppColors.error,
      onPrimary: AppColors.textPrimary,
      onSecondary: AppColors.textPrimary,
      onSurface: AppColors.textPrimary,
      onError: AppColors.textPrimary,
    ),

    // Scaffold background
    scaffoldBackgroundColor: AppColors.background,

    // App bar theme
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: AppTextStyles.h3.copyWith(color: AppColors.textPrimary),
      iconTheme: IconThemeData(color: AppColors.textPrimary),
    ),

    // Card theme
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: AppSpacing.paddingSM,
    ),

    // Text theme
    textTheme: TextTheme(
      displayLarge: AppTextStyles.h1.copyWith(color: AppColors.textPrimary),
      displayMedium: AppTextStyles.h2.copyWith(color: AppColors.textPrimary),
      displaySmall: AppTextStyles.h3.copyWith(color: AppColors.textPrimary),
      headlineMedium: AppTextStyles.h4.copyWith(color: AppColors.textPrimary),
      bodyLarge: AppTextStyles.body1.copyWith(color: AppColors.textPrimary),
      bodyMedium: AppTextStyles.body2.copyWith(color: AppColors.textPrimary),
      bodySmall: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
      labelLarge: AppTextStyles.button.copyWith(color: AppColors.textPrimary),
      labelMedium: AppTextStyles.label.copyWith(color: AppColors.textSecondary),
      labelSmall: AppTextStyles.small.copyWith(color: AppColors.textHint),
    ),

    // Button themes
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        padding: AppSpacing.button,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: AppTextStyles.button,
        elevation: 2,
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: AppSpacing.button,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: AppTextStyles.button,
        side: BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: AppSpacing.button,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: AppTextStyles.button,
      ),
    ),

    // Icon theme
    iconTheme: IconThemeData(
      color: AppColors.textPrimary,
      size: 24,
    ),

    // Divider theme
    dividerTheme: DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: AppSpacing.md,
    ),

    // Input decoration theme
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.backgroundElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.error, width: 2),
      ),
      contentPadding: AppSpacing.paddingMD,
      hintStyle: AppTextStyles.body1.copyWith(color: AppColors.textHint),
      labelStyle: AppTextStyles.label.copyWith(color: AppColors.textSecondary),
      errorStyle: AppTextStyles.caption.copyWith(color: AppColors.error),
    ),

    // Chip theme
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.backgroundElevated,
      deleteIconColor: AppColors.textSecondary,
      disabledColor: AppColors.backgroundElevated.withValues(alpha: 0.5),
      selectedColor: AppColors.primary,
      secondarySelectedColor: AppColors.primaryDark,
      labelPadding: AppSpacing.horizontalSM,
      padding: AppSpacing.paddingSM,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      labelStyle: AppTextStyles.body2.copyWith(color: AppColors.textPrimary),
      secondaryLabelStyle: AppTextStyles.body2.copyWith(color: AppColors.textPrimary),
      brightness: Brightness.dark,
    ),

    // Tab bar theme
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.primary,
      unselectedLabelColor: AppColors.textSecondary,
      labelStyle: AppTextStyles.button,
      unselectedLabelStyle: AppTextStyles.button,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(color: AppColors.primary, width: 3),
      ),
      indicatorSize: TabBarIndicatorSize.tab,
    ),

    // Bottom sheet theme
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      modalBackgroundColor: AppColors.surface,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(16),
        ),
      ),
    ),

    // Dialog theme
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      titleTextStyle: AppTextStyles.h3.copyWith(color: AppColors.textPrimary),
      contentTextStyle: AppTextStyles.body1.copyWith(color: AppColors.textPrimary),
    ),

    // Snackbar theme
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.backgroundElevated,
      contentTextStyle: AppTextStyles.body1.copyWith(color: AppColors.textPrimary),
      actionTextColor: AppColors.primary,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),

    // Switch theme
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.primary;
        }
        return AppColors.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.primaryLight.withValues(alpha: 0.5);
        }
        return AppColors.border;
      }),
    ),

    // Slider theme
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: AppColors.border,
      thumbColor: AppColors.primary,
      overlayColor: AppColors.primary.withValues(alpha: 0.2),
      valueIndicatorColor: AppColors.primary,
      valueIndicatorTextStyle: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
    ),

    // Progress indicator theme
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.border,
      circularTrackColor: AppColors.border,
    ),

    // Tooltip theme
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.backgroundElevated,
        borderRadius: BorderRadius.circular(4),
      ),
      textStyle: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
      padding: AppSpacing.paddingSM,
    ),

    // List tile theme
    listTileTheme: ListTileThemeData(
      contentPadding: AppSpacing.listItem,
      iconColor: AppColors.textSecondary,
      textColor: AppColors.textPrimary,
      tileColor: Colors.transparent,
      selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),

    // Floating action button theme
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.textPrimary,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
  );
}
