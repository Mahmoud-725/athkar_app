import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_tokens.dart';
import '../../memorization/domain/plan_models.dart';
import '../../memorization/domain/plan_text.dart';
import '../../memorization/providers/plan_providers.dart';

/// كارت «حفظ القرآن» في الرئيسية: نفس حالات كارت رفيق الأربعة،
/// وتحته زر خطة جديدة وقايمة «خططي».
class TodayWirdCard extends ConsumerWidget {
  const TodayWirdCard({super.key, this.onOpenPlan, this.onOpenSetup});

  final VoidCallback? onOpenPlan;
  final VoidCallback? onOpenSetup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final textTheme = Theme.of(context).textTheme;
    final engine = ref.watch(planEngineProvider);
    final text = ref.watch(planTextProvider);
    final state = ref.watch(planProvider).value;
    final today = ref.watch(planTodayProvider);

    if (engine == null || text == null || state == null) {
      return const SizedBox.shrink();
    }
    final plan = state.plan;
    final now = engine.today(plan, state.log, today);
    final pieces = engine.pieces(plan);
    final complete = engine.allDone(plan, state.log);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(AppRadius.listCard),
              boxShadow: tokens.shadowSoft,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOpenPlan,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: !plan.active
                    ? _StartState(
                        textTheme: textTheme,
                        palette: palette,
                        onStart: onOpenSetup,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Text('حفظ القرآن', style: textTheme.titleSmall),
                              const Spacer(),
                              if (!now.wait && !complete && !now.fin)
                                Text(
                                  'يوم ${PlanText.ad('${math.min(now.idx + 1, now.total)}')} '
                                  'من ${PlanText.ad('${now.total}')}',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: palette.textMuted,
                                  ),
                                )
                              else if (complete)
                                Text(
                                  'أتممت',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: palette.qiblaAligned,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (now.wait)
                            Text(
                              'الخطة تبدأ يوم ${text.date(plan.startDate ?? today)}',
                              style: textTheme.bodyMedium,
                            )
                          else if (complete)
                            Text(
                              'ما شاء الله، أتممت الخطة كاملة.',
                              style: textTheme.bodyMedium,
                            )
                          else if (now.fin)
                            Text(
                              'بلغت الخطة آخر يوم، ومتبقي أيام متعوّضة من شاشة الخطة.',
                              style: textTheme.bodyMedium,
                            )
                          else ...<Widget>[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(
                                  child: _WirdCell(
                                    label: 'الحفظ',
                                    tick: now.memorizedDone,
                                    main: text.homeSegments(now.segs),
                                    sub: text.pages(plan.edition, now.segs),
                                    done: now.memorizedDone,
                                    palette: palette,
                                    textTheme: textTheme,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: now.review == null
                                      ? _EmptyReviewCell(
                                          palette: palette,
                                          textTheme: textTheme,
                                        )
                                      : _WirdCell(
                                          label: 'المراجعة',
                                          tick: now.reviewDone,
                                          main: text.homeSegments(now.review!),
                                          sub: text.pages(
                                            plan.edition,
                                            now.review!,
                                          ),
                                          done: now.reviewDone,
                                          palette: palette,
                                          textTheme: textTheme,
                                        ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'المقرر حتى ${text.suraAyah(engine.readEnd(plan))}، '
                              'صفحة ${PlanText.ad('${engine.index.pageOf(plan.edition, engine.readEnd(plan))}')}',
                              style: textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: pieces.isEmpty
                                    ? 0
                                    : engine.cntDone(plan, state.log) /
                                        pieces.length,
                                minHeight: 6,
                                backgroundColor: palette.outline,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  palette.gold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onOpenSetup,
            child: const Text('+ خطة جديدة'),
          ),
          if (state.archive.isNotEmpty) ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
              child: Text(
                'خططي',
                style: textTheme.titleSmall?.copyWith(
                  color: palette.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (var i = 0; i < state.archive.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ArchiveRow(
                  entry: state.archive[i],
                  text: text,
                  palette: palette,
                  textTheme: textTheme,
                  onTap: () => ref
                      .read(planProvider.notifier)
                      .restoreFromArchive(i),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StartState extends StatelessWidget {
  const _StartState({
    required this.textTheme,
    required this.palette,
    required this.onStart,
  });

  final TextTheme textTheme;
  final AppPalette palette;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('حفظ القرآن', style: textTheme.titleSmall),
        const SizedBox(height: 8),
        Text(
          'ورد يومي ومراجعة كل يوم، على مدة تحددها بنفسك بالأيام.',
          style: textTheme.bodyMedium?.copyWith(color: palette.textMuted),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onStart,
          child: const Text('ابدأ خطتك'),
        ),
      ],
    );
  }
}

class _WirdCell extends StatelessWidget {
  const _WirdCell({
    required this.label,
    required this.main,
    required this.sub,
    required this.done,
    required this.palette,
    required this.textTheme,
    this.tick = false,
  });

  final String label;
  final bool tick;
  final String main;
  final String sub;
  final bool done;
  final AppPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: done
            ? palette.qiblaAligned.withValues(alpha: 0.12)
            : palette.cardHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
              if (tick) ...<Widget>[
                const SizedBox(width: 3),
                Icon(Icons.check, size: 12, color: palette.qiblaAligned),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            main,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: textTheme.labelSmall?.copyWith(color: palette.textMuted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _EmptyReviewCell extends StatelessWidget {
  const _EmptyReviewCell({required this.palette, required this.textTheme});

  final AppPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.cardHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'المراجعة',
            style: textTheme.labelSmall?.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: 4),
          Text('لا يوجد اليوم', style: textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            'يُتخطّى ورد المراجعة',
            style: textTheme.labelSmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ArchiveRow extends StatelessWidget {
  const _ArchiveRow({
    required this.entry,
    required this.text,
    required this.palette,
    required this.textTheme,
    required this.onTap,
  });

  final ArchivedPlan entry;
  final PlanText text;
  final AppPalette palette;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final plan = entry.plan;
    final status = entry.done >= entry.total && entry.total > 0
        ? 'مكتملة'
        : 'غير مكتملة، أتممت ${PlanText.ad('${entry.done}')} من ${PlanText.ad('${entry.total}')}';
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(AppRadius.listCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.listCard),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${text.suraAyah(plan.startVerse)} – ${text.suraAyah(plan.endVerse)}',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    status,
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'بدأت ${text.date(plan.startDate ?? entry.date)}، '
                '${text.days(entry.total)}'
                '${plan.reviewEnabled ? '، بمراجعة' : '، بدون مراجعة'}',
                style: textTheme.labelSmall?.copyWith(color: palette.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
