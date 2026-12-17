import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_text.dart';
import '../../prayer/domain/prayer_models.dart';
import '../../prayer/providers/prayer_providers.dart';

/// كارت الصلاة القادمة: الاسم والوقت والعد التنازلي، وشريط بيوضّح فين إحنا
/// بين الصلاة اللي فاتت واللي جاية.
class NextPrayerCard extends ConsumerWidget {
  const NextPrayerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final next = ref.watch(nextPrayerProvider);
    final day = ref.watch(prayerDayProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();

    if (next == null) {
      return _Shell(
        palette: palette,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('الصلاة القادمة', style: text.titleMedium),
            const SizedBox(height: 10),
            Text('جاري حساب المواقيت', style: text.bodyMedium),
          ],
        ),
      );
    }

    final previousTime = next.current == null
        ? day?.timeOf(PrayerSlot.fajr)
        : day?.timeOf(next.current!);
    final total = previousTime == null
        ? 0.0
        : next.at.difference(previousTime).inSeconds.toDouble();
    final elapsed = previousTime == null
        ? 0.0
        : now.difference(previousTime).inSeconds.toDouble();
    final progress = total <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 1.0);

    return _Shell(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('الصلاة القادمة', style: text.titleMedium),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: palette.goldCapsule,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(next.slot.arabicName, style: text.labelMedium),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(DateText.time(next.at), style: text.displaySmall),
          const SizedBox(height: 6),
          Text(DateText.remaining(next.remaining), style: text.bodySmall),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: palette.cardHigh,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({required this.palette, required this.child});

  final AppPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: child,
    );
  }
}
