import 'package:material_ui/material_ui.dart';

/// الخطوط: Cairo للواجهة، Amiri للعناوين الكبيرة والصلوات والأذكار والآيات،
/// وAmiri Quran لصفحات المصحف.
///
/// الملفات في assets/fonts ومسجلة في pubspec. الترخيص: SIL OFL 1.1.
abstract final class AppTypography {
  static const String ui = 'Cairo';
  static const String adhkar = 'Amiri';
  static const String quran = 'AmiriQuran';

  /// اسم الصلاة في كارت الهيرو.
  static TextStyle heroPrayer({Color? color}) => TextStyle(
    fontFamily: adhkar,
    fontSize: 38,
    fontWeight: FontWeight.w400,
    height: 1.25,
    letterSpacing: 0,
    color: color,
  );

  /// وقت الصلاة في كارت الهيرو — وزن خفيف زي المواصفات.
  static TextStyle heroTime({Color? color}) => TextStyle(
    fontFamily: ui,
    fontSize: 26,
    fontWeight: FontWeight.w300,
    height: 1.2,
    letterSpacing: 0,
    color: color,
  );

  /// الأرقام الكبيرة (وقت، عدّاد) بوزن خفيف.
  static TextStyle numeral({double size = 26, Color? color}) => TextStyle(
    fontFamily: ui,
    fontSize: size,
    fontWeight: FontWeight.w300,
    height: 1.2,
    letterSpacing: 0,
    color: color,
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
  );

  /// لافتة السورة.
  static TextStyle surahBand({Color? color}) => TextStyle(
    fontFamily: adhkar,
    fontSize: 19,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
    color: color,
  );

  /// نص الآيات: سطر واسع جدًا لأنه بيتقرأ ككتلة.
  static TextStyle ayah({double size = 22, Color? color}) => TextStyle(
    fontFamily: quran,
    fontSize: size,
    height: 2.3,
    letterSpacing: 0,
    color: color,
  );

  /// رقم الآية بين قوسين.
  static TextStyle ayahNumber({Color? color}) => TextStyle(
    fontFamily: quran,
    fontSize: 16,
    height: 1.6,
    letterSpacing: 0,
    color: color,
  );

  /// نص الذكر: Amiri بسطره واسع.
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
    double size = 22,
    Color? color,
    double height = 2.3,
  }) {
    return TextStyle(
      fontFamily: quran,
      fontSize: size,
      height: height,
      color: color,
      letterSpacing: 0,
    );
  }

  static TextTheme textTheme({required Color onSurface, required Color muted}) {
    TextStyle s(
      double size,
      FontWeight weight, {
      Color? color,
      double height = 1.5,
    }) {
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
      displaySmall: s(28, FontWeight.w700, height: 1.35),
      headlineLarge: s(26, FontWeight.w700, height: 1.4),
      headlineMedium: s(22, FontWeight.w700, height: 1.4),
      headlineSmall: s(20, FontWeight.w700, height: 1.4),
      titleLarge: s(18, FontWeight.w700),
      titleMedium: s(16, FontWeight.w500),
      titleSmall: s(14, FontWeight.w500),
      bodyLarge: s(16, FontWeight.w400, height: 1.6),
      bodyMedium: s(14, FontWeight.w400, height: 1.6),
      bodySmall: s(12, FontWeight.w400, color: muted, height: 1.6),
      labelLarge: s(14, FontWeight.w500),
      labelMedium: s(12, FontWeight.w500),
      labelSmall: s(10.5, FontWeight.w500, height: 1.2),
    );
  }
}
