import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/arabic_digits.dart';
import '../../adhkar/domain/dhikr.dart';
import '../../adhkar/providers/adhkar_providers.dart';

/// كارتين جنب بعض في الرئيسية: أذكار الصباح وأذكار المساء.
///
/// كل كارت فيه أيقونة القسم، وعدد الأذكار الكلي، وعدد اللي خلصه منها.
class AdhkarPairCards extends ConsumerWidget {
  const AdhkarPairCards({super.key, this.onOpen});

  /// بيتنادى لما يتضغط كارت، والفترة بتتمرر عشان الشاشة تفتح عليها.
  final void Function(AdhkarPeriod period)? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      // IntrinsicHeight عشان الكارتين يبقوا بنفس الطول من غير ارتفاع لا نهائي.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: _AdhkarCard(
                period: AdhkarPeriod.morning,
                icon: Icons.wb_sunny_outlined,
                palette: palette,
                onTap: () => _open(ref, AdhkarPeriod.morning),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _AdhkarCard(
                period: AdhkarPeriod.evening,
                icon: Icons.nightlight_outlined,
                palette: palette,
                onTap: () => _open(ref, AdhkarPeriod.evening),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _open(WidgetRef ref, AdhkarPeriod period) {
    ref.read(adhkarPeriodProvider.notifier).select(period);
    onOpen?.call(period);
  }
}

class _AdhkarCard extends ConsumerWidget {
  const _AdhkarCard({
    required this.period,
    required this.icon,
    required this.palette,
    required this.onTap,
  });

  final AdhkarPeriod period;
  final IconData icon;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final progress = ref.watch(adhkarProgressProvider(period));
    final complete = progress.total > 0 && progress.done >= progress.total;

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(AppRadius.listCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.listCard),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.listCard),
            border: Border.all(
              color: complete ? palette.gold : palette.outline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.goldCapsule,
                    ),
                    child: Icon(icon, size: 17, color: palette.gold),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'أذكار ${period.arabicTitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                complete
                    ? 'تم بحمد الله'
                    : '${ArabicDigits.format('${progress.done}')} من '
                          '${ArabicDigits.format('${progress.total}')}',
                style: text.bodyMedium?.copyWith(
                  color: complete ? palette.gold : palette.textMuted,
                  fontWeight: complete ? FontWeight.w700 : null,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress.ratio,
                  minHeight: 5,
                  backgroundColor: palette.cardHigh,
                  valueColor: AlwaysStoppedAnimation<Color>(palette.gold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
