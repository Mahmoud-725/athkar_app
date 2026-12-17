import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// رموز دلالية (semantic tokens) زيادة على ColorScheme، بتتقرأ من الثيم:
/// `Theme.of(context).extension<AppPalette>()!`.
///
/// السبب إن فيها حاجات مش موجودة في ColorScheme زي شفافية نمط الهيدر
/// وشفافية نقاط شاشة الأذكار، والـ painters في الخطوة 3 هتقراها من هنا.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.card,
    required this.cardHigh,
    required this.textMuted,
    required this.inactive,
    required this.outline,
    required this.goldCapsule,
    required this.gold,
    required this.mushafPaper,
    required this.mushafFrame,
    required this.qiblaAligned,
    required this.headerPatternOpacity,
    required this.dotsOpacity,
  });

  /// سطح الكروت فوق الخلفية.
  final Color card;

  /// سطح أعلى درجة (شرايط، حقول، عناصر داخل الكارت).
  final Color cardHigh;

  final Color textMuted;
  final Color inactive;
  final Color outline;

  /// كبسولة التبويب النشط: الذهبي بشفافية خفيفة.
  final Color goldCapsule;

  final Color gold;
  final Color mushafPaper;
  final Color mushafFrame;
  final Color qiblaAligned;

  /// نمط النجمة الثمانية في هيدر الرئيسية: 22% فاتح و18% داكن.
  final double headerPatternOpacity;

  /// نقاط خلفية شاشة الأذكار: 7%.
  final double dotsOpacity;

  static const AppPalette light = AppPalette(
    card: AppColors.lightCard,
    cardHigh: AppColors.lightCardHigh,
    textMuted: AppColors.lightTextMuted,
    inactive: AppColors.lightInactive,
    outline: AppColors.lightOutline,
    goldCapsule: Color(0x29C9A227), // ذهبي 16%
    gold: AppColors.gold,
    mushafPaper: AppColors.mushafPaper,
    mushafFrame: AppColors.gold,
    qiblaAligned: AppColors.qiblaAligned,
    headerPatternOpacity: 0.22,
    dotsOpacity: 0.07,
  );

  static const AppPalette dark = AppPalette(
    card: AppColors.darkCard,
    cardHigh: AppColors.darkCardHigh,
    textMuted: AppColors.darkTextMuted,
    inactive: AppColors.darkInactive,
    outline: AppColors.darkOutline,
    goldCapsule: Color(0x33C9A227), // ذهبي 20%
    gold: AppColors.gold,
    mushafPaper: AppColors.mushafPaper,
    mushafFrame: AppColors.gold,
    qiblaAligned: AppColors.qiblaAligned,
    headerPatternOpacity: 0.18,
    dotsOpacity: 0.07,
  );

  @override
  AppPalette copyWith({
    Color? card,
    Color? cardHigh,
    Color? textMuted,
    Color? inactive,
    Color? outline,
    Color? goldCapsule,
    Color? gold,
    Color? mushafPaper,
    Color? mushafFrame,
    Color? qiblaAligned,
    double? headerPatternOpacity,
    double? dotsOpacity,
  }) {
    return AppPalette(
      card: card ?? this.card,
      cardHigh: cardHigh ?? this.cardHigh,
      textMuted: textMuted ?? this.textMuted,
      inactive: inactive ?? this.inactive,
      outline: outline ?? this.outline,
      goldCapsule: goldCapsule ?? this.goldCapsule,
      gold: gold ?? this.gold,
      mushafPaper: mushafPaper ?? this.mushafPaper,
      mushafFrame: mushafFrame ?? this.mushafFrame,
      qiblaAligned: qiblaAligned ?? this.qiblaAligned,
      headerPatternOpacity: headerPatternOpacity ?? this.headerPatternOpacity,
      dotsOpacity: dotsOpacity ?? this.dotsOpacity,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      card: Color.lerp(card, other.card, t)!,
      cardHigh: Color.lerp(cardHigh, other.cardHigh, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      inactive: Color.lerp(inactive, other.inactive, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      goldCapsule: Color.lerp(goldCapsule, other.goldCapsule, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      mushafPaper: Color.lerp(mushafPaper, other.mushafPaper, t)!,
      mushafFrame: Color.lerp(mushafFrame, other.mushafFrame, t)!,
      qiblaAligned: Color.lerp(qiblaAligned, other.qiblaAligned, t)!,
      headerPatternOpacity: lerpDouble(headerPatternOpacity, other.headerPatternOpacity, t)!,
      dotsOpacity: lerpDouble(dotsOpacity, other.dotsOpacity, t)!,
    );
  }
}

/// lerp بسيط للأرقام بدون استيراد dart:ui في كل ملف.
double? lerpDouble(num? a, num? b, double t) {
  if (a == null && b == null) return null;
  a ??= 0;
  b ??= 0;
  return (a + (b - a) * t).toDouble();
}
