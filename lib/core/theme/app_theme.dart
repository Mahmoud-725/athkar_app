import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_typography.dart';

/// الثيم الفاتح والداكن. Material 3، خط Cairo، والألوان من [AppColors].
///
/// ملاحظة: درجات primaryContainer/outlineVariant مش في المواصفات، فمشتقة من
/// الأخضر والذهبي بنفس عائلة اللون، وقابلة للتعديل من مكان واحد هنا.
abstract final class AppTheme {
  static ThemeData get light => _build(
    brightness: Brightness.light,
    palette: AppPalette.light,
    surface: AppColors.lightBackground,
    onSurface: AppColors.lightText,
    primaryContainer: const Color(0xFFD7E7DF),
    onPrimaryContainer: const Color(0xFF0C2C21),
    error: const Color(0xFFB3261E),
    onError: Colors.white,
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    palette: AppPalette.dark,
    surface: AppColors.darkBackground,
    onSurface: AppColors.darkText,
    primaryContainer: const Color(0xFF14372B),
    onPrimaryContainer: const Color(0xFFCFE7DB),
    error: const Color(0xFFF2B8B5),
    onError: const Color(0xFF601410),
  );

  static ThemeData _build({
    required Brightness brightness,
    required AppPalette palette,
    required Color surface,
    required Color onSurface,
    required Color primaryContainer,
    required Color onPrimaryContainer,
    required Color error,
    required Color onError,
  }) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.green,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.green,
          onPrimary: AppColors.onGreen,
          primaryContainer: primaryContainer,
          onPrimaryContainer: onPrimaryContainer,
          secondary: AppColors.gold,
          onSecondary: AppColors.onGold,
          tertiary: AppColors.gold,
          onTertiary: AppColors.onGold,
          error: error,
          onError: onError,
          surface: surface,
          onSurface: onSurface,
          onSurfaceVariant: palette.textMuted,
          outline: palette.outline,
          surfaceContainerLowest: surface,
          surfaceContainerLow: palette.card,
          surfaceContainer: palette.card,
          surfaceContainerHigh: palette.cardHigh,
          surfaceContainerHighest: palette.cardHigh,
        );

    final text = AppTypography.textTheme(
      onSurface: onSurface,
      muted: palette.textMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: surface,
      canvasColor: surface,
      fontFamily: AppTypography.ui,
      textTheme: text,
      extensions: <ThemeExtension<dynamic>>[palette],
      splashFactory: InkSparkle.splashFactory,

      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: onSurface, size: 24),
      ),

      // الشريط السفلي: نصوص دايمة تحت الأيقونات، كبسولة ذهبية ورا التبويب النشط،
      // وحواف علوية مستديرة بتتنفذ في الويدجت نفسه (الخطوة 4) بـ ClipRRect.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: palette.goldCapsule,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 26,
            color: selected ? AppColors.green : palette.inactive,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelSmall!.copyWith(
            color: selected ? AppColors.green : palette.inactive,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
      ),

      cardTheme: CardThemeData(
        color: palette.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.outline),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.green,
          foregroundColor: AppColors.onGreen,
          minimumSize: const Size(64, 52),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.green,
          minimumSize: const Size(64, 52),
          textStyle: text.labelLarge,
          side: BorderSide(color: palette.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.green,
          textStyle: text.labelLarge,
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: palette.cardHigh,
        selectedColor: palette.goldCapsule,
        side: BorderSide(color: palette.outline),
        labelStyle: text.labelMedium,
        shape: const StadiumBorder(),
      ),

      dividerTheme: DividerThemeData(
        color: palette.outline,
        thickness: 1,
        space: 1,
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: palette.card,
        showDragHandle: true,
        dragHandleColor: palette.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.cardHigh,
        contentTextStyle: text.bodyMedium,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.green,
        linearTrackColor: Colors.transparent,
      ),

      iconTheme: IconThemeData(color: onSurface, size: 24),

      listTileTheme: ListTileThemeData(
        iconColor: palette.textMuted,
        textColor: onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),

      // العربية بتتكسر لو مفيش مساحة كفاية للارتفاع، فنرفع الحد الأدنى شوية.
      visualDensity: VisualDensity.standard,
    );
  }
}
