import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_text.dart';
import '../../prayer/domain/prayer_models.dart';
import '../../prayer/providers/prayer_providers.dart';

/// شريط الصلوات الخمس: الصلاة الحالية بتمييز ذهبي.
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
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final day = ref.watch(prayerDayProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final current = day?.currentAt(now);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: Row(
        children: _slots.map((slot) {
          final isCurrent = slot == current;
          final time = day?.timeOf(slot);
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isCurrent ? palette.goldCapsule : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isCurrent ? palette.gold : Colors.transparent,
                ),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    slot.arabicName,
                    style: text.labelMedium?.copyWith(
                      color: isCurrent ? palette.gold : palette.textMuted,
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time == null ? '--' : DateText.time(time),
                    style: text.bodySmall?.copyWith(
                      color: isCurrent
                          ? Theme.of(context).colorScheme.onSurface
                          : palette.textMuted,
                    ),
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
