import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:go_router/go_router.dart';
import '../../core/theme/app_spacing.dart';

import '../../core/providers/clock_providers.dart';
import '../../core/theme/app_palette.dart';
import 'domain/memorization_models.dart';
import 'providers/memorization_providers.dart';
import 'providers/review_providers.dart';

/// تبويب حفظي: خطة الحفظ الحالية، تسجيل صفحات النهاردة، وسجل آخر الأيام.
class MemorizationPage extends ConsumerWidget {
  const MemorizationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final state = ref.watch(memorizationProvider);
    final plan = state.plan;
    // اليوم بيتتابع من todayProvider، فلما اليوم يتغير الشاشة بتتحدث لوحدها.
    final today = ref.watch(todayProvider).value ?? DateTime.now();
    final notifier = ref.read(memorizationProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('حفظي')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, AppLayout.contentBottomPadding(context)),
        children: <Widget>[
          _PlanCard(state: state, palette: palette),
          const SizedBox(height: 12),
          _TodayCard(
            state: state,
            today: today,
            palette: palette,
            onAdd: notifier.markPageToday,
            onUndo: notifier.undoToday,
          ),
          const SizedBox(height: 12),
          _PlanModeCard(
            plan: plan,
            palette: palette,
            onNewPlan: () => _showPlanSheet(context, ref),
          ),
          const SizedBox(height: 12),
          _DailyTargetCard(
            plan: plan,
            palette: palette,
            onChange: notifier.setDailyTarget,
          ),
          const SizedBox(height: 12),
          _ReviewCard(palette: palette),
          const SizedBox(height: 12),
          const _ReminderCard(),
          const SizedBox(height: 12),
          _HistoryCard(state: state, today: today, palette: palette),
          const SizedBox(height: 12),
          Text(
            'المراجعة والاختبار وإشعار الورد بييجوا بعد ما تتحدد طريقة تقسيم الخطة.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.state, required this.palette});

  final MemorizationState state;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final plan = state.plan;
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
              Text('خطة الحفظ', style: text.titleMedium),
              const Spacer(),
              Text(
                '${plan.pagesMemorized} / $kTotalMushafPages',
                textDirection: TextDirection.ltr,
                style: text.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: plan.ratio,
              minHeight: 8,
              backgroundColor: palette.outline,
              valueColor: AlwaysStoppedAnimation<Color>(palette.gold),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _Stat(
                label: 'الصفحة الحالية',
                value: plan.started ? '${plan.currentPage}' : '—',
                palette: palette,
              ),
              _Stat(
                label: 'الباقي',
                value: '${plan.pagesRemaining}',
                palette: palette,
              ),
              _Stat(
                label: 'أيام متبقية',
                value: plan.daysToFinish?.toString() ?? '—',
                palette: palette,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.palette,
  });

  final String label;
  final String value;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: text.titleMedium,
          ),
          Text(
            label,
            style: text.labelSmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.state,
    required this.today,
    required this.palette,
    required this.onAdd,
    required this.onUndo,
  });

  final MemorizationState state;
  final DateTime today;
  final AppPalette palette;
  final VoidCallback onAdd;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final today = state.todayPagesAt(this.today);
    final target = state.plan.dailyTarget;
    final done = today >= target;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: done ? palette.gold : palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('النهاردة', style: text.titleSmall),
          const SizedBox(height: 6),
          Text(
            today >= target
                ? 'خلصت ورد النهاردة ($today صفحة)'
                : '$today من $target صفحة',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('حفظت صفحة'),
                ),
              ),
              const SizedBox(width: 8),
              if (today > 0)
                OutlinedButton(
                  onPressed: onUndo,
                  child: const Text('تراجع'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyTargetCard extends StatelessWidget {
  const _DailyTargetCard({
    required this.plan,
    required this.palette,
    required this.onChange,
  });

  final MemorizationPlan plan;
  final AppPalette palette;
  final ValueChanged<int> onChange;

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
          Text('الهدف اليومي', style: text.titleSmall),
          const SizedBox(height: 4),
          Text('${plan.dailyTarget} صفحة في اليوم', style: text.bodyMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: <Widget>[
              for (final value in <int>[1, 2, 5, 10])
                ChoiceChip(
                  label: Text('$value'),
                  selected: plan.dailyTarget == value,
                  onSelected: (_) => onChange(value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.state,
    required this.today,
    required this.palette,
  });

  final MemorizationState state;
  final DateTime today;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final days = <DateTime>[
      for (var i = 0; i < 7; i++) today.subtract(Duration(days: i)),
    ];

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
              Text('آخر ٧ أيام', style: text.titleSmall),
              const Spacer(),
              Text(
                '${state.streakDaysAt(today)} يوم متتابع',
                style: text.labelSmall?.copyWith(color: palette.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              for (final day in days.reversed)
                Expanded(
                  child: Column(
                    children: <Widget>[
                      Container(
                        height: 34,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: (state.pagesOn(day) > 0)
                              ? palette.goldCapsule
                              : palette.cardHigh,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: palette.outline),
                        ),
                        child: Center(
                          child: Text(
                            '${state.pagesOn(day)}',
                            textDirection: TextDirection.ltr,
                            style: text.labelSmall,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _weekday(day),
                        style: text.labelSmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _weekday(DateTime day) {
    const names = <String>['ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س'];
    return names[day.weekday % 7];
  }
}

/// كارت نوع الخطة + إنشاء خطة جديدة.
class _PlanModeCard extends StatelessWidget {
  const _PlanModeCard({
    required this.plan,
    required this.palette,
    required this.onNewPlan,
  });

  final MemorizationPlan plan;
  final AppPalette palette;
  final VoidCallback onNewPlan;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final required = plan.requiredDailyTarget;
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
          Text(
            plan.mode == PlanMode.free ? 'تقدّم حر' : 'خطة بموعد',
            style: text.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            plan.mode == PlanMode.free
                ? 'هدف يومي من غير تاريخ نهاية، والتطبيق بيحسب المتوقع للختمة.'
                : 'من صفحة ${plan.startPage} لصفحة ${plan.endPage}'
                      '${plan.targetDate == null ? '' : ' — تاريخ النهاية ${plan.targetDate!.year}/${plan.targetDate!.month}/${plan.targetDate!.day}'}'
                      '${required == null ? '' : '\nمحتاج $required صفحة في اليوم'}',
            style: text.bodySmall,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onNewPlan,
            icon: const Icon(Icons.edit_calendar_outlined, size: 18),
            label: const Text('خطة جديدة'),
          ),
        ],
      ),
    );
  }
}

/// كارت تذكير الورد اليومي.
class _ReminderCard extends ConsumerWidget {
  const _ReminderCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final reminder = ref.watch(reminderProvider);
    final notifier = ref.read(reminderProvider.notifier);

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
              Text('تذكير الورد', style: text.titleSmall),
              const Spacer(),
              Switch(
                value: reminder.enabled,
                onChanged: (value) async {
                  final ok = await notifier.setEnabled(value);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'محتاج إذن الإشعارات عشان أقدر أفكّرك.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Text('الوقت: ${reminder.timeLabel}', style: text.bodyMedium),
              const Spacer(),
              TextButton(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: reminder.hour,
                      minute: reminder.minute,
                    ),
                  );
                  if (picked != null) {
                    await notifier.setTime(picked.hour, picked.minute);
                  }
                },
                child: const Text('تغيير'),
              ),
            ],
          ),
          Text(
            'إشعار واحد في اليوم. لو الإشعارات مقفولة من إعدادات النظام مش هيوصل.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
    );
  }
}

/// شيت إنشاء خطة جديدة: تقدّم حر أو بموعد.
Future<void> _showPlanSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _NewPlanSheet(),
  );
}

class _NewPlanSheet extends ConsumerStatefulWidget {
  const _NewPlanSheet();

  @override
  ConsumerState<_NewPlanSheet> createState() => _NewPlanSheetState();
}

class _NewPlanSheetState extends ConsumerState<_NewPlanSheet> {
  PlanMode _mode = PlanMode.free;
  int _dailyTarget = 1;
  int _startPage = 1;
  int _endPage = kTotalMushafPages;
  DateTime _targetDate = DateTime.now().add(const Duration(days: 30));

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: ListView(
        shrinkWrap: true,
        children: <Widget>[
          Text('خطة جديدة', style: text.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<PlanMode>(
            segments: const <ButtonSegment<PlanMode>>[
              ButtonSegment<PlanMode>(
                value: PlanMode.free,
                label: Text('تقدّم حر'),
              ),
              ButtonSegment<PlanMode>(
                value: PlanMode.deadline,
                label: Text('بموعد'),
              ),
            ],
            selected: <PlanMode>{_mode},
            onSelectionChanged: (value) =>
                setState(() => _mode = value.first),
          ),
          const SizedBox(height: 16),
          if (_mode == PlanMode.free) ...<Widget>[
            Text('الهدف اليومي (صفحات)', style: text.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                for (final value in <int>[1, 2, 5, 10])
                  ChoiceChip(
                    label: Text('$value'),
                    selected: _dailyTarget == value,
                    onSelected: (_) => setState(() => _dailyTarget = value),
                  ),
              ],
            ),
          ] else ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: _NumberField(
                    label: 'من صفحة',
                    value: _startPage,
                    onChanged: (v) => setState(() => _startPage = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _NumberField(
                    label: 'لصفحة',
                    value: _endPage,
                    onChanged: (v) => setState(() => _endPage = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'تاريخ النهاية: ${_targetDate.year}/${_targetDate.month}/${_targetDate.day}',
              style: text.bodyMedium,
            ),
            TextButton(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _targetDate,
                  firstDate: DateTime.now().add(const Duration(days: 1)),
                  lastDate: DateTime.now().add(const Duration(days: 3650)),
                );
                if (picked != null) setState(() => _targetDate = picked);
              },
              child: const Text('تغيير التاريخ'),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final notifier = ref.read(memorizationProvider.notifier);
              if (_mode == PlanMode.deadline) {
                final pages = (_endPage - _startPage + 1).clamp(1, 604);
                final days = _targetDate
                    .difference(DateTime.now())
                    .inDays
                    .clamp(1, 3650);
                await notifier.startPlan(
                  mode: PlanMode.deadline,
                  startPage: _startPage,
                  endPage: _endPage,
                  targetDate: _targetDate,
                  dailyTarget: (pages / days).ceil().clamp(1, 604),
                );
              } else {
                await notifier.startPlan(
                  mode: PlanMode.free,
                  dailyTarget: _dailyTarget,
                );
              }
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('ابدأ الخطة'),
          ),
          const SizedBox(height: 8),
          Text(
            'الخطة الجديدة بتبدأ من صفحة 1 والسجل بيفضل زي ما هو.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: '$value',
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      onChanged: (text) {
        final parsed = int.tryParse(text);
        if (parsed != null && parsed >= 1 && parsed <= kTotalMushafPages) {
          onChanged(parsed);
        }
      },
    );
  }
}

/// كارت المراجعة: بيفتح شاشة المراجعة والاختبار.
class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final due = ref.watch(pagesDueForReviewProvider);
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
          Text('المراجعة والاختبار', style: text.titleSmall),
          const SizedBox(height: 4),
          Text(
            due.isEmpty
                ? 'مفيش صفحات مستحقة للمراجعة.'
                : '${due.length} صفحة محتاجة مراجعة.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => context.push('/memorization/review'),
            icon: const Icon(Icons.replay_outlined, size: 18),
            label: const Text('افتح المراجعة'),
          ),
        ],
      ),
    );
  }
}
