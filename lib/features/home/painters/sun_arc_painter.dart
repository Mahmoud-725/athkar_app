import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// قوس الشمس بين الظهر والمغرب.
///
/// قوس منقّط، الجزء المنقضي منه خط ذهبي متصل، والشمس نقطة بهالة شفافة،
/// وخط الأفق تحت. الحركة من اليمين لليسار (اتجاه القراءة العربي):
/// التقدم 0 = الظهر على اليمين، والتقدم 1 = المغرب على اليسار.
class SunArcPainter extends CustomPainter {
  const SunArcPainter({
    required this.progress,
    required this.arcColor,
    required this.elapsedColor,
    required this.sunColor,
    required this.horizonColor,
    this.dotCount = 26,
  });

  /// من 0 (الظهر) لـ 1 (المغرب).
  final double progress;

  /// لون القوس المنقّط (غير المنقضي).
  final Color arcColor;

  /// لون الجزء المنقضي — ذهبي #D6B05C.
  final Color elapsedColor;

  /// لون نقطة الشمس #E8C873.
  final Color sunColor;

  final Color horizonColor;

  /// عدد نقاط القوس.
  final int dotCount;

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = progress.clamp(0.0, 1.0);
    final baseline = size.height - 1;
    final rx = (size.width / 2) - 4;
    final ry = size.height - 12;

    // t = 0 عند الظهر (يمين الشاشة) و t = 1 عند المغرب (شمالها).
    Offset pointAt(double t) {
      final angle = math.pi * (1 - t);
      return Offset(
        size.width / 2 + rx * math.cos(angle),
        baseline - ry * math.sin(angle),
      );
    }

    // القوس المنقّط كله الأول.
    final dotPaint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.fill;
    for (var i = 0; i < dotCount; i++) {
      final t = i / (dotCount - 1);
      canvas.drawCircle(pointAt(t), 1.4, dotPaint);
    }

    // الجزء المنقضي: خط ذهبي سمك 2 من الظهر لحد الشمس.
    if (clamped > 0.001) {
      final elapsedPaint = Paint()
        ..color = elapsedColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      final steps = math.max(2, (dotCount * clamped).ceil());
      final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
      for (var i = 1; i <= steps; i++) {
        final p = pointAt((i / steps) * clamped);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, elapsedPaint);
    }

    // الشمس: هالة شفافة ثم نقطة.
    final sun = pointAt(clamped);
    canvas.drawCircle(
      sun,
      11,
      Paint()..color = sunColor.withValues(alpha: 0.16),
    );
    canvas.drawCircle(
      sun,
      6,
      Paint()..color = sunColor.withValues(alpha: 0.28),
    );
    canvas.drawCircle(sun, 3.6, Paint()..color = sunColor);

    // خط الأفق.
    canvas.drawLine(
      Offset(0, baseline),
      Offset(size.width, baseline),
      Paint()
        ..color = horizonColor
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(SunArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.arcColor != arcColor ||
        oldDelegate.elapsedColor != elapsedColor ||
        oldDelegate.sunColor != sunColor ||
        oldDelegate.horizonColor != horizonColor;
  }
}
