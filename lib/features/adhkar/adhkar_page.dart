import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_spacing.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/arabic_digits.dart';
import 'domain/adhkar_text_settings.dart';
import 'domain/dhikr.dart';
import 'painters/dots_background_painter.dart';
import 'providers/adhkar_providers.dart';

/// شاشة الأذكار: مجموعات (صباح/مساء/نوم/بعد الصلاة/وضوء)، كارت لكل ذكر
/// بعدّاد، وشريط تقدم للمجموعة. النصوص من assets/adhkar/adhkar.json.
class AdhkarPage extends ConsumerWidget {
  const AdhkarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final period = ref.watch(adhkarPeriodProvider);
    final collectionAsync = ref.watch(adhkarCollectionProvider(period));

    return Scaffold(
      appBar: AppBar(
        title: const Text('الأذكار'),
        actions: <Widget>[
          IconButton(
            tooltip: 'حجم الخط',
            onPressed: () => _showTextSheet(context),
            icon: const Text(
              'أ',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: DotsBackgroundPainter(
                color: palette.gold,
                opacity: 0.07,
              ),
            ),
          ),
          Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _PeriodChips(
                  selected: period,
                  palette: palette,
                  onSelect: (value) =>
                      ref.read(adhkarPeriodProvider.notifier).select(value),
                ),
              ),
              Expanded(
                child: collectionAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (error, _) => _ErrorCard(
                    palette: palette,
                    onRetry: () => ref.invalidate(adhkarDataProvider),
                  ),
                  data: (collection) {
                    if (collection.items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: _EmptyCard(palette: palette),
                      );
                    }
                    return ListView(
                      padding: EdgeInsets.fromLTRB(16, 4, 16, AppLayout.contentBottomPadding(context)),
                      children: <Widget>[
                        _ProgressCard(
                          period: period,
                          palette: palette,
                          onReset: () =>
                              ref.read(dhikrCountsProvider.notifier).resetAll(),
                        ),
                        const SizedBox(height: 12),
                        for (final dhikr in collection.items) ...<Widget>[
                          _DhikrCard(dhikr: dhikr, palette: palette),
                          const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodChips extends StatelessWidget {
  const _PeriodChips({
    required this.selected,
    required this.palette,
    required this.onSelect,
  });

  final AdhkarPeriod selected;
  final AppPalette palette;
  final ValueChanged<AdhkarPeriod> onSelect;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        // حشوة جوه السكرول بدل حشوة براه، فالشرايط بتفضل تتحرك لحافة
        // الشاشة وآخر شريط مش بيتقص عند الحافة.
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: AdhkarPeriod.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final period = AdhkarPeriod.values[index];
          final active = period == selected;
          return GestureDetector(
            onTap: () => onSelect(period),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? palette.goldCapsule : palette.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: active ? palette.gold : palette.outline,
                ),
              ),
              child: Text(
                period.arabicTitle,
                style: text.labelLarge?.copyWith(
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProgressCard extends ConsumerWidget {
  const _ProgressCard({
    required this.period,
    required this.palette,
    required this.onReset,
  });

  final AdhkarPeriod period;
  final AppPalette palette;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final progress = ref.watch(adhkarProgressProvider(period));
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
              Text(
                '${ArabicDigits.format('${progress.done}')} من '
                '${ArabicDigits.format('${progress.total}')}',
                style: text.titleMedium,
              ),
              const Spacer(),
              if (progress.done > 0)
                TextButton(
                  onPressed: onReset,
                  child: const Text('ابدأ من جديد'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.ratio,
              minHeight: 8,
              backgroundColor: palette.outline,
              valueColor: AlwaysStoppedAnimation<Color>(palette.gold),
            ),
          ),
        ],
      ),
    );
  }
}

class _DhikrCard extends ConsumerWidget {
  const _DhikrCard({required this.dhikr, required this.palette});

  final Dhikr dhikr;
  final AppPalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final type = ref.watch(adhkarTextSettingsProvider);
    final count = ref.watch(dhikrCountsProvider)[dhikr.id] ?? 0;
    final finished = count >= dhikr.repeat;
    final notifier = ref.read(dhikrCountsProvider.notifier);

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        // كل ضغطة على الكارت بتزوّد العدّاد واحد لحد ما يوصل للعدد.
        onTap: finished
            ? null
            : () {
                final wasFinished = count >= dhikr.repeat;
                notifier.increment(dhikr.id, dhikr.repeat);
                if (!wasFinished && count + 1 >= dhikr.repeat) {
                  // اهتزاز خفيف لما العدّاد يكمل.
                  HapticFeedback.mediumImpact();
                }
              },
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: finished ? palette.gold : palette.outline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Text(
                dhikr.text,
                style: text.bodyLarge?.copyWith(
                  fontFamily: AppTypography.adhkar,
                  fontSize: type.fontSize,
                  fontWeight: type.fontWeight,
                  height: 2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              // تحت النص: الدايرة على اليمين وأيقونة الإعادة على الشمال.
              Row(
                children: <Widget>[
                  DhikrCounterCircle(
                    count: count,
                    repeat: dhikr.repeat,
                    palette: palette,
                    size: 56,
                  ),
                  const Spacer(),
                  Opacity(
                    opacity: 0.45,
                    child: IconButton(
                      tooltip: 'إعادة',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => notifier.reset(dhikr.id),
                      icon: Icon(
                        Icons.refresh,
                        size: 19,
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// عدّاد الذكر: دايرة فيها الحالي/العدد، وبتتحول لدايرة فيها ✓ لما يكتمل.
class DhikrCounterCircle extends StatelessWidget {
  const DhikrCounterCircle({
    super.key,
    required this.count,
    required this.repeat,
    required this.palette,
    this.size = 46,
  });

  final int count;
  final int repeat;
  final AppPalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final finished = count >= repeat;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: finished
            ? palette.gold.withValues(alpha: 0.16)
            : palette.goldCapsule,
        border: Border.all(
          color: finished ? palette.gold : palette.outline,
          width: finished ? 1.4 : 1,
        ),
      ),
      child: finished
          ? Icon(Icons.check, size: size * 0.5, color: palette.gold)
          // الرقم ممكن يوصل ٣ خانات (37/100)، فالدايرة الصغيرة كانت بتكسّر
          // السطر ويروح جزء من الرقم برّه الدايرة. FittedBox بيصغّر النص
          // بدل ما يلتف، وسطر واحد مضمون.
          : Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.14),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${ArabicDigits.format('$count')}/'
                  '${ArabicDigits.format('$repeat')}',
                  maxLines: 1,
                  softWrap: false,
                  style: text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
    );
  }
}


class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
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
          Text('مفيش أذكار في المجموعة دي', style: text.titleSmall),
          const SizedBox(height: 6),
          Text('الملف اتقرا بس مفيش عناصر مكتملة.', style: text.bodySmall),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.palette, required this.onRetry});

  final AppPalette palette;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('تعذّر تحميل الأذكار', style: text.titleSmall),
            const SizedBox(height: 6),
            Text('جرّب تاني.', style: text.bodySmall),
            const SizedBox(height: 10),
            TextButton(onPressed: onRetry, child: const Text('إعادة المحاولة')),
          ],
        ),
      ),
    );
  }
}

/// ورقة التحكم في حجم وسُمك خط الذكر.
Future<void> _showTextSheet(BuildContext context) {
  final palette = Theme.of(context).extension<AppPalette>()!;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: palette.card,
    builder: (_) => const _AdhkarTextSheet(),
  );
}

class _AdhkarTextSheet extends ConsumerWidget {
  const _AdhkarTextSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final type = ref.watch(adhkarTextSettingsProvider);
    final notifier = ref.read(adhkarTextSettingsProvider.notifier);

    Widget chip({required String label, required bool active, required VoidCallback onTap}) {
      return ChoiceChip(
        label: Text(label),
        selected: active,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        labelStyle: text.labelLarge?.copyWith(
          color: active ? palette.gold : palette.textMuted,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        ),
        selectedColor: palette.gold.withValues(alpha: 0.14),
        backgroundColor: palette.cardHigh,
        side: BorderSide(color: active ? palette.gold : palette.outline),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, AppLayout.contentBottomPadding(context)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('حجم خط الأذكار', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'بيتطبق على نص الذكر في كل المجموعات.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: <Widget>[
              for (final size in AdhkarTextSize.values)
                chip(
                  label: size.arabicTitle,
                  active: type.size == size,
                  onTap: () => notifier.setSize(size),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('سُمك الخط', style: text.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: <Widget>[
              chip(
                label: 'عادي',
                active: !type.bold,
                onTap: () => notifier.setBold(false),
              ),
              chip(
                label: 'عريض',
                active: type.bold,
                onTap: () => notifier.setBold(true),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: palette.cardHigh,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.outline),
            ),
            child: Text(
              'سبحان الله وبحمده، سبحان الله العظيم.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTypography.adhkar,
                fontSize: type.fontSize,
                fontWeight: type.fontWeight,
                height: 2,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
