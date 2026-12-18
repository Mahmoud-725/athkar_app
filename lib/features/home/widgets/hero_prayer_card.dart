import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/arabic_digits.dart';
import '../../../core/utils/date_text.dart';
import '../../prayer/domain/prayer_models.dart';
import '../../prayer/providers/prayer_providers.dart';
import '../painters/sun_arc_painter.dart';

/// كارت الهيرو العائم: الصلاة القادمة، وقتها، العد التنازلي، وقوس الشمس
/// بين الظهر والمغرب.
class HeroPrayerCard extends ConsumerWidget {
  const HeroPrayerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final text = Theme.of(context).textTheme;
    final next = ref.watch(nextPrayerProvider);
    final day = ref.watch(prayerDayProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();

    final dhuhr = day?.timeOf(PrayerSlot.dhuhr);
    final maghrib = day?.timeOf(PrayerSlot.maghrib);

    // التقدم = (الآن − الظهر) ÷ (المغرب − الظهر)
    double sunProgress = 0;
    if (dhuhr != null && maghrib != null) {
      final total = maghrib.difference(dhuhr).inSeconds;
      if (total > 0) {
        sunProgress =
            (now.difference(dhuhr).inSeconds / total).clamp(0.0, 1.0).toDouble();
      }
    }

    final heroInk = tokens.heroText;
    final mutedInk = heroInk.withValues(alpha: 0.75);
    final softInk = heroInk.withValues(alpha: 0.8);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.heroCard),
          gradient: tokens.heroGradient,
          boxShadow: tokens.shadowLifted,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.heroCard),
          child: Stack(
            children: <Widget>[
              // توهج ذهبي خافت في الزاوية العلوية.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: tokens.heroGlow),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'الصلاة القادمة',
                      style: text.labelMedium?.copyWith(color: mutedInk),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            next?.slot.arabicName ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.heroPrayer(color: heroInk),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const Spacer(),
                        Text(
                          next == null
                              ? ''
                              : ArabicDigits.format(DateText.time(next.at)),
                          style: AppTypography.heroTime(color: heroInk),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      next == null
                          ? 'جاري حساب المواقيت'
                          : ArabicDigits.format(
                              'متبقي ${DateText.remaining(next.remaining).replaceFirst('باقي ', '')}',
                            ),
                      style: text.bodySmall?.copyWith(color: softInk),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Semantics(
                      label: 'مسار الشمس بين الظهر والمغرب',
                      child: SizedBox(
                        height: 62,
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: SunArcPainter(
                            progress: sunProgress,
                            arcColor: heroInk.withValues(alpha: 0.28),
                            elapsedColor: tokens.sunArcElapsed,
                            sunColor: tokens.sunDot,
                            horizonColor: heroInk.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxs),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          // الظهر يمين (بداية القوس) والمغرب شمال (نهايته).
                          Text(
                            dhuhr == null
                                ? '—'
                                : ArabicDigits.format(DateText.time(dhuhr)),
                            style: text.labelSmall?.copyWith(color: mutedInk),
                          ),
                          Text(
                            maghrib == null
                                ? '—'
                                : ArabicDigits.format(DateText.time(maghrib)),
                            style: text.labelSmall?.copyWith(color: mutedInk),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
