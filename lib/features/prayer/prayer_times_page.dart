import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/date_text.dart';
import 'domain/prayer_models.dart';
import 'providers/prayer_providers.dart';

/// تبويب الصلاة. المواقيت الكاملة وإعدادات الحساب والأذان جايين في خطوتهم،
/// والقبلة جاهزة من هنا.
class PrayerTimesPage extends ConsumerWidget {
  const PrayerTimesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final day = ref.watch(prayerDayProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('الصلاة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('مواقيت اليوم', style: text.titleMedium),
                const SizedBox(height: 10),
                if (day == null)
                  Text('جاري حساب المواقيت', style: text.bodySmall)
                else
                  ...<Widget>[
                    for (final slot in PrayerSlot.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: <Widget>[
                            Text(slot.arabicName, style: text.bodyMedium),
                            const Spacer(),
                            Text(
                              DateText.time(day.times[slot]!),
                              style: text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                  ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: palette.card,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              onTap: () => context.push('/prayer/qibla'),
              borderRadius: BorderRadius.circular(22),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: palette.outline),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.explore_outlined, color: palette.gold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('القبلة', style: text.titleSmall),
                          Text(
                            'بوصلة دقيقة باتجاه الكعبة',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_left, color: palette.textMuted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'إعدادات الحساب (الطريقة والمذهب والتعديل اليدوي) وإعدادات الأذان '
            'لكل صلاة جايين في خطوة الصلاة.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}
