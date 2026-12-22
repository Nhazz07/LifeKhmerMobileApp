import 'package:flutter/material.dart';

class AppColors {
  static const emerald = Color(0xFF0A6C60);
  static const emeraldDeep = Color(0xFF07524A);
  static const teal = Color(0xFF17A394);
  static const mint = Color(0xFF8FD9CF);
  static const offWhite = Color(0xFFF5F8F7);
  static const charcoal = Color(0xFF0D1614);
  static const softSurface = Color(0xFFE8F3F0);
  static const darkSurface = Color(0xFF15201E);
  static const coral = Color(0xFFE07A5F);
  static const amber = Color(0xFFE9A23B);
  static const blue = Color(0xFF3F7FBF);
  static const violet = Color(0xFF8B6BC9);
  static const rose = Color(0xFFD85A7F);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B5E54), emerald, Color(0xFF14988A)],
  );
}

ColorScheme _lightScheme() {
  final base = ColorScheme.fromSeed(
    seedColor: AppColors.emerald,
    brightness: Brightness.light,
  );
  return base.copyWith(
    primary: AppColors.emerald,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFD3EFEA),
    onPrimaryContainer: const Color(0xFF04322C),
    secondary: const Color(0xFF2F7F75),
    onSecondary: Colors.white,
    secondaryContainer: const Color(0xFFDCF2ED),
    onSecondaryContainer: const Color(0xFF0A3A35),
    tertiary: const Color(0xFFB06A3B),
    onTertiary: Colors.white,
    tertiaryContainer: const Color(0xFFFAE4D3),
    onTertiaryContainer: const Color(0xFF3D200B),
    error: const Color(0xFFB3261E),
    onError: Colors.white,
    errorContainer: const Color(0xFFF9DEDC),
    onErrorContainer: const Color(0xFF410E0B),
    surface: AppColors.offWhite,
    onSurface: const Color(0xFF101E1C),
    onSurfaceVariant: const Color(0xFF52635F),
    outline: const Color(0xFF7B8C88),
    outlineVariant: const Color(0xFFD8E4E1),
    inverseSurface: const Color(0xFF1C2A27),
    onInverseSurface: const Color(0xFFECF3F1),
    inversePrimary: AppColors.mint,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: const Color(0xFFEDF4F2),
    surfaceContainerHigh: const Color(0xFFE6EFEC),
    surfaceContainerHighest: const Color(0xFFDFEAE7),
    surfaceTint: Colors.transparent,
    shadow: const Color(0xFF0C1F1B),
  );
}

ColorScheme _darkScheme() {
  final base = ColorScheme.fromSeed(
    seedColor: AppColors.emerald,
    brightness: Brightness.dark,
  );
  return base.copyWith(
    primary: const Color(0xFF7FD8CC),
    onPrimary: const Color(0xFF003731),
    primaryContainer: const Color(0xFF0C4F47),
    onPrimaryContainer: const Color(0xFFB4EFE7),
    secondary: const Color(0xFF95D2C8),
    onSecondary: const Color(0xFF003731),
    secondaryContainer: const Color(0xFF1B403B),
    onSecondaryContainer: const Color(0xFFC5EFE8),
    tertiary: const Color(0xFFF0B68F),
    onTertiary: const Color(0xFF4A280F),
    tertiaryContainer: const Color(0xFF5E3A20),
    onTertiaryContainer: const Color(0xFFFFDCC4),
    error: const Color(0xFFFFB4AB),
    onError: const Color(0xFF690005),
    errorContainer: const Color(0xFF93000A),
    onErrorContainer: const Color(0xFFFFDAD6),
    surface: AppColors.charcoal,
    onSurface: const Color(0xFFE0ECE8),
    onSurfaceVariant: const Color(0xFFA3B5B0),
    outline: const Color(0xFF7C8E89),
    outlineVariant: const Color(0xFF2E3D3A),
    inverseSurface: const Color(0xFFE0ECE8),
    onInverseSurface: const Color(0xFF172522),
    inversePrimary: AppColors.emerald,
    surfaceContainerLowest: const Color(0xFF0A1210),
    surfaceContainerLow: AppColors.darkSurface,
    surfaceContainer: const Color(0xFF1A2523),
    surfaceContainerHigh: const Color(0xFF22302D),
    surfaceContainerHighest: const Color(0xFF2A3936),
    surfaceTint: Colors.transparent,
    shadow: Colors.black,
  );
}

OutlineInputBorder _inputBorder(Color color, double radius, double width) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color, width: width),
  );
}

TextTheme _buildTextTheme(ThemeData base) {
  return base.textTheme.copyWith(
    headlineLarge: base.textTheme.headlineLarge?.copyWith(
      fontSize: 30,
      fontWeight: FontWeight.w800,
      height: 1.2,
      letterSpacing: -0.6,
    ),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      height: 1.2,
      letterSpacing: -0.4,
    ),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      height: 1.22,
      letterSpacing: -0.2,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontSize: 19,
      fontWeight: FontWeight.w700,
      height: 1.25,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontSize: 16.5,
      fontWeight: FontWeight.w700,
      height: 1.3,
    ),
    titleSmall: base.textTheme.titleSmall?.copyWith(
      fontSize: 14.5,
      fontWeight: FontWeight.w700,
      height: 1.3,
    ),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 15.5, height: 1.45),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
    bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 12.5, height: 1.35),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    ),
    labelMedium: base.textTheme.labelMedium?.copyWith(
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    ),
    labelSmall: base.textTheme.labelSmall?.copyWith(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
    ),
  );
}

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = isDark ? _darkScheme() : _lightScheme();

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamilyFallback: const ['Noto Sans Khmer', 'Khmer OS', 'Roboto'],
  );
  final textTheme = _buildTextTheme(base);

  final resolvedTextTheme = base.textTheme.merge(textTheme);

  return base.copyWith(
    textTheme: resolvedTextTheme,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: scheme.onSurface,
      iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
      actionsIconTheme: IconThemeData(color: scheme.onSurface, size: 24),
      titleTextStyle: resolvedTextTheme.titleLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w800,
        fontSize: 18,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark
          ? scheme.surfaceContainer
          : scheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: resolvedTextTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
      ),
      labelStyle: resolvedTextTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      floatingLabelStyle: resolvedTextTheme.labelMedium?.copyWith(
        color: scheme.primary,
        fontWeight: FontWeight.w700,
      ),
      prefixIconColor: scheme.onSurfaceVariant,
      suffixIconColor: scheme.onSurfaceVariant,
      iconColor: scheme.onSurfaceVariant,
      helperStyle: resolvedTextTheme.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      errorStyle: resolvedTextTheme.bodySmall?.copyWith(
        color: scheme.error,
        fontWeight: FontWeight.w600,
      ),
      border: _inputBorder(scheme.outlineVariant, 14, 1),
      enabledBorder: _inputBorder(
        scheme.outlineVariant.withValues(alpha: 0.9),
        14,
        1,
      ),
      focusedBorder: _inputBorder(scheme.primary, 14, 1.8),
      errorBorder: _inputBorder(scheme.error, 14, 1.2),
      focusedErrorBorder: _inputBorder(scheme.error, 14, 1.8),
      disabledBorder: _inputBorder(
        scheme.outlineVariant.withValues(alpha: 0.5),
        14,
        1,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        elevation: 0,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: scheme.primary.withValues(alpha: 0.35),
        disabledForegroundColor: scheme.onPrimary.withValues(alpha: 0.8),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: resolvedTextTheme.labelLarge?.copyWith(
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: resolvedTextTheme.labelLarge?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: resolvedTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.8),
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: scheme.surfaceContainer,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(
        color: scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.8),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: resolvedTextTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurfaceVariant,
      ),
      secondaryLabelStyle: resolvedTextTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      showCheckmark: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.13),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
          size: 24,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return resolvedTextTheme.labelSmall?.copyWith(
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          fontSize: 11.5,
          letterSpacing: 0.1,
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: scheme.inversePrimary,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: resolvedTextTheme.titleLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w800,
      ),
      contentTextStyle: resolvedTextTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      modalBackgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      titleTextStyle: resolvedTextTheme.bodyLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      subtitleTextStyle: resolvedTextTheme.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: isDark ? 0.6 : 0.7),
      thickness: 1,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
        textStyle: WidgetStatePropertyAll(
          resolvedTextTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.surfaceContainerLow,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurfaceVariant,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.outlineVariant,
          ),
        ),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primary.withValues(alpha: 0.12),
      linearMinHeight: 8,
    ),
    sliderTheme: base.sliderTheme.copyWith(
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.primary.withValues(alpha: 0.16),
      thumbColor: scheme.primary,
      overlayColor: scheme.primary.withValues(alpha: 0.12),
      trackHeight: 5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      headerBackgroundColor: scheme.primary,
      headerForegroundColor: scheme.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: TextStyle(
        color: scheme.onInverseSurface,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      waitDuration: const Duration(milliseconds: 400),
    ),
    splashFactory: InkSparkle.splashFactory,
  );
}
