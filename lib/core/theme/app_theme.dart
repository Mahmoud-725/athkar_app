import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// الثيم بالهوية الجديدة: فاتح، داكن، ووضع قراءة للمصحف.
///
/// الـ ColorScheme معرّف يدويًا بالكامل (مش fromSeed) عشان كل درجة تبقى
/// مقصودة. المخصصات اللي مالهاش مكان في المخطط بتسكن في [AppTokens].
abstract final class AppTheme {
  static ThemeData get light => _build(
    brightness: Brightness.light,
    scheme: _lightScheme,
    palette: AppPalette.light,
    tokens: AppTokens.light,
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    scheme: _darkScheme,
    palette: AppPalette.dark,
    tokens: AppTokens.dark,
  );

  /// وضع القراءة: ورق دافي ونص بنّي، لإطار المصحف.
  static ThemeData get reader => _build(
    brightness: Brightness.light,
    scheme: _readerScheme,
    palette: AppPalette.reader,
    tokens: AppTokens.reader,
  );

  // ================= المخططات =================

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.lightHeroText,
    primaryContainer: Color(0xFFDCE9E3),
    onPrimaryContainer: Color(0xFF0B2A20),
    secondary: AppColors.lightBrass,
    onSecondary: Color(0xFFFFF8E7),
    secondaryContainer: Color(0xFFF1E6C9),
    onSecondaryContainer: Color(0xFF3A2F12),
    tertiary: AppColors.lightHeroEnd,
    onTertiary: Color(0xFFF2F7F4),
    tertiaryContainer: Color(0xFFD6EDE3),
    onTertiaryContainer: Color(0xFF0D3527),
    error: AppColors.errorLight,
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: AppColors.lightBg,
    onSurface: AppColors.lightInk,
    onSurfaceVariant: AppColors.lightTextVariant,
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFDFBF6),
    surfaceContainer: Color(0xFFF7F3EA),
    surfaceContainerHigh: Color(0xFFF1EBDD),
    surfaceContainerHighest: Color(0xFFEAE3D2),
    outline: Color(0xFFD9D2C2),
    outlineVariant: Color(0xFFE8E2D4),
    shadow: AppColors.lightInk,
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF14231D),
    onInverseSurface: Color(0xFFF7F3EA),
    inversePrimary: Color(0xFF6FC3A0),
    surfaceTint: Color(0x00000000),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.darkPrimary,
    onPrimary: Color(0xFF06231A),
    primaryContainer: Color(0xFF123A2C),
    onPrimaryContainer: Color(0xFFCDEBDD),
    secondary: AppColors.darkBrass,
    onSecondary: Color(0xFF241C05),
    secondaryContainer: Color(0xFF33290F),
    onSecondaryContainer: Color(0xFFF2E2BC),
    tertiary: Color(0xFF9FD8C0),
    onTertiary: Color(0xFF06231A),
    tertiaryContainer: Color(0xFF17342A),
    onTertiaryContainer: Color(0xFFCDEBDD),
    error: AppColors.errorDark,
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFF9DEDC),
    surface: AppColors.darkBg,
    onSurface: AppColors.darkInk,
    onSurfaceVariant: AppColors.darkTextVariant,
    surfaceContainerLowest: Color(0xFF060D0B),
    surfaceContainerLow: Color(0xFF0F1A15),
    surfaceContainer: Color(0xFF121D18),
    surfaceContainerHigh: Color(0xFF17241E),
    surfaceContainerHighest: Color(0xFF1D2C25),
    outline: Color(0xFF2C3A33),
    outlineVariant: Color(0xFF22302A),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFECE7DA),
    onInverseSurface: Color(0xFF0A1310),
    inversePrimary: Color(0xFF0E3B2E),
    surfaceTint: Color(0x00000000),
  );

  static const ColorScheme _readerScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.readerInk,
    onPrimary: AppColors.readerBg,
    primaryContainer: AppColors.readerSurface,
    onPrimaryContainer: AppColors.readerInk,
    secondary: AppColors.readerFrame,
    onSecondary: Color(0xFF2A2205),
    secondaryContainer: Color(0xFFE7DDC2),
    onSecondaryContainer: Color(0xFF2A2118),
    tertiary: Color(0xFF6B5F4A),
    onTertiary: AppColors.readerBg,
    tertiaryContainer: Color(0xFFE7DDC2),
    onTertiaryContainer: Color(0xFF2A2118),
    error: AppColors.errorLight,
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: AppColors.readerBg,
    onSurface: AppColors.readerInk,
    onSurfaceVariant: Color(0xFF6B5F4A),
    surfaceContainerLowest: AppColors.readerBg,
    surfaceContainerLow: Color(0xFFF1EAD5),
    surfaceContainer: AppColors.readerSurface,
    surfaceContainerHigh: Color(0xFFE7DDC2),
    surfaceContainerHighest: Color(0xFFDFD3B4),
    outline: Color(0xFFB9AB8C),
    outlineVariant: Color(0x332A2118),
    shadow: AppColors.readerInk,
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF2A2118),
    onInverseSurface: AppColors.readerBg,
    inversePrimary: Color(0xFFE7DDC2),
    surfaceTint: Color(0x00000000),
  );

  // ================= البناء =================

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required AppPalette palette,
    required AppTokens tokens,
  }) {
    final text = AppTypography.textTheme(
      onSurface: scheme.onSurface,
      muted: scheme.onSurfaceVariant,
    );
    // الأزرار الممتلئة: أخضر الهوية الغامق مع نص فاتح في الوضعين. في الداكن
    // مابنستعملش scheme.primary (الأخضر النعناعي) لأنه لون تمييز مش خلفية.
    final filledBg = brightness == Brightness.dark
        ? const Color(0xFF17513C)
        : scheme.primary;
    final filledFg = brightness == Brightness.dark
        ? const Color(0xFFF4EFE2)
        : scheme.onPrimary;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      fontFamily: AppTypography.ui,
      textTheme: text,
      extensions: <ThemeExtension<dynamic>>[tokens, palette],
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,

      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: text.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
      ),

      // الشريط العائم بيتنفذ في الويدجت نفسه؛ هنا بس الألوان والخطوط.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelSmall!.copyWith(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
          );
        }),
      ),

      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.listCard),
          side: BorderSide(color: tokens.hairline, width: AppStroke.hairline),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: filledBg,
          foregroundColor: filledFg,
          minimumSize: const Size(64, AppSpacing.minTouch),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(64, AppSpacing.minTouch),
          textStyle: text.labelLarge,
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(48, AppSpacing.minTouch),
          textStyle: text.labelLarge,
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurfaceVariant,
          minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: tokens.brass.withValues(alpha: 0.16),
        side: BorderSide(color: tokens.hairline, width: AppStroke.hairline),
        labelStyle: text.labelMedium,
        shape: const StadiumBorder(),
      ),

      dividerTheme: DividerThemeData(
        color: tokens.hairline,
        thickness: AppStroke.hairline,
        space: AppStroke.hairline,
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: scheme.surfaceContainerLowest,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: tokens.hairline,
      ),

      sliderTheme: SliderThemeData(
        activeTrackColor: tokens.brass,
        inactiveTrackColor: tokens.hairline,
        thumbColor: tokens.brass,
        overlayColor: tokens.brass.withValues(alpha: 0.12),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return scheme.onPrimary;
          return scheme.surfaceContainerLowest;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return scheme.primary;
          return scheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : scheme.outline,
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        minVerticalPadding: AppSpacing.sm,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.iconBox),
        ),
      ),

      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(AppRadius.iconBox),
        ),
        textStyle: text.labelSmall?.copyWith(color: scheme.onInverseSurface),
      ),

      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 24),
    );
  }
}

/// انتقال الثيم بنفس مدة [AppMotion.theme].
ThemeData themed(ThemeData base) => base.copyWith(
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    },
  ),
);
