import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';

/// نقاط خضراء خفيفة جداً لخلفية شاشة الأذكار.
///
/// الشفافية 7% من [AppPalette.dotsOpacity]. النقاط بتترسم بـ drawPoints
/// (رسمة واحدة لكل الشاشة) عشان تفضل رخيصة على أجهزة ضعيفة.
class DotsBackgroundPainter extends CustomPainter {
  const DotsBackgroundPainter({
    required this.color,
    required this.opacity,
    this.spacing = 22,
    this.dotDiameter = 2.4,
  });

  final Color color;
  final double opacity;
  final double spacing;
  final double dotDiameter;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || opacity <= 0) return;

    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = dotDiameter
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final points = <Offset>[];
    var row = 0;
    for (double y = spacing / 2; y < size.height; y += spacing) {
      final shift = row.isEven ? 0.0 : spacing / 2;
      for (double x = spacing / 2; x < size.width; x += spacing) {
        points.add(Offset(x + shift, y));
      }
      row++;
    }

    canvas.drawPoints(PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(DotsBackgroundPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.opacity != opacity ||
        oldDelegate.spacing != spacing ||
        oldDelegate.dotDiameter != dotDiameter;
  }
}

/// خلفية جاهزة لشاشات الأذكار.
class DotsBackground extends StatelessWidget {
  const DotsBackground({
    super.key,
    required this.child,
    this.palette,
    this.spacing = 22,
  });

  final Widget child;
  final AppPalette? palette;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final tokens = palette ?? Theme.of(context).extension<AppPalette>()!;
    return CustomPaint(
      painter: DotsBackgroundPainter(
        color: Theme.of(context).colorScheme.primary,
        opacity: tokens.dotsOpacity,
        spacing: spacing,
      ),
      child: child,
    );
  }
}
