import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/arabic_digits.dart';
import '../../../core/utils/date_text.dart';
import '../../prayer/domain/prayer_models.dart';
import '../../prayer/providers/prayer_providers.dart';

/// شريط المواقيت بدون مربعات: خمسة أعمدة (اسم + وقت).
/// الصلوات الفائتة بشفافية 45%، والقادمة وقتها نحاسي وتحته نقطة نحاسية 4px.
class PrayerStrip extends ConsumerWidget {
  const PrayerStrip({super.key});

  static const List<PrayerSlot> _slots = <PrayerSlot>[
    PrayerSlot.fajr,
    PrayerSlot.dhuhr,
    PrayerSlot.asr,
    PrayerSlot.maghrib,
    PrayerSlot.isha,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final text = Theme.of(context).textTheme;
    final day = ref.watch(prayerDayProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final next = ref.watch(nextPrayerProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: _slots.map((slot) {
          final time = day?.timeOf(slot);
          final isNext = next?.slot == slot;
          final isPast = time != null && time.isBefore(now) && !isNext;
          final opacity = isPast ? 0.45 : 1.0;

          return Expanded(
            child: Opacity(
              opacity: opacity,
              child: Column(
                children: <Widget>[
                  Text(
                    slot.arabicName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium?.copyWith(
                      color: isNext ? tokens.brass : scheme.onSurfaceVariant,
                      fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    time == null
                        ? '—'
                        : ArabicDigits.format(DateText.time(time)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: isNext ? tokens.brass : scheme.onSurface,
                      fontWeight: isNext ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  // النقطة النحاسية تحت الصلاة القادمة (مش اللون لوحده).
                  SizedBox(
                    height: 4,
                    child: isNext
                        ? Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: tokens.brass,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
