import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/arabic_digits.dart';
import '../../../core/utils/date_text.dart';
import '../../prayer/domain/prayer_models.dart';
import '../../prayer/providers/prayer_providers.dart';

/// كارت الهيرو العائم: صف تواريخ (هجري يمين، ميلادي شمال)، الصلاة القادمة
/// ووقتها، العد التنازلي، وخط زمني للصلوات الخمس.
class HeroPrayerCard extends ConsumerWidget {
  const HeroPrayerCard({super.key});

  static const List<PrayerSlot> _slots = <PrayerSlot>[
    PrayerSlot.fajr,
    PrayerSlot.dhuhr,
    PrayerSlot.asr,
    PrayerSlot.maghrib,
    PrayerSlot.isha,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final text = Theme.of(context).textTheme;
    final next = ref.watch(nextPrayerProvider);
    final day = ref.watch(prayerDayProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    // القادمة ممكن تكون فجر بكرة (بعد العشاء)، وساعتها بنقول «بكرة» عشان
    // الرقم ما يبانش كأنه صلاة النهاردة.
    final nextIsToday =
        next != null &&
        next.at.year == now.year &&
        next.at.month == now.month &&
        next.at.day == now.day;

    final heroInk = tokens.heroText;
    final mutedInk = heroInk.withValues(alpha: 0.72);
    final softInk = heroInk.withValues(alpha: 0.82);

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
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // صف التواريخ: الهجري يمين والميلادي شمال.
                    Row(
                      children: <Widget>[
                        Text(
                          DateText.hijri(now),
                          style: text.labelMedium?.copyWith(color: mutedInk),
                        ),
                        const Spacer(),
                        Text(
                          DateText.gregorian(now),
                          style: text.labelMedium?.copyWith(color: mutedInk),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _Hairline(ink: heroInk),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'الصلاة القادمة',
                      style: text.labelMedium?.copyWith(color: mutedInk),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          next?.slot.arabicName ?? '—',
                          style: AppTypography.heroPrayer(color: heroInk),
                        ),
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
                              '${nextIsToday ? '' : 'بكرة · '}'
                              'متبقي ${DateText.remaining(next.remaining).replaceFirst('باقي ', '')}',
                            ),
                      style: text.bodySmall?.copyWith(color: softInk),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _Hairline(ink: heroInk),
                    const SizedBox(height: AppSpacing.sm),
                    // الصلوات الخمسة في سطر واحد بعرض الكارت: الاسم فوق والوقت تحته.
                    Row(
                      children: <Widget>[
                        for (final slot in _slots)
                          Expanded(
                            child: _PrayerColumn(
                              slot: slot,
                              time: day?.timeOf(slot),
                              isNext: nextIsToday && next.slot == slot,
                              ink: heroInk,
                              mutedInk: mutedInk,
                              accent: tokens.sunArcElapsed,
                            ),
                          ),
                      ],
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

/// خط فاصل رفيع جوه الكارت الداكن.
class _Hairline extends StatelessWidget {
  const _Hairline({required this.ink});

  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: ink.withValues(alpha: 0.16));
  }
}

/// عمود صلاة في سطر المواقيت: الاسم فوق والوقت تحته.
///
/// القادمة بلون نحاسي ونص عريض، والباقي هادي.
class _PrayerColumn extends StatelessWidget {
  const _PrayerColumn({
    required this.slot,
    required this.time,
    required this.isNext,
    required this.ink,
    required this.mutedInk,
    required this.accent,
  });

  final PrayerSlot slot;
  final DateTime? time;
  final bool isNext;
  final Color ink;
  final Color mutedInk;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          slot.arabicName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: text.labelMedium?.copyWith(
            color: isNext ? accent : ink.withValues(alpha: 0.9),
            fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          time == null ? '—' : ArabicDigits.format(DateText.time(time!)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(
            color: isNext ? accent : mutedInk,
            fontWeight: isNext ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        const SizedBox(height: 4),
        // نقطة نحاسية تحت الصلاة القادمة.
        SizedBox(
          height: 4,
          child: isNext
              ? Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                )
              : null,
        ),
      ],
    );
  }
}
