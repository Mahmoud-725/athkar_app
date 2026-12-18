import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/date_text.dart';
import '../prayer/domain/prayer_models.dart';
import '../prayer/providers/prayer_providers.dart';
import 'domain/adhan_settings.dart';
import 'providers/adhan_providers.dart';

/// إعدادات الأذان: لكل صلاة وضع (أذان بصوت / صامت / مقفول)، اهتزاز،
/// وتذكير قبل الأذان بدقايق.
class AdhanSettingsPage extends ConsumerWidget {
  const AdhanSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(adhanSettingsProvider);
    final day = ref.watch(prayerDayProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('الأذان')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          Text(
            'إشعار لكل صلاة في وقتها. الصوت من تسجيل بترخيص CC0 (التفاصيل في "عن التطبيق").',
            style: text.bodySmall,
          ),
          const SizedBox(height: 12),
          for (final slot in AdhanSettings.prayers) ...<Widget>[
            _PrayerAlertCard(
              slot: slot,
              time: day?.timeOf(slot),
              alert: settings.alertFor(slot),
              palette: palette,
              onChanged: (alert) async {
                final ok = await ref
                    .read(adhanSettingsProvider.notifier)
                    .update(slot, alert);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('محتاج إذن الإشعارات عشان الأذان يشتغل.'),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'لو إذن المنبهات الدقيقة مرفوض، الإشعار ممكن يتأخر دقايق قليلة عن وقت الصلاة.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
    );
  }
}

class _PrayerAlertCard extends StatelessWidget {
  const _PrayerAlertCard({
    required this.slot,
    required this.time,
    required this.alert,
    required this.palette,
    required this.onChanged,
  });

  final PrayerSlot slot;
  final DateTime? time;
  final PrayerAlert alert;
  final AppPalette palette;
  final ValueChanged<PrayerAlert> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final enabled = alert.mode != AdhanMode.off;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(slot.arabicName, style: text.titleSmall),
              const SizedBox(width: 8),
              if (time != null)
                Text(
                  DateText.time(time!),
                  style: text.labelMedium?.copyWith(color: palette.textMuted),
                ),
              const Spacer(),
              Switch(
                value: enabled,
                onChanged: (value) => onChanged(
                  alert.copyWith(
                    mode: value ? AdhanMode.sound : AdhanMode.off,
                  ),
                ),
              ),
            ],
          ),
          if (enabled) ...<Widget>[
            const SizedBox(height: 4),
            SegmentedButton<AdhanMode>(
              segments: const <ButtonSegment<AdhanMode>>[
                ButtonSegment<AdhanMode>(
                  value: AdhanMode.sound,
                  label: Text('بصوت'),
                ),
                ButtonSegment<AdhanMode>(
                  value: AdhanMode.silent,
                  label: Text('صامت'),
                ),
              ],
              selected: <AdhanMode>{
                alert.mode == AdhanMode.off ? AdhanMode.sound : alert.mode,
              },
              onSelectionChanged: (value) =>
                  onChanged(alert.copyWith(mode: value.first)),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Text('اهتزاز', style: text.bodySmall),
                const Spacer(),
                Switch(
                  value: alert.vibrate,
                  onChanged: (value) =>
                      onChanged(alert.copyWith(vibrate: value)),
                ),
              ],
            ),
            Row(
              children: <Widget>[
                Text('تذكير قبل الأذان', style: text.bodySmall),
                const Spacer(),
                DropdownButton<int>(
                  value: alert.preMinutes,
                  underline: const SizedBox.shrink(),
                  items: const <DropdownMenuItem<int>>[
                    DropdownMenuItem<int>(value: 0, child: Text('مفيش')),
                    DropdownMenuItem<int>(value: 5, child: Text('5 دقايق')),
                    DropdownMenuItem<int>(value: 10, child: Text('10 دقايق')),
                    DropdownMenuItem<int>(value: 15, child: Text('15 دقيقة')),
                    DropdownMenuItem<int>(value: 30, child: Text('30 دقيقة')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      onChanged(alert.copyWith(preMinutes: value));
                    }
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
