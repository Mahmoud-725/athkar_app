import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_tokens.dart';

/// سؤال تأكيد قبل حذف أي خطة.
Future<bool> confirmDeletePlan(
  BuildContext context, {
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('حذف الخطة؟'),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('حذف'),
        ),
      ],
    ),
  );
  return result == true;
}

/// سهم الرجوع: بيرجع شاشة لو فيه شاشة قبلها، وإلا بيرجع للرئيسية زي __back في رفيق.
class PlanBackButton extends StatelessWidget {
  const PlanBackButton({super.key, this.fallbackLocation = '/home'});

  final String fallbackLocation;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'رجوع',
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallbackLocation);
        }
      },
    );
  }
}

/// كارت أبيض بحواف مدوّرة زي بوكسات رفيق.
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppRadius.listCard),
        boxShadow: tokens.shadowSoft,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.listCard),
      child: card,
    );
  }
}

/// عنوان قسم صغير فوق مجموعة كروت.
class PlanSectionTitle extends StatelessWidget {
  const PlanSectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(
        children: <Widget>[
          Text(
            text,
            style: textTheme.titleSmall?.copyWith(
              color: palette.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// سطر «اسم / قيمة» في ملخص الخطة.
class PlanDetailRow extends StatelessWidget {
  const PlanDetailRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: text.bodySmall?.copyWith(color: palette.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط تقدّم رفيع.
class PlanProgressBar extends StatelessWidget {
  const PlanProgressBar({super.key, required this.value, this.height = 6});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: palette.outline,
        valueColor: AlwaysStoppedAnimation<Color>(palette.gold),
      ),
    );
  }
}

/// حالة خلية اليوم في شبكة الأيام.
enum DayCellState { done, missed, today, off, future }

/// خلية يوم في شبكة أسابيع الخطة.
class PlanDayCell extends StatelessWidget {
  const PlanDayCell({
    super.key,
    required this.label,
    required this.day,
    required this.state,
    this.isToday = false,
  });

  final String label;
  final String day;
  final DayCellState state;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Color background;
    Color foreground;
    Border? border;
    switch (state) {
      case DayCellState.done:
        background = palette.qiblaAligned.withValues(alpha: 0.22);
        foreground = scheme.onSurface;
      case DayCellState.missed:
        background = palette.gold.withValues(alpha: 0.20);
        foreground = scheme.onSurface;
      case DayCellState.today:
        background = palette.cardHigh;
        foreground = scheme.onSurface;
      case DayCellState.off:
        background = palette.outline.withValues(alpha: 0.5);
        foreground = palette.textMuted;
      case DayCellState.future:
        background = palette.cardHigh;
        foreground = palette.textMuted;
    }

    if (isToday) {
      border = Border.all(color: palette.gold, width: 1.5);
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: border,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: text.labelSmall?.copyWith(
              color: foreground.withValues(alpha: 0.75),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            day,
            style: text.bodyMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// نص كبير لنطاق الورد.
class PlanRangeText extends StatelessWidget {
  const PlanRangeText(this.text, {super.key, this.compact = false});

  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleMedium?.copyWith(
        fontSize: compact ? 16 : 19,
        height: 1.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
