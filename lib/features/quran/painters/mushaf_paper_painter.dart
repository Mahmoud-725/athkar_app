import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';

/// ورق المصحف: لون سادة #F4EEDB وإطار ذهبي رفيع، بدون أي زخرفة.
///
/// الورق ثابت في الوضعين (فاتح وداكن) لأن صفحة المصحف بتتقرأ على ورق مش على
/// خلفية التطبيق.
class MushafPaperPainter extends CustomPainter {
  const MushafPaperPainter({
    required this.paperColor,
    required this.frameColor,
    this.frameInset = 12,
    this.frameWidth = 1,
    this.cornerRadius = 4,
  });

  final Color paperColor;
  final Color frameColor;
  final double frameInset;
  final double frameWidth;
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final paper = Paint()..color = paperColor;
    canvas.drawRect(Offset.zero & size, paper);

    final frameRect = (Offset.zero & size).deflate(frameInset);
    if (frameRect.width <= 0 || frameRect.height <= 0) return;

    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = frameWidth
      ..color = frameColor
      ..isAntiAlias = true;

    canvas.drawRRect(
      RRect.fromRectAndRadius(frameRect, Radius.circular(cornerRadius)),
      frame,
    );
  }

  @override
  bool shouldRepaint(MushafPaperPainter oldDelegate) {
    return oldDelegate.paperColor != paperColor ||
        oldDelegate.frameColor != frameColor ||
        oldDelegate.frameInset != frameInset ||
        oldDelegate.frameWidth != frameWidth ||
        oldDelegate.cornerRadius != cornerRadius;
  }
}

/// غلاف جاهز لصفحة المصحف.
class MushafPaper extends StatelessWidget {
  const MushafPaper({
    super.key,
    required this.child,
    this.palette,
    this.padding = const EdgeInsets.fromLTRB(26, 24, 26, 24),
  });

  final Widget child;
  final AppPalette? palette;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final tokens = palette ?? Theme.of(context).extension<AppPalette>()!;
    return CustomPaint(
      painter: MushafPaperPainter(
        paperColor: tokens.mushafPaper,
        frameColor: tokens.mushafFrame,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
