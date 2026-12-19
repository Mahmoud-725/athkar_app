import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import 'domain/plan_engine.dart';
import 'domain/plan_models.dart';
import 'domain/plan_text.dart';
import 'domain/quran_index.dart';
import 'providers/plan_providers.dart';
import 'widgets/plan_widgets.dart';

/// «سجل الخطط»: الخطط المكتملة بس، زي renderHist في رفيق ٧.٨.
class PlanHistoryPage extends ConsumerWidget {
  const PlanHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(planProvider).value;
    final engine = ref.watch(planEngineProvider);
    final text = ref.watch(planTextProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل الخطط'),
        leading: const PlanBackButton(fallbackLocation: '/memorization'),
      ),
      body: state == null || engine == null || text == null
          ? const Center(child: CircularProgressIndicator())
          : _HistoryBody(state: state, engine: engine, text: text),
    );
  }
}

class _HistoryBody extends ConsumerWidget {
  const _HistoryBody({
    required this.state,
    required this.engine,
    required this.text,
  });

  final MemorizationState state;
  final PlanEngine engine;
  final PlanText text;

  List<_HistoryItem> get _completed {
    final out = <_HistoryItem>[
      for (var i = 0; i < state.archive.length; i++)
        if (state.archive[i].total > 0 &&
            state.archive[i].done >= state.archive[i].total)
          _HistoryItem(entry: state.archive[i], archiveIndex: i),
    ];
    final plan = state.plan;
    if (plan.active && engine.allDone(plan, state.log)) {
      final already = out.any((e) => e.entry.plan.startDate == plan.startDate);
      if (!already) {
        out.insert(
          0,
          _HistoryItem(
            entry: ArchivedPlan(
              date: plan.startDate ?? '',
              done: engine.cntDone(plan, state.log),
              total: engine.pieces(plan).length,
              plan: plan,
            ),
          ),
        );
      }
    }
    return out;
  }

  String _countTitle(int count) {
    if (count == 1) return 'خطة واحدة مكتملة';
    if (count == 2) return 'خطتين مكتملتين';
    return '${PlanText.ad('$count')} خطط مكتملة';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final themeText = Theme.of(context).textTheme;
    final completed = _completed;

    if (completed.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.menu_book_outlined,
                size: 44,
                color: palette.textMuted,
              ),
              const SizedBox(height: 12),
              Text('لا توجد خطط مكتملة', style: themeText.titleMedium),
              const SizedBox(height: 6),
              Text(
                'عند إتمام خطة كاملة ستظهر هنا مع تفاصيلها.',
                textAlign: TextAlign.center,
                style: themeText.bodySmall?.copyWith(color: palette.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        AppLayout.contentBottomPadding(context),
      ),
      children: <Widget>[
        PlanSectionTitle(_countTitle(completed.length)),
        for (final item in completed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PlanCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${text.suraAyah(item.entry.plan.startVerse)} – '
                          '${text.suraAyah(item.entry.plan.endVerse)}',
                          style: themeText.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        'مكتملة',
                        style: themeText.labelSmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                      if (item.archiveIndex != null)
                        IconButton(
                          tooltip: 'حذف الخطة',
                          visualDensity: VisualDensity.compact,
                          onPressed: () async {
                            final ok = await confirmDeletePlan(
                              context,
                              message:
                                  'هتتشال الخطة دي من سجل الخطط. مفيش رجوع.',
                            );
                            if (!ok) return;
                            await ref
                                .read(planProvider.notifier)
                                .deleteArchiveAt(item.archiveIndex!);
                          },
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: palette.textMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'بدأت ${text.date(item.entry.plan.startDate ?? item.entry.date)}، '
                    '${text.days(item.entry.total)}'
                    '${item.entry.plan.reviewEnabled ? '، بمراجعة' : '، بدون مراجعة'}',
                    style: themeText.labelSmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Text(
                        'أتممت ${PlanText.ad('${item.entry.done}')} من ${PlanText.ad('${item.entry.total}')}',
                        style: themeText.bodySmall,
                      ),
                      const Spacer(),
                      Text(
                        item.entry.plan.edition.arabicTitle,
                        style: themeText.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// سطر في سجل الخطط: خطة مؤرشفة (بفهرسها للحذف) أو الخطة الشغالة نفسها.
class _HistoryItem {
  const _HistoryItem({required this.entry, this.archiveIndex});

  final ArchivedPlan entry;

  /// فهرس الخطة في الأرشيف، أو null لو دي الخطة الشغالة (مش في الأرشيف).
  final int? archiveIndex;
}
