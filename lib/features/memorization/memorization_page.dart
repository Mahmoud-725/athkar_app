import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import 'domain/plan_engine.dart';
import 'domain/plan_models.dart';
import 'domain/plan_text.dart';
import 'domain/quran_index.dart';
import 'plan_setup_page.dart';
import 'providers/plan_providers.dart';
import 'widgets/plan_widgets.dart';

/// شاشة حفظ القرآن زي رفيق ٧.٨: صف أزرار فوق، ملخص الخطة بالخانات،
/// كارتا «حفظ اليوم» و«المراجعة»، وبعدهم «تفاصيل الخطة».
class MemorizationPage extends ConsumerStatefulWidget {
  const MemorizationPage({super.key});

  @override
  ConsumerState<MemorizationPage> createState() => _MemorizationPageState();
}

class _MemorizationPageState extends ConsumerState<MemorizationPage> {
  bool _askQueued = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(planProvider).value;
    final engine = ref.watch(planEngineProvider);
    final text = ref.watch(planTextProvider);

    if (state == null || engine == null || text == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('حفظ القرآن')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final plan = state.plan;
    if (!plan.active) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('إعداد الخطة'),
          leading: const PlanBackButton(),
        ),
        body: const PlanSetupView(),
      );
    }

    final today = ref.watch(planTodayProvider);
    _scheduleMissedQuestion(state, engine, today);

    return Scaffold(
      appBar: AppBar(
        leading: const PlanBackButton(),
        title: const Text('حفظ القرآن'),
        actions: <Widget>[
          PopupMenuButton<String>(
            tooltip: 'خيارات',
            onSelected: (value) async {
              if (value != 'delete') return;
              final ok = await confirmDeletePlan(
                context,
                message:
                    'هيتشال تقدمك في الخطة وسجل الأيام اللي أتممتها. '
                    'مفيش رجوع.',
              );
              if (!ok) return;
              await ref.read(planProvider.notifier).endPlan();
            },
            itemBuilder: (context) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'delete', child: Text('حذف الخطة')),
            ],
          ),
        ],
      ),
      body: _PlanBody(state: state, engine: engine, text: text, today: today),
    );
  }

  /// مودال الأيام الفايتة: مرة واحدة، زي pzAsk.
  void _scheduleMissedQuestion(
    MemorizationState state,
    PlanEngine engine,
    String today,
  ) {
    if (_askQueued) return;
    final plan = state.plan;
    if (!plan.active || plan.missedAsked) return;
    final start = plan.startDate;
    if (start == null) return;
    var missed = 0;
    var cursor = start;
    var guard = 0;
    while (cursor.compareTo(today) < 0 && guard++ < 4000) {
      final entry = state.log[cursor];
      if (!(entry?.memorizedDone ?? false)) missed++;
      cursor = PlanEngine.addDays(cursor, 1);
    }
    if (missed == 0) return;
    _askQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showMissedDaysDialog(context, ref, missed);
    });
  }
}

class _PlanBody extends ConsumerWidget {
  const _PlanBody({
    required this.state,
    required this.engine,
    required this.text,
    required this.today,
  });

  final MemorizationState state;
  final PlanEngine engine;
  final PlanText text;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final themeText = Theme.of(context).textTheme;
    final plan = state.plan;
    final now = engine.today(plan, state.log, today);
    final pieces = engine.pieces(plan);
    final done = engine.cntDone(plan, state.log);
    final complete = engine.allDone(plan, state.log);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        AppLayout.contentBottomPadding(context),
      ),
      children: <Widget>[
        _ActionRow(plan: plan, complete: complete),
        const SizedBox(height: 12),
        if (now.wait)
          PlanCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('حفظ القرآن', style: themeText.titleSmall),
                const SizedBox(height: 8),
                Text(
                  'تبدأ يوم ${text.date(plan.startDate ?? today)}',
                  style: themeText.titleMedium,
                ),
              ],
            ),
          )
        else ...<Widget>[
          _SummaryCard(
            text: text,
            engine: engine,
            plan: plan,
            now: now,
            done: done,
            complete: complete,
          ),
          const SizedBox(height: 12),
          if (complete)
            PlanCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'الخطة',
                    style: themeText.labelLarge?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'ما شاء الله، أتممت الخطة كاملة',
                    style: themeText.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${text.days(pieces.length)}، من صفحة '
                    '${PlanText.ad('${engine.index.pageOf(plan.edition, math.min(engine.readStart(plan), engine.readEnd(plan)))}')} '
                    'لصفحة '
                    '${PlanText.ad('${engine.index.pageOf(plan.edition, math.max(engine.readStart(plan), engine.readEnd(plan)))}')}.',
                    style: themeText.bodySmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
            )
          else
            _TodayCards(plan: plan, now: now, text: text, engine: engine),
          const PlanSectionTitle('تفاصيل الخطة'),
          _DaysList(
            plan: plan,
            state: state,
            engine: engine,
            text: text,
            today: today,
            total: pieces.length,
          ),
        ],
      ],
    );
  }
}

/// صف الأزرار اللي فوق: إضافة خطة / تعديل الخطة / سجل الخطط.
class _ActionRow extends ConsumerWidget {
  const _ActionRow({required this.plan, required this.complete});

  final MemorizationPlan plan;
  final bool complete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final canAdd = !plan.active || complete;
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton(
            onPressed: canAdd
                ? () => context.push('/memorization/setup')
                : null,
            child: const Text('إضافة خطة'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            onPressed: () => context.push('/memorization/setup?edit=1'),
            child: const Text('تعديل الخطة'),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'سجل الخطط',
          onPressed: () => context.push('/memorization/history'),
          icon: Icon(Icons.history, color: palette.textMuted),
        ),
      ],
    );
  }
}

/// كارت «ملخص الخطة»: رقم اليوم والنسبة والشريط وست خانات (detChips).
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.text,
    required this.engine,
    required this.plan,
    required this.now,
    required this.done,
    required this.complete,
  });

  final PlanText text;
  final PlanEngine engine;
  final MemorizationPlan plan;
  final TodayState now;
  final int done;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final themeText = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    final total = now.total;
    final index = math.min(now.idx + 1, total);
    final percent = total == 0 ? 0 : (100 * done / total).floor();
    final end = engine.readEnd(plan);
    final start = engine.readStart(plan);

    final chips = <(String, String)>[
      ('المصحف', plan.edition.arabicTitle),
      ('الاتجاه', text.direction(plan.direction)),
      ('الورد اليومي', plan.unit == PlanUnit.cst ? 'مخصص' : plan.unit.title),
      ('مدة الخطة', text.days(total)),
      (
        'الحفظ',
        plan.direction == PlanDirection.desc && plan.unit != PlanUnit.cst
            ? text.range(start, end)
            : text.rangeByDirection(plan.direction, start, end),
      ),
      (
        'المراجعة',
        plan.reviewEnabled
            ? '${text.rangeByDirection(plan.reviewDirection, plan.reviewStartVerse, plan.reviewEndVerse)}، ${text.direction(plan.reviewDirection)}'
            : 'بدون',
      ),
    ];

    return PlanCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('ملخص الخطة', style: themeText.titleSmall),
              const Spacer(),
              Text(
                complete ? 'مكتملة' : 'ورد اليوم',
                style: themeText.labelSmall?.copyWith(color: palette.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    const TextSpan(text: 'يوم '),
                    TextSpan(
                      text: PlanText.ad('$index'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: ' من ${PlanText.ad('$total')}'),
                  ],
                ),
                style: themeText.titleSmall,
              ),
              const Spacer(),
              Text(
                '${PlanText.ad('$percent')}٪',
                style: themeText.titleSmall?.copyWith(color: palette.gold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PlanProgressBar(value: total == 0 ? 0 : done / total, height: 8),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(
                'أتممت ${PlanText.ad('$done')}',
                style: themeText.bodySmall?.copyWith(color: palette.textMuted),
              ),
              const Spacer(),
              Text(
                'متبقي ${PlanText.ad('${math.max(0, total - done)}')}',
                style: themeText.bodySmall?.copyWith(color: palette.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${plan.direction == PlanDirection.desc ? 'تنتهي الخطة عند' : 'المقرر حتى'} '
            '${text.suraAyah(end)}، صفحة '
            '${PlanText.ad('${engine.index.pageOf(plan.edition, end)}')}',
            style: themeText.bodySmall,
          ),
          const SizedBox(height: 12),
          for (var row = 0; row < chips.length; row += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: _Chip(label: chips[row].$1, value: chips[row].$2),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: row + 1 < chips.length
                          ? _Chip(
                              label: chips[row + 1].$1,
                              value: chips[row + 1].$2,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final themeText = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: palette.cardHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: themeText.labelSmall?.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: themeText.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// «تم ✓» بعد تعليم اليوم.
class _DoneLabel extends StatelessWidget {
  const _DoneLabel();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('تم'),
        SizedBox(width: 4),
        Icon(Icons.check, size: 16),
      ],
    );
  }
}

/// كارتا «حفظ اليوم» و«المراجعة» (todayCards في ٧.٨).
class _TodayCards extends ConsumerWidget {
  const _TodayCards({
    required this.plan,
    required this.now,
    required this.text,
    required this.engine,
  });

  final MemorizationPlan plan;
  final TodayState now;
  final PlanText text;
  final PlanEngine engine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeText = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    final segs = now.segs;
    if (segs.isEmpty || now.fin) {
      return Column(
        children: <Widget>[
          PlanCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('حفظ اليوم', style: themeText.titleSmall),
                const SizedBox(height: 8),
                Text(
                  'لا يوجد ورد اليوم.',
                  style: themeText.bodyMedium?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PlanCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('المراجعة', style: themeText.titleSmall),
                const SizedBox(height: 8),
                Text(
                  'لا توجد مراجعة اليوم.',
                  style: themeText.bodyMedium?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final memorized = now.memorizedDone;
    final reviewed = now.reviewDone;
    final review = now.review;

    return Column(
      children: <Widget>[
        PlanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('حفظ اليوم', style: themeText.titleSmall),
              const SizedBox(height: 10),
              PlanRangeText(text.segments(segs)),
              const SizedBox(height: 6),
              Text(
                '${text.pages(plan.edition, segs)}، ${text.count(segs)}',
                style: themeText.bodySmall?.copyWith(color: palette.textMuted),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: memorized
                    ? OutlinedButton(
                        onPressed: () => ref
                            .read(planProvider.notifier)
                            .toggleBit(DayLog.memorizedBit),
                        child: const _DoneLabel(),
                      )
                    : FilledButton(
                        onPressed: () => ref
                            .read(planProvider.notifier)
                            .toggleBit(DayLog.memorizedBit),
                        child: const Text('أتممت الورد'),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PlanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('المراجعة', style: themeText.titleSmall),
              const SizedBox(height: 10),
              if (review == null)
                Text(
                  'لا توجد مراجعة اليوم.',
                  style: themeText.bodyMedium?.copyWith(
                    color: palette.textMuted,
                  ),
                )
              else ...<Widget>[
                PlanRangeText(
                  text.segments(
                    review,
                    descending: plan.reviewDirection == PlanDirection.desc,
                  ),
                  compact: true,
                ),
                const SizedBox(height: 6),
                Text(
                  text.pages(plan.edition, review),
                  style: themeText.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: reviewed
                      ? OutlinedButton(
                          onPressed: () => ref
                              .read(planProvider.notifier)
                              .toggleBit(DayLog.reviewedBit),
                          child: const _DoneLabel(),
                        )
                      : FilledButton(
                          onPressed: () => ref
                              .read(planProvider.notifier)
                              .toggleBit(DayLog.reviewedBit),
                          child: const Text('أتممت المراجعة'),
                        ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// قايمة الأيام الرأسية: لكل يوم ورده ومراجعته وأيقونة حالته.
class _DaysList extends ConsumerWidget {
  const _DaysList({
    required this.plan,
    required this.state,
    required this.engine,
    required this.text,
    required this.today,
    required this.total,
  });

  final MemorizationPlan plan;
  final MemorizationState state;
  final PlanEngine engine;
  final PlanText text;
  final String today;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final themeText = Theme.of(context).textTheme;
    var activeSet = false;
    final rows = <Widget>[];
    final pieces = engine.pieces(plan);
    for (var j = 0; j < total; j++) {
      final iso = engine.isoForJ(plan, state.log, j, today);
      final entry = state.log[iso];
      final full = entry?.complete ?? false;
      final isMissed = iso.compareTo(today) < 0 && !full;
      final isToday = iso == today;
      final active = !activeSet && (isMissed || isToday);
      if (active) activeSet = true;
      final gated = !full && !active;
      final piece = pieces[j];
      final review = engine.reviewFor(plan, plan.dayOff + j);

      // كل يوم بقى كارت لوحده، وجواه خط فاصل رفيع بين ورد الحفظ وورد المراجعة.
      // المفتاح ثابت لكل يوم عشان الاختبارات تقدر تعدّ الكروت وتتأكد إنها فريدة.
      rows.add(
        Padding(
          key: ValueKey<String>('plan-day-${j + 1}'),
          padding: const EdgeInsets.only(bottom: 10),
          child: PlanCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isToday
                            ? palette.gold.withValues(alpha: 0.18)
                            : full
                            ? palette.qiblaAligned.withValues(alpha: 0.18)
                            : Colors.transparent,
                        border: Border.all(
                          color: isToday
                              ? palette.gold
                              : full
                              ? palette.qiblaAligned
                              : palette.outline,
                          width: isToday ? 1.5 : AppStroke.hairline,
                        ),
                      ),
                      child: Text(
                        PlanText.ad('${j + 1}'),
                        key: ValueKey<String>('plan-day-num-${j + 1}'),
                        style: themeText.bodySmall?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isToday
                              ? palette.gold
                              : gated
                              ? palette.textMuted
                              : full
                              ? palette.qiblaAligned
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${text.weekday(iso)} · ${text.date(iso)}'
                        '${isToday ? ' · اليوم' : ''}',
                        style: themeText.labelSmall?.copyWith(
                          color: isToday ? palette.gold : palette.textMuted,
                          fontWeight: isToday ? FontWeight.w700 : null,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 32,
                      child: full
                          ? Icon(
                              Icons.check_circle,
                              size: 20,
                              color: palette.qiblaAligned,
                            )
                          : gated
                          ? Icon(
                              Icons.lock_outline,
                              size: 18,
                              color: palette.textMuted,
                            )
                          : IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              tooltip: 'تعويض اليوم',
                              onPressed: () => ref
                                  .read(planProvider.notifier)
                                  .completeDay(iso),
                              icon: Icon(
                                isMissed
                                    ? Icons.close
                                    : Icons.radio_button_unchecked,
                                size: 18,
                                color: palette.gold,
                              ),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: 'ورد الحفظ: ',
                        style: TextStyle(
                          color: palette.qiblaAligned,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(
                        text:
                            '${text.segments(piece)}، '
                            '${text.pages(plan.edition, piece)}',
                      ),
                    ],
                  ),
                  style: themeText.bodySmall,
                ),
                const SizedBox(height: 8),
                Divider(
                  height: 1,
                  thickness: AppStroke.hairline,
                  color: palette.outline,
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: 'ورد المراجعة: ',
                        style: TextStyle(
                          color: palette.qiblaAligned,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(
                        text: review == null
                            ? 'بدون'
                            : '${text.segments(review, descending: plan.reviewDirection == PlanDirection.desc)}، '
                                  '${text.pages(plan.edition, review)}',
                      ),
                    ],
                  ),
                  style: themeText.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ...rows,
        const SizedBox(height: 6),
        Text(
          'إذا فاتك يوم، اضغط × لتعويضه وفتح ما بعده',
          style: themeText.labelSmall?.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

/// مودال الأيام الفايتة (pzAsk).
Future<void> showMissedDaysDialog(
  BuildContext context,
  WidgetRef ref,
  int missed,
) async {
  final title = missed == 1
      ? 'فاتك الورد في يوم'
      : 'فاتك الورد في ${PlanText.ad('$missed')} أيام';
  final choice = await showDialog<MissedPolicy>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: const Text(
        'هل تستمر الخطة كما هي، أم يتأجل الورد وتتحرك المواعيد؟',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(MissedPolicy.cont),
          child: const Text('تستمر كما هي'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(MissedPolicy.post),
          child: const Text('يتأجل الورد'),
        ),
      ],
    ),
  );
  if (choice != null) {
    await ref.read(planProvider.notifier).setMissedPolicy(choice);
  }
}
