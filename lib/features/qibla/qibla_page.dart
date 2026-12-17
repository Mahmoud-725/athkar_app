import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../prayer/providers/prayer_providers.dart';
import 'domain/qibla_state.dart';
import 'painters/qibla_dial_painter.dart';
import 'providers/qibla_providers.dart';

/// شاشة القبلة: بوصلة حساسة + وضع بديل بيوضّح اتجاه الكعبة كخط.
class QiblaPage extends ConsumerStatefulWidget {
  const QiblaPage({super.key});

  @override
  ConsumerState<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends ConsumerState<QiblaPage> {
  bool _mapMode = false;
  bool _wasAligned = false;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final state = ref.watch(qiblaControllerProvider);
    final location = ref.watch(appLocationProvider).value;

    // اهتزاز خفيف أول ما يدخل هامش القبلة.
    ref.listen(qiblaControllerProvider, (previous, next) {
      if (next.aligned && !_wasAligned) {
        HapticFeedback.lightImpact();
      }
      _wasAligned = next.aligned;
    });

    final delta = state.delta;

    return Scaffold(
      appBar: AppBar(
        title: const Text('القبلة'),
        actions: <Widget>[
          IconButton(
            tooltip: _mapMode ? 'البوصلة' : 'خط القبلة',
            onPressed: () => setState(() => _mapMode = !_mapMode),
            icon: Icon(
              _mapMode ? Icons.explore_outlined : Icons.map_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: <Widget>[
              if (location != null && location.isFallback)
                _Notice(
                  icon: Icons.location_off_outlined,
                  text: 'الموقع مش متاح، الاتجاه محسوب من القاهرة',
                  palette: palette,
                  textTheme: text,
                ),
              if (!state.hasSensors)
                _Notice(
                  icon: Icons.sensors_off,
                  text: 'حساسات الاتجاه مش متاحة، فتح البوصلة مش هينفع على الجهاز ده',
                  palette: palette,
                  textTheme: text,
                ),
              if (state.shouldLayFlat)
                _Notice(
                  icon: Icons.screen_rotation_alt,
                  text: 'سطّح الهاتف في إيدك عشان القراءة تبقى أدق',
                  palette: palette,
                  textTheme: text,
                ),
              if (state.lowAccuracy)
                _Notice(
                  icon: Icons.threesixty,
                  text: 'الدقة ضعيفة (فيه معدن قريب؟) حرّك الهاتف على شكل ٨',
                  palette: palette,
                  textTheme: text,
                ),
              Expanded(
                child: Center(
                  child: _mapMode
                      ? _QiblaMapView(
                          state: state,
                          palette: palette,
                          textTheme: text,
                        )
                      : AspectRatio(
                          aspectRatio: 1,
                          child: CustomPaint(
                            painter: QiblaDialPainter(
                              heading: state.trueHeading,
                              qiblaBearing: state.qiblaBearing,
                              aligned: state.aligned,
                              palette: palette,
                              surface: palette.card,
                              textColor: text.bodyLarge?.color ?? Colors.black,
                              alignedColor: palette.qiblaAligned,
                              labelStyle:
                                  text.labelMedium ?? const TextStyle(),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              if (state.aligned)
                Text(
                  'أنت في اتجاه القبلة',
                  style: text.titleMedium?.copyWith(
                    color: palette.qiblaAligned,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else
                Text(
                  delta == null ? 'جاري تحديد الاتجاه' : 'باقي ${delta.abs().round()}°',
                  style: text.titleMedium,
                ),
              const SizedBox(height: 6),
              Text(
                _hintFor(delta, state),
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
              if (state.distanceToMakkahKm != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  'المسافة للكعبة ${state.distanceToMakkahKm!.round()} كم',
                  style: text.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _hintFor(double? delta, QiblaState state) {
    if (delta == null) return 'قرّب الهاتف من الوضع الأفقي واستنى لحظة';
    if (state.aligned) return 'ثبّت الهاتف كده وابدأ صلاتك';
    final side = delta > 0 ? 'يمينك' : 'شمالك';
    return 'لف الهاتف ناحية $side';
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    required this.palette,
    required this.textTheme,
  });

  final IconData icon;
  final String text;
  final AppPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.cardHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: palette.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

/// الوضع البديل: خط من موقع المستخدم للكعبة على دايرة بسيطة، بدون خرائط.
class _QiblaMapView extends StatelessWidget {
  const _QiblaMapView({
    required this.state,
    required this.palette,
    required this.textTheme,
  });

  final QiblaState state;
  final AppPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _QiblaLinePainter(
          bearing: state.qiblaBearing ?? 0,
          palette: palette,
        ),
        child: Align(
          alignment: const Alignment(0, -0.52),
          child: Padding(
            padding: EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('اتجاه الكعبة', style: textTheme.labelMedium),
                Text(
                  '${(state.qiblaBearing ?? 0).round()}° من الشمال',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QiblaLinePainter extends CustomPainter {
  _QiblaLinePainter({required this.bearing, required this.palette});

  final double bearing;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 24;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = palette.outline,
    );

    final rad = bearing * math.pi / 180;
    final tip = Offset(
      center.dx + math.sin(rad) * radius,
      center.dy - math.cos(rad) * radius,
    );

    final line = Paint()
      ..color = palette.gold
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, tip, line);

    // نقطة المستخدم.
    canvas.drawCircle(center, 7, Paint()..color = palette.gold);
    canvas.drawCircle(
      center,
      7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = palette.card,
    );

    // الكعبة في آخر الخط.
    const side = 20.0;
    final kaaba = Rect.fromCenter(center: tip, width: side, height: side);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaaba, const Radius.circular(3)),
      Paint()..color = palette.gold,
    );
    canvas.drawRect(
      Rect.fromLTWH(tip.dx - side / 2, tip.dy - side / 2, side, side * 0.26),
      Paint()..color = const Color(0xFF2A2205),
    );
  }

  @override
  bool shouldRepaint(_QiblaLinePainter oldDelegate) {
    return oldDelegate.bearing != bearing || oldDelegate.palette != palette;
  }
}
