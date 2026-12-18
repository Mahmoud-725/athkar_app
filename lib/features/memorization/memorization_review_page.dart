import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_spacing.dart';

import '../../core/theme/app_palette.dart';
import 'domain/memorization_models.dart';
import 'providers/memorization_providers.dart';
import 'providers/review_providers.dart';

/// المراجعة والاختبار: الصفحات اللي محتاجة مراجعة، واختبار ذاتي لصفحة عشوائية.
class MemorizationReviewPage extends ConsumerWidget {
  const MemorizationReviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final due = ref.watch(pagesDueForReviewProvider);
    final plan = ref.watch(memorizationProvider).plan;

    return Scaffold(
      appBar: AppBar(title: const Text('المراجعة')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, AppLayout.contentBottomPadding(context)),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('محتاج مراجعة', style: text.titleSmall),
                const SizedBox(height: 6),
                Text(
                  due.isEmpty
                      ? 'مفيش صفحات مستحقة للمراجعة دلوقتي.'
                      : '${due.length} صفحة اتحفظت في آخر ٧ أيام ولسه ما اتراجعتش.',
                  style: text.bodyMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final page in due)
                      ActionChip(
                        label: Text('صفحة $page'),
                        onPressed: () => ref
                            .read(reviewedPagesProvider.notifier)
                            .markReviewed(page),
                        tooltip: 'اضغط لما تراجعها',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('اختبر نفسك', style: text.titleSmall),
                const SizedBox(height: 6),
                Text(
                  plan.started
                      ? 'هنختار صفحة من اللي حفظتها، وانت تقرأها من المصحف '
                            'وتقيّم نفسك.'
                      : 'محتاج تسجل صفحة واحدة على الأقل الأول.',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: plan.started
                      ? () => _startQuiz(context, plan, due)
                      : null,
                  icon: const Icon(Icons.quiz_outlined, size: 18),
                  label: const Text('ابدأ الاختبار'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startQuiz(
    BuildContext context,
    MemorizationPlan plan,
    List<int> due,
  ) {
    final pool = due.isNotEmpty
        ? due
        : <int>[
            for (var page = plan.startPage; page <= plan.currentPage; page++)
              page,
          ];
    if (pool.isEmpty) return Future<void>.value();
    final page = pool[Random().nextInt(pool.length)];

    return showDialog<void>(
      context: context,
      builder: (context) => _QuizDialog(page: page),
    );
  }
}

class _QuizDialog extends ConsumerWidget {
  const _QuizDialog({required this.page});

  final int page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text('صفحة $page', textDirection: TextDirection.ltr),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'اقرأ الصفحة دي من المصحف من غير ما تبص، وبعدين قيّم نفسك.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'الصفحات دي من اللي حفظتها في آخر أسبوع.',
            style: text.bodySmall,
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('لاحقًا'),
        ),
        FilledButton(
          onPressed: () {
            ref.read(reviewedPagesProvider.notifier).markReviewed(page);
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تمام، الصفحة اتشالت من المراجعة.')),
            );
          },
          child: const Text('قدرت أقرأها'),
        ),
      ],
    );
  }
}
