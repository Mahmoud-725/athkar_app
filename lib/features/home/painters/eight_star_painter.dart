import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';

/// نمط النجمة الثمانية (الخاتم) لخلفية هيدر الرئيسية.
///
/// النجمة الثمانية بتترسم من مربعين حوالين نفس المركز: واحد بزاوية 45° والتاني
/// بزاوية 0°، وده أصل شكل "الخاتم" في الزخرفة الإسلامية.
///
/// الشفافية جاية من [AppPalette.headerPatternOpacity]: 22% في الفاتح و18% في
/// الداكن. النمط خفيف عن قصد ومش بيتحط ورا نصوص أساسية.
class EightStarPainter extends CustomPainter {
  const EightStarPainter({
    required this.color,
    required this.opacity,
    this.spacing = 78,
    this.strokeWidth = 1.1,
    this.fadeBottom = 1,
  });

  final Color color;
  final double opacity;

  /// المسافة بين مراكز النجوم.
  final double spacing;
  final double strokeWidth;

  /// مضاعف الشفافية عند آخر الشاشة. القيمة 1 = النمط موحّد، وأقل من 1 = النمط
  /// بيخف تدريجياً لتحت عشان ما يزاحمش النصوص الأساسية.
  final double fadeBottom;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || opacity <= 0) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final base = color.withValues(alpha: opacity);
    if (fadeBottom < 1) {
      paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[base, color.withValues(alpha: opacity * fadeBottom)],
      ).createShader(Offset.zero & size);
    } else {
      paint.color = base;
    }

    final radius = spacing * 0.34;
    final rowStep = spacing * 0.75;
    final path = Path();

    var row = 0;
    for (double y = -rowStep; y <= size.height + rowStep; y += rowStep) {
      final shift = row.isEven ? 0.0 : spacing / 2;
      for (double x = -spacing; x <= size.width + spacing; x += spacing) {
        _addStar(path, Offset(x + shift, y), radius);
      }
      row++;
    }

    // كل النجوم في مسار واحد: رسمة واحدة بدل مئات الرسمات.
    canvas.drawPath(path, paint);
  }

  void _addStar(Path path, Offset center, double radius) {
    // المربع الأول (معيّن): رؤوسه على المحورين.
    path.addPolygon(<Offset>[
      Offset(center.dx, center.dy - radius),
      Offset(center.dx + radius, center.dy),
      Offset(center.dx, center.dy + radius),
      Offset(center.dx - radius, center.dy),
    ], true);

    // المربع الثاني (محاذي للمحاور) بنصف قطر أصغر شوية.
    final half = radius / math.sqrt2;
    path.addPolygon(<Offset>[
      Offset(center.dx - half, center.dy - half),
      Offset(center.dx + half, center.dy - half),
      Offset(center.dx + half, center.dy + half),
      Offset(center.dx - half, center.dy + half),
    ], true);
  }

  @override
  bool shouldRepaint(EightStarPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.opacity != opacity ||
        oldDelegate.spacing != spacing ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.fadeBottom != fadeBottom;
  }
}

/// خلفية جاهزة: النمط ورا أي محتوى.
class EightStarBackground extends StatelessWidget {
  const EightStarBackground({
    super.key,
    required this.child,
    this.palette,
    this.spacing = 78,
    this.fadeBottom = 1,
  });

  final Widget child;

  /// اختياري: لو مش متحدد بيقرا من الثيم.
  final AppPalette? palette;
  final double spacing;

  /// 1 = موحّد، أقل من 1 = يخف تدريجياً لتحت.
  final double fadeBottom;

  @override
  Widget build(BuildContext context) {
    final tokens = palette ?? Theme.of(context).extension<AppPalette>()!;
    return CustomPaint(
      painter: EightStarPainter(
        color: tokens.gold,
        opacity: tokens.headerPatternOpacity,
        spacing: spacing,
        fadeBottom: fadeBottom,
      ),
      child: child,
    );
  }
}
