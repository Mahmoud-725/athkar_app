import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// قيم الهوية البصرية اللي مالهاش مكان في ColorScheme: النحاسي، الخط الشعري،
/// تدرج الهيرو، الظلال، وورق المصحف.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.brass,
    required this.hairline,
    required this.heroGradient,
    required this.heroText,
    required this.heroGlow,
    required this.mushafPaper,
    required this.mushafFrame,
    required this.sunArcElapsed,
    required this.sunDot,
    required this.shadowSoft,
    required this.shadowLifted,
    required this.onBrass,
  });

  /// النحاسي — للتمييز بس: نقطة الصلاة القادمة، أرقام الآيات، الإطارات.
  final Color brass;

  /// خط شعري 0.5px للفواصل.
  final Color hairline;

  /// تدرج كارت الهيرو بزاوية 160°.
  final LinearGradient heroGradient;

  /// لون النص فوق الهيرو.
  final Color heroText;

  /// توهج ذهبي خافت في زاوية الهيرو.
  final RadialGradient heroGlow;

  final Color mushafPaper;
  final Color mushafFrame;

  /// لون الجزء المنقضي من قوس الشمس.
  final Color sunArcElapsed;
  final Color sunDot;

  final List<BoxShadow> shadowSoft;
  final List<BoxShadow> shadowLifted;

  final Color onBrass;

  static const AppTokens light = AppTokens(
    brass: AppColors.lightBrass,
    hairline: AppColors.lightHairline,
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[AppColors.lightHeroStart, AppColors.lightHeroEnd],
    ),
    heroText: AppColors.lightHeroText,
    heroGlow: RadialGradient(
      center: Alignment(0.7, -0.9),
      radius: 1.1,
      colors: <Color>[Color(0x47D6B05C), Color(0x00D6B05C)],
    ),
    mushafPaper: AppColors.lightMushafPaper,
    mushafFrame: AppColors.lightBrass,
    sunArcElapsed: AppColors.sunArcGold,
    sunDot: AppColors.sunDot,
    shadowSoft: <BoxShadow>[
      BoxShadow(color: Color(0x0F14231D), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x1214231D), blurRadius: 20, offset: Offset(0, 6)),
    ],
    shadowLifted: <BoxShadow>[
      BoxShadow(color: Color(0x1414231D), blurRadius: 4, offset: Offset(0, 2)),
      BoxShadow(color: Color(0x1A14231D), blurRadius: 28, offset: Offset(0, 10)),
    ],
    onBrass: Color(0xFF2A2205),
  );

  static const AppTokens dark = AppTokens(
    brass: AppColors.darkBrass,
    hairline: AppColors.darkHairline,
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[AppColors.darkHeroStart, AppColors.darkHeroEnd],
    ),
    heroText: AppColors.darkHeroText,
    heroGlow: RadialGradient(
      center: Alignment(0.7, -0.9),
      radius: 1.1,
      colors: <Color>[Color(0x40D6B05C), Color(0x00D6B05C)],
    ),
    mushafPaper: AppColors.darkMushafPaper,
    mushafFrame: AppColors.darkBrass,
    sunArcElapsed: AppColors.sunArcGold,
    sunDot: AppColors.sunDot,
    shadowSoft: <BoxShadow>[
      BoxShadow(color: Color(0x66000000), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x59000000), blurRadius: 24, offset: Offset(0, 8)),
    ],
    shadowLifted: <BoxShadow>[
      BoxShadow(color: Color(0x73000000), blurRadius: 4, offset: Offset(0, 2)),
      BoxShadow(color: Color(0x66000000), blurRadius: 32, offset: Offset(0, 12)),
    ],
    onBrass: Color(0xFF241C05),
  );

  /// وضع القراءة: ورق دافي ونص بنّي غامق وإطار ذهبي.
  static const AppTokens reader = AppTokens(
    brass: AppColors.readerFrame,
    hairline: Color(0x1A2A2118),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[AppColors.readerSurface, AppColors.readerBg],
    ),
    heroText: AppColors.readerInk,
    heroGlow: RadialGradient(
      center: Alignment(0.7, -0.9),
      radius: 1.1,
      colors: <Color>[Color(0x33C9A227), Color(0x00C9A227)],
    ),
    mushafPaper: AppColors.readerBg,
    mushafFrame: AppColors.readerFrame,
    sunArcElapsed: AppColors.sunArcGold,
    sunDot: AppColors.sunDot,
    shadowSoft: <BoxShadow>[
      BoxShadow(color: Color(0x142A2118), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x1A2A2118), blurRadius: 20, offset: Offset(0, 6)),
    ],
    shadowLifted: <BoxShadow>[
      BoxShadow(color: Color(0x1F2A2118), blurRadius: 4, offset: Offset(0, 2)),
      BoxShadow(color: Color(0x262A2118), blurRadius: 28, offset: Offset(0, 10)),
    ],
    onBrass: Color(0xFF2A2205),
  );

  @override
  AppTokens copyWith({
    Color? brass,
    Color? hairline,
    LinearGradient? heroGradient,
    Color? heroText,
    RadialGradient? heroGlow,
    Color? mushafPaper,
    Color? mushafFrame,
    Color? sunArcElapsed,
    Color? sunDot,
    List<BoxShadow>? shadowSoft,
    List<BoxShadow>? shadowLifted,
    Color? onBrass,
  }) {
    return AppTokens(
      brass: brass ?? this.brass,
      hairline: hairline ?? this.hairline,
      heroGradient: heroGradient ?? this.heroGradient,
      heroText: heroText ?? this.heroText,
      heroGlow: heroGlow ?? this.heroGlow,
      mushafPaper: mushafPaper ?? this.mushafPaper,
      mushafFrame: mushafFrame ?? this.mushafFrame,
      sunArcElapsed: sunArcElapsed ?? this.sunArcElapsed,
      sunDot: sunDot ?? this.sunDot,
      shadowSoft: shadowSoft ?? this.shadowSoft,
      shadowLifted: shadowLifted ?? this.shadowLifted,
      onBrass: onBrass ?? this.onBrass,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      brass: Color.lerp(brass, other.brass, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      heroGradient: LinearGradient.lerp(heroGradient, other.heroGradient, t)!,
      heroText: Color.lerp(heroText, other.heroText, t)!,
      heroGlow: RadialGradient.lerp(heroGlow, other.heroGlow, t)!,
      mushafPaper: Color.lerp(mushafPaper, other.mushafPaper, t)!,
      mushafFrame: Color.lerp(mushafFrame, other.mushafFrame, t)!,
      sunArcElapsed: Color.lerp(sunArcElapsed, other.sunArcElapsed, t)!,
      sunDot: Color.lerp(sunDot, other.sunDot, t)!,
      shadowSoft: BoxShadow.lerpList(shadowSoft, other.shadowSoft, t)!,
      shadowLifted: BoxShadow.lerpList(shadowLifted, other.shadowLifted, t)!,
      onBrass: Color.lerp(onBrass, other.onBrass, t)!,
    );
  }
}
