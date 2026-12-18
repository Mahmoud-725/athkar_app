import 'package:material_ui/material_ui.dart';

/// خلفيات مزخرفة من assets ثابتة (مش رسم برمجي)، وكلها tiles بتتكرر
/// من غير seams: التايل 288px عند 3x يعني 96×96 logical.
abstract final class AppTextures {
  static const String starLight = 'assets/patterns/islamic_star_tile_light.png';
  static const String starDark = 'assets/patterns/islamic_star_tile_dark.png';
  static const String paperLight = 'assets/patterns/paper_grain_light.png';
  static const String paperDark = 'assets/patterns/paper_grain_dark.png';

  /// التايل مرسوم على 3x، فبيترسم 96 logical.
  static const double tileScale = 3;

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static String starAsset(BuildContext context) =>
      _isDark(context) ? starDark : starLight;

  static String paperAsset(BuildContext context) =>
      _isDark(context) ? paperDark : paperLight;

  /// ديكور خلفية الصفحة: لون الصفحة + النقش متكرر من أعلى-يسار.
  ///
  /// التكرار لازم يبدأ من نفس النقطة في كل طبقة (الصفحة والهيدر الثابت)،
  /// عشان النقش يفضل متصل من غير قطع عند حدود الهيدر.
  static BoxDecoration patternDecoration(BuildContext context) {
    return BoxDecoration(
      color: Theme.of(context).scaffoldBackgroundColor,
      image: DecorationImage(
        image: ExactAssetImage(starAsset(context), scale: tileScale),
        repeat: ImageRepeat.repeat,
        alignment: Alignment.topLeft,
        fit: BoxFit.none,
      ),
    );
  }

  /// ديكور الورق: نفس الفكرة بحبيبات الورق.
  static BoxDecoration paperDecoration(BuildContext context) {
    return BoxDecoration(
      color: Theme.of(context).scaffoldBackgroundColor,
      image: DecorationImage(
        image: ExactAssetImage(paperAsset(context), scale: tileScale),
        repeat: ImageRepeat.repeat,
        alignment: Alignment.topLeft,
        fit: BoxFit.none,
      ),
    );
  }
}

/// خلفية الصفحة بالنقش الهندسي الخفيف (نحاسي 5% فاتح / 6% داكن).
class PatternBackground extends StatelessWidget {
  const PatternBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(decoration: AppTextures.patternDecoration(context));
  }
}

/// خلفية ورق المصحف: حبيبات + ظل داخلي خفيف على الحواف.
///
/// جاهزة للتركيب على شاشة المصحف لما ترجع؛ مش متركّبة على أي شاشة دلوقت.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        DecoratedBox(decoration: AppTextures.paperDecoration(context)),
        // ظل داخلي بسيط على الحواف، عشان إحساس الورق المطوي.
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 0.95,
                colors: <Color>[
                  scheme.surface.withValues(alpha: 0),
                  scheme.shadow.withValues(alpha: 0.06),
                ],
                stops: const <double>[0.72, 1],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
