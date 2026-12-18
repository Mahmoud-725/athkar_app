import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// النافذة الزمنية اللي القوس بيرسمها. دلوقتي الظهر → المغرب، وجاهزة
/// لأي نافذة تانية (مثلًا من الصلاة اللي فاتت للجاية) من غير تغيير الرسام.
class SunArcWindow {
  const SunArcWindow({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

/// النافذة الافتراضية للقوس: من الظهر للمغرب.
///
/// القرار المتعلق بتغييرها (مثلًا نافذة الصلاة الحالية) لسه عند محمود؛
/// التغيير هنا بس، والرسام والكارت بياخدوا أي نافذة.
SunArcWindow sunArcWindowFor({
  required DateTime? dhuhr,
  required DateTime? maghrib,
}) {
  final start = dhuhr;
  final end = maghrib;
  if (start == null || end == null || !end.isAfter(start)) {
    final now = DateTime.now();
    return SunArcWindow(
      start: now,
      end: now.add(const Duration(minutes: 1)),
    );
  }
  return SunArcWindow(start: start, end: end);
}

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

  /// نسبة التقدم بين الظهر والمغرب: 0 عند الظهر، 1 عند المغرب.
  ///
  /// دي دالة نقية عشان تتختبر لوحدها (فيها الغلطة اللي حصلت قبل كده).
  static double progressFor({
    required DateTime now,
    required DateTime dhuhr,
    required DateTime maghrib,
  }) {
    final total = maghrib.difference(dhuhr).inSeconds;
    if (total <= 0) return 0;
    return (now.difference(dhuhr).inSeconds / total).clamp(0.0, 1.0).toDouble();
  }

  /// نقطة على القوس عند تقدم [t]: t = 0 عند **الظهر على اليمين**،
  /// و t = 1 عند **المغرب على الشمال** (اتجاه القراءة العربي).
  static Offset pointOnArc(double t, Size size) {
    final baseline = size.height - 1;
    final rx = (size.width / 2) - 4;
    final ry = size.height - 12;
    final angle = math.pi * t.clamp(0.0, 1.0);
    return Offset(
      size.width / 2 + rx * math.cos(angle),
      baseline - ry * math.sin(angle),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = progress.clamp(0.0, 1.0);
    final baseline = size.height - 1;

    Offset pointAt(double t) => pointOnArc(t, size);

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
