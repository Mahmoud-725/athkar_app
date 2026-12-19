import 'package:adhan/adhan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_spacing.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/date_text.dart';
import 'domain/prayer_models.dart';
import 'providers/prayer_providers.dart';

/// شاشة الصلاة: مواقيت اليوم كاملة، الصلاة القادمة والعد التنازلي،
/// وإعدادات الحساب (الطريقة والمذهب والتعديل اليدوي).
class PrayerTimesPage extends ConsumerWidget {
  const PrayerTimesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final day = ref.watch(prayerDayProvider);
    final location = ref.watch(appLocationProvider).value;
    final settings = ref.watch(calculationSettingsProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('الصلاة'),
        actions: <Widget>[
          IconButton(
            tooltip: 'الأذان',
            onPressed: () => context.push('/prayer/adhan'),
            icon: const Icon(Icons.notifications_active_outlined),
          ),
          IconButton(
            tooltip: 'إعدادات الحساب',
            onPressed: () => _showSettings(context, ref),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, AppLayout.contentBottomPadding(context)),
        children: <Widget>[
          _DateHeader(day: day, location: location, palette: palette),
          const SizedBox(height: 12),
          if (day == null)
            _Placeholder(text: 'جاري حساب المواقيت', palette: palette)
          else ...<Widget>[
            // الشاشة دي بتعرض النهاردة بس، فالقادمة هنا من مواقيت النهاردة.
            _NextPrayerCard(next: day.nextFrom(now), palette: palette),
            const SizedBox(height: 12),
            _TimesCard(
              day: day,
              now: now,
              palette: palette,
              settings: settings,
            ),
            const SizedBox(height: 12),
            _QiblaTile(palette: palette),
            const SizedBox(height: 12),
            Text(
              'إعدادات الأذان لكل صلاة جاية في خطوة الأذكار والإشعارات.',
              style: text.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showSettings(BuildContext context, WidgetRef ref) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const _CalculationSheet(),
    );
  }
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({
    required this.day,
    required this.location,
    required this.palette,
  });

  final PrayerDay? day;
  final AppLocation? location;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final date = day?.date ?? DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(DateText.hijri(date), style: text.titleMedium),
        Text(DateText.gregorian(date), style: text.bodySmall),
        if (location?.isFallback ?? false) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            'المواقيت محسوبة على القاهرة (الموقع مش متاح)',
            style: text.bodySmall?.copyWith(color: palette.gold),
          ),
        ],
      ],
    );
  }
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({required this.next, required this.palette});

  final NextPrayerInfo? next;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (next == null) {
      return _Placeholder(text: 'خلصت صلوات النهاردة', palette: palette);
    }
    return Container(
      padding: const EdgeInsets.all(18),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(Radius.circular(999)),
                  color: palette.goldCapsule,
                ),
                child: Text(
                  next!.slot.arabicName,
                  style: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              Text(DateText.time(next!.at), style: text.displaySmall),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            DateText.remaining(next!.remaining),
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _TimesCard extends StatelessWidget {
  const _TimesCard({
    required this.day,
    required this.now,
    required this.palette,
    required this.settings,
  });

  final PrayerDay day;
  final DateTime now;
  final AppPalette palette;
  final CalculationSettings settings;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = day.currentAt(now);
    final next = day.nextFrom(now)?.slot;

    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        children: <Widget>[
          for (final slot in PrayerSlot.values)
            _TimeRow(
              slot: slot,
              time: day.timeOf(slot),
              isCurrent: slot == current,
              isNext: slot == next,
              adjustment: settings.adjustmentFor(slot),
              palette: palette,
              textTheme: text,
            ),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.slot,
    required this.time,
    required this.isCurrent,
    required this.isNext,
    required this.adjustment,
    required this.palette,
    required this.textTheme,
  });

  final PrayerSlot slot;
  final DateTime? time;
  final bool isCurrent;
  final bool isNext;
  final int adjustment;
  final AppPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final highlighted = isCurrent || isNext;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: isCurrent ? palette.goldCapsule : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: isNext
            ? Border.all(color: palette.gold, width: 1.2)
            : null,
      ),
      child: Row(
        children: <Widget>[
          Text(
            slot.arabicName,
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: highlighted ? FontWeight.w600 : FontWeight.w400,
              color: isCurrent ? palette.gold : null,
            ),
          ),
          if (adjustment != 0) ...<Widget>[
            const SizedBox(width: 6),
            Text(
              '${adjustment > 0 ? '+' : ''}$adjustment',
              style: textTheme.labelSmall?.copyWith(color: palette.textMuted),
            ),
          ],
          const Spacer(),
          if (!slot.isPrayer)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(Icons.wb_twilight, size: 16, color: palette.textMuted),
            ),
          Text(
            time == null ? '--' : DateText.time(time!),
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: highlighted ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaTile extends StatelessWidget {
  const _QiblaTile({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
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
                    Text('بوصلة دقيقة باتجاه الكعبة', style: text.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: palette.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.text, required this.palette});

  final String text;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

/// شيت إعدادات الحساب: الطريقة، المذهب، والتعديل اليدوي لكل صلاة.
class _CalculationSheet extends ConsumerWidget {
  const _CalculationSheet();

  static const Map<CalculationMethod, String> _methods =
      <CalculationMethod, String>{
        CalculationMethod.egyptian: 'الهيئة المصرية العامة للمساحة',
        CalculationMethod.umm_al_qura: 'أم القرى (مكة المكرمة)',
        CalculationMethod.muslim_world_league: 'رابطة العالم الإسلامي',
        CalculationMethod.karachi: 'جامعة العلوم الإسلامية - كراتشي',
        CalculationMethod.north_america: 'ISNA - أمريكا الشمالية',
        CalculationMethod.dubai: 'دبي',
        CalculationMethod.kuwait: 'الكويت',
        CalculationMethod.qatar: 'قطر',
        CalculationMethod.turkey: 'تركيا (ديانت)',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(calculationSettingsProvider);
    final notifier = ref.read(calculationSettingsProvider.notifier);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(16, 0, 16, AppLayout.contentBottomPadding(context)),
          children: <Widget>[
            Text('إعدادات الحساب', style: text.titleMedium),
            const SizedBox(height: 12),
            Text('طريقة الحساب', style: text.labelLarge),
            const SizedBox(height: 6),
            DropdownButtonFormField<CalculationMethod>(
              initialValue: settings.method,
              isExpanded: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: <DropdownMenuItem<CalculationMethod>>[
                for (final entry in _methods.entries)
                  DropdownMenuItem<CalculationMethod>(
                    value: entry.key,
                    child: Text(entry.value, style: text.bodyMedium),
                  ),
              ],
              onChanged: (value) {
                if (value != null) notifier.setMethod(value);
              },
            ),
            const SizedBox(height: 16),
            Text('المذهب (وقت العصر)', style: text.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<Madhab>(
              segments: const <ButtonSegment<Madhab>>[
                ButtonSegment<Madhab>(value: Madhab.shafi, label: Text('شافعي')),
                ButtonSegment<Madhab>(value: Madhab.hanafi, label: Text('حنفي')),
              ],
              selected: <Madhab>{settings.madhab},
              onSelectionChanged: (selection) =>
                  notifier.setMadhab(selection.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Text('تعديل يدوي بالدقايق', style: text.labelLarge),
                const Spacer(),
                if (settings.hasAdjustments)
                  TextButton(
                    onPressed: notifier.resetAdjustments,
                    child: const Text('تصفير'),
                  ),
              ],
            ),
            for (final slot in PrayerSlot.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: <Widget>[
                    Text(slot.arabicName, style: text.bodyMedium),
                    const Spacer(),
                    IconButton(
                      onPressed: () => notifier.setAdjustment(
                        slot,
                        settings.adjustmentFor(slot) - 1,
                      ),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${settings.adjustmentFor(slot)}',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(
                          color: settings.adjustmentFor(slot) == 0
                              ? palette.textMuted
                              : null,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => notifier.setAdjustment(
                        slot,
                        settings.adjustmentFor(slot) + 1,
                      ),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
