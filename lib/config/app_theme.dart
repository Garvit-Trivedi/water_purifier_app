import 'package:material_ui/material_ui.dart';

import 'constants.dart';

/// Semantic status badge colors exposed via [ThemeExtension] for light and dark themes.
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.pendingBg,
    required this.pendingFg,
    required this.confirmedBg,
    required this.confirmedFg,
    required this.inProgressBg,
    required this.inProgressFg,
    required this.completedBg,
    required this.completedFg,
    required this.cancelledBg,
    required this.cancelledFg,
  });

  final Color pendingBg;
  final Color pendingFg;
  final Color confirmedBg;
  final Color confirmedFg;
  final Color inProgressBg;
  final Color inProgressFg;
  final Color completedBg;
  final Color completedFg;
  final Color cancelledBg;
  final Color cancelledFg;

  static const light = AppStatusColors(
    pendingBg: AppPalette.lightPendingBg,
    pendingFg: AppPalette.lightPendingFg,
    confirmedBg: AppPalette.lightConfirmedBg,
    confirmedFg: AppPalette.lightConfirmedFg,
    inProgressBg: AppPalette.lightInProgressBg,
    inProgressFg: AppPalette.lightInProgressFg,
    completedBg: AppPalette.lightCompletedBg,
    completedFg: AppPalette.lightCompletedFg,
    cancelledBg: AppPalette.lightCancelledBg,
    cancelledFg: AppPalette.lightCancelledFg,
  );

  static const dark = AppStatusColors(
    pendingBg: AppPalette.darkPendingBg,
    pendingFg: AppPalette.darkPendingFg,
    confirmedBg: AppPalette.darkConfirmedBg,
    confirmedFg: AppPalette.darkConfirmedFg,
    inProgressBg: AppPalette.darkInProgressBg,
    inProgressFg: AppPalette.darkInProgressFg,
    completedBg: AppPalette.darkCompletedBg,
    completedFg: AppPalette.darkCompletedFg,
    cancelledBg: AppPalette.darkCancelledBg,
    cancelledFg: AppPalette.darkCancelledFg,
  );

  /// Convenience lookup with a safe fallback to [light].
  static AppStatusColors of(BuildContext context) {
    return Theme.of(context).extension<AppStatusColors>() ?? light;
  }

  @override
  AppStatusColors copyWith({
    Color? pendingBg,
    Color? pendingFg,
    Color? confirmedBg,
    Color? confirmedFg,
    Color? inProgressBg,
    Color? inProgressFg,
    Color? completedBg,
    Color? completedFg,
    Color? cancelledBg,
    Color? cancelledFg,
  }) {
    return AppStatusColors(
      pendingBg: pendingBg ?? this.pendingBg,
      pendingFg: pendingFg ?? this.pendingFg,
      confirmedBg: confirmedBg ?? this.confirmedBg,
      confirmedFg: confirmedFg ?? this.confirmedFg,
      inProgressBg: inProgressBg ?? this.inProgressBg,
      inProgressFg: inProgressFg ?? this.inProgressFg,
      completedBg: completedBg ?? this.completedBg,
      completedFg: completedFg ?? this.completedFg,
      cancelledBg: cancelledBg ?? this.cancelledBg,
      cancelledFg: cancelledFg ?? this.cancelledFg,
    );
  }

  @override
  AppStatusColors lerp(ThemeExtension<AppStatusColors>? other, double t) {
    if (other is! AppStatusColors) return this;
    return AppStatusColors(
      pendingBg: Color.lerp(pendingBg, other.pendingBg, t)!,
      pendingFg: Color.lerp(pendingFg, other.pendingFg, t)!,
      confirmedBg: Color.lerp(confirmedBg, other.confirmedBg, t)!,
      confirmedFg: Color.lerp(confirmedFg, other.confirmedFg, t)!,
      inProgressBg: Color.lerp(inProgressBg, other.inProgressBg, t)!,
      inProgressFg: Color.lerp(inProgressFg, other.inProgressFg, t)!,
      completedBg: Color.lerp(completedBg, other.completedBg, t)!,
      completedFg: Color.lerp(completedFg, other.completedFg, t)!,
      cancelledBg: Color.lerp(cancelledBg, other.cancelledBg, t)!,
      cancelledFg: Color.lerp(cancelledFg, other.cancelledFg, t)!,
    );
  }
}

/// Centralized Material 3 light and dark water-themed styling for the app.
class AppTheme {
  AppTheme._();

  static ThemeData get light => _buildTheme(Brightness.light);
  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppPalette.waterSeed,
      brightness: brightness,
    );

    final baseTextTheme = ThemeData(brightness: brightness).textTheme;
    final textTheme = baseTextTheme.copyWith(
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: isDark
          ? colorScheme.surface
          : AppPalette.lightScaffoldBackground,
      extensions: [isDark ? AppStatusColors.dark : AppStatusColors.light],
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.75),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: buttonShape,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: buttonShape,
          side: BorderSide(color: colorScheme.outline),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        errorMaxLines: 2,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
