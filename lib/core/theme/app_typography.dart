import 'package:material_ui/material_ui.dart';

/// الخطوط: Cairo للواجهة، Amiri للأذكار ونص المصحف.
///
/// الملفات في assets/fonts ومسجلة في pubspec. الترخيص: SIL OFL 1.1 للخطين
/// (النسخة الأصلية محفوظة جانب الملفات في Amiri-OFL.txt و Cairo-OFL.txt).
abstract final class AppTypography {
  static const String ui = 'Cairo';
  static const String adhkar = 'Amiri';

  /// نص الذكر: Amiri بسطره واسع (2.0) لأنه بيتقرأ كتلة واحدة مش سطر واحد.
  static TextStyle dhikr({
    double size = 26,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 2.0,
  }) {
    return TextStyle(
      fontFamily: adhkar,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color,
      letterSpacing: 0,
    );
  }

  /// نص المصحف على صفحة الورق.
  static TextStyle mushaf({
    double size = 28,
    Color? color,
    double height = 2.1,
  }) {
    return TextStyle(
      fontFamily: adhkar,
      fontSize: size,
      height: height,
      color: color,
      letterSpacing: 0,
    );
  }

  static TextTheme textTheme({required Color onSurface, required Color muted}) {
    TextStyle s(double size, FontWeight weight, {Color? color, double height = 1.5}) {
      return TextStyle(
        fontFamily: ui,
        fontSize: size,
        fontWeight: weight,
        color: color ?? onSurface,
        height: height,
        letterSpacing: 0,
      );
    }

    return TextTheme(
      displayLarge: s(40, FontWeight.w700, height: 1.3),
      displayMedium: s(34, FontWeight.w700, height: 1.3),
      displaySmall: s(28, FontWeight.w600, height: 1.35),
      headlineLarge: s(26, FontWeight.w700, height: 1.4),
      headlineMedium: s(22, FontWeight.w600, height: 1.4),
      headlineSmall: s(20, FontWeight.w600, height: 1.4),
      titleLarge: s(18, FontWeight.w600),
      titleMedium: s(16, FontWeight.w600),
      titleSmall: s(14, FontWeight.w600),
      bodyLarge: s(16, FontWeight.w400, height: 1.6),
      bodyMedium: s(14, FontWeight.w400, height: 1.6),
      bodySmall: s(12, FontWeight.w400, color: muted, height: 1.6),
      labelLarge: s(14, FontWeight.w600),
      labelMedium: s(12, FontWeight.w500),
      labelSmall: s(11, FontWeight.w500, height: 1.2),
    );
  }
}
