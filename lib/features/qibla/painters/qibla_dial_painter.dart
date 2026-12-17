import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';

/// بوصلة القبلة: قرص بيلف مع الهاتف، أيقونة الكعبة الذهبية على الإطار،
/// ومؤشر ثابت في الأعلى. لما المؤشر يقع على الكعبة في هامش ±3° الإطار بيتحول
/// لأخضر سميك.
class QiblaDialPainter extends CustomPainter {
  const QiblaDialPainter({
    required this.heading,
    required this.qiblaBearing,
    required this.aligned,
    required this.palette,
    required this.surface,
    required this.textColor,
    required this.alignedColor,
    required this.labelStyle,
  });

  /// اتجاه الهاتف (شمال حقيقي). null معناها مفيش قراءة لسه.
  final double? heading;
  final double? qiblaBearing;
  final bool aligned;
  final AppPalette palette;
  final Color surface;
  final Color textColor;
  final Color alignedColor;

  /// ستايل أرقام/حروف الجهات، جاي من الثيم عشان الخط يبقى Cairo مش الافتراضي.
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 18;

    // قرص الخلفية.
    canvas.drawCircle(center, radius, Paint()..color = surface);

    final rotation = heading == null ? 0.0 : -heading! * math.pi / 180;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    _drawTicks(canvas, radius);
    _drawCardinals(canvas, radius);
    if (qiblaBearing != null) {
      _drawKaaba(canvas, radius, qiblaBearing! * math.pi / 180);
    }

    canvas.restore();

    _drawFrame(canvas, center, radius);
    _drawFixedIndicator(canvas, center, radius);
  }

  void _drawTicks(Canvas canvas, double radius) {
    final minor = Paint()
      ..color = palette.outline
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final major = Paint()
      ..color = palette.textMuted
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (var degree = 0; degree < 360; degree += 15) {
      final isMajor = degree % 90 == 0;
      final rad = degree * math.pi / 180;
      final outer = radius - 6;
      final inner = outer - (isMajor ? 16 : 9);
      final paint = isMajor ? major : minor;
      canvas.drawLine(
        Offset(math.sin(rad) * inner, -math.cos(rad) * inner),
        Offset(math.sin(rad) * outer, -math.cos(rad) * outer),
        paint,
      );
    }
  }

  void _drawCardinals(Canvas canvas, double radius) {
    const labels = <String, String>{
      'شمال': '0',
      'شرق': '90',
      'جنوب': '180',
      'غرب': '270',
    };
    for (final entry in labels.entries) {
      final rad = double.parse(entry.value) * math.pi / 180;
      final distance = radius - 42;
      final painter = TextPainter(
        text: TextSpan(
          text: entry.key,
          style: labelStyle.copyWith(
            color: palette.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      final offset = Offset(
        math.sin(rad) * distance - painter.width / 2,
        -math.cos(rad) * distance - painter.height / 2,
      );
      painter.paint(canvas, offset);
    }
  }

  /// أيقونة الكعبة على الإطار: مربع ذهبي بوشاح داكن وباب.
  void _drawKaaba(Canvas canvas, double radius, double rad) {
    final distance = radius - 12;
    final center = Offset(
      math.sin(rad) * distance,
      -math.cos(rad) * distance,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    // الكعبة بتفضل رأسية مع القرص.
    canvas.rotate(-rad);

    const side = 26.0;
    final body = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(3)),
      Paint()..color = palette.gold,
    );
    // الوشاح الذهبي الغامق أعلى الكعبة.
    canvas.drawRect(
      Rect.fromLTWH(-side / 2, -side / 2, side, side * 0.26),
      Paint()..color = const Color(0xFF2A2205),
    );
    // الباب.
    canvas.drawRect(
      Rect.fromLTWH(side * 0.06, 0, side * 0.2, side * 0.34),
      Paint()..color = const Color(0xFF2A2205),
    );
    canvas.restore();
  }

  void _drawFrame(Canvas canvas, Offset center, double radius) {
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = aligned ? 4 : 1.4
      ..color = aligned ? alignedColor : palette.outline;
    canvas.drawCircle(center, radius, frame);
  }

  void _drawFixedIndicator(Canvas canvas, Offset center, double radius) {
    final paint = Paint()..color = aligned ? alignedColor : palette.gold;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius + 2)
      ..lineTo(center.dx - 9, center.dy - radius - 14)
      ..lineTo(center.dx + 9, center.dy - radius - 14)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(QiblaDialPainter oldDelegate) {
    return oldDelegate.heading != heading ||
        oldDelegate.qiblaBearing != qiblaBearing ||
        oldDelegate.aligned != aligned ||
        oldDelegate.palette != palette ||
        oldDelegate.surface != surface ||
        oldDelegate.textColor != textColor ||
        oldDelegate.alignedColor != alignedColor;
  }
}
