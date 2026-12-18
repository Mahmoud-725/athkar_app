import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// واجهة ألوان قديمة كانت الشاشات بتستخدمها. لسه بتتسجل في الثيم عشان
/// الشاشات الحالية تفضل شغالة، لكن قيمها بقت من الهوية الجديدة.
///
/// الشاشات الجديدة تاخد من `AppTokens` (نحاسي/خط شعري/تدرج/ظل) وColorScheme.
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

  final Color card;
  final Color cardHigh;
  final Color textMuted;
  final Color inactive;
  final Color outline;
  final Color goldCapsule;
  final Color gold;
  final Color mushafPaper;
  final Color mushafFrame;
  final Color qiblaAligned;

  /// نمط النجمة الثمانية في هيدر الرئيسية: 22% فاتح و18% داكن.
  final double headerPatternOpacity;
  final double dotsOpacity;

  static const AppPalette light = AppPalette(
    card: AppColors.lightSurface,
    cardHigh: Color(0xFFF1EBDD),
    textMuted: AppColors.lightTextVariant,
    inactive: Color(0xFF98A29C),
    outline: Color(0xFFE8E2D4),
    goldCapsule: Color(0x24B08D3C),
    gold: AppColors.lightBrass,
    mushafPaper: AppColors.lightMushafPaper,
    mushafFrame: AppColors.lightBrass,
    qiblaAligned: AppColors.qiblaAligned,
    headerPatternOpacity: 0.22,
    dotsOpacity: 0.07,
  );

  static const AppPalette dark = AppPalette(
    card: AppColors.darkSurface,
    cardHigh: Color(0xFF17241E),
    textMuted: AppColors.darkTextVariant,
    inactive: Color(0xFF6E7C75),
    outline: Color(0xFF22302A),
    goldCapsule: Color(0x2EC9A55A),
    gold: AppColors.darkBrass,
    mushafPaper: AppColors.darkMushafPaper,
    mushafFrame: AppColors.darkBrass,
    qiblaAligned: AppColors.qiblaAligned,
    headerPatternOpacity: 0.18,
    dotsOpacity: 0.07,
  );

  static const AppPalette reader = AppPalette(
    card: AppColors.readerSurface,
    cardHigh: Color(0xFFE7DDC2),
    textMuted: Color(0xFF6B5F4A),
    inactive: Color(0xFF9A8D74),
    outline: Color(0x332A2118),
    goldCapsule: Color(0x29C9A227),
    gold: AppColors.readerFrame,
    mushafPaper: AppColors.readerBg,
    mushafFrame: AppColors.readerFrame,
    qiblaAligned: AppColors.qiblaAligned,
    headerPatternOpacity: 0.14,
    dotsOpacity: 0.05,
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
      headerPatternOpacity: lerpDouble(
        headerPatternOpacity,
        other.headerPatternOpacity,
        t,
      )!,
      dotsOpacity: lerpDouble(dotsOpacity, other.dotsOpacity, t)!,
    );
  }
}

/// اختصار للوصول: `context.tokens` و `context.palette`.
extension ThemeAccess on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
