import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_text.dart';
import '../adhkar/domain/dhikr.dart';
import '../adhkar/providers/adhkar_providers.dart';
import '../prayer/providers/prayer_providers.dart';
import 'providers/home_providers.dart';
import 'widgets/hero_prayer_card.dart';
import 'widgets/prayer_strip.dart';

/// الرئيسية بالهوية الجديدة: سطر تاريخ/مدينة، كارت هيرو عائم بقوس الشمس،
/// شريط مواقيت بدون مربعات، وقائمة واحدة فيها الأذكار و«تابع القراءة».
class HomePage extends ConsumerWidget {
  const HomePage({super.key, this.onOpenAdhkar, this.onOpenQuran});

  /// التنقل للتبويبات التانية بيتمرر من الهيكل، عشان الشاشة تفضل قابلة
  /// للاختبار من غير راوتر.
  final VoidCallback? onOpenAdhkar;
  final VoidCallback? onOpenQuran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final location = ref.watch(appLocationProvider).value;
    final lastRead = ref.watch(lastReadProvider);
    // الخلفية بتمتد تحت شريط الحالة، والهيدر الثابت هو اللي بياخد الـ inset.
    final topInset = MediaQuery.viewPaddingOf(context).top;

    // أذكار الصباح من الفجر للظهر، وبعدها المساء.
    final isMorning = now.hour >= 4 && now.hour < 12;
    final period = isMorning ? AdhkarPeriod.morning : AdhkarPeriod.evening;
    final progress = ref.watch(adhkarProgressProvider(period));

    // لو مفيش موقع خالص، بنعرض سطر تلميح جوّه الهيدر نفسه.
    final showFallbackHint = location?.source == LocationSource.fallback;

    return CustomScrollView(
      slivers: <Widget>[
        // الهيدر ثابت فوق السكرول: بياخد paddingTop من viewPadding دايمًا،
        // والمحتوى بيعدي تحته بدل ما نصه يغرق تحت شريط الحالة.
        SliverPersistentHeader(
          pinned: true,
          delegate: _HomeHeaderDelegate(
            topInset: topInset,
            height:
                topInset +
                _HomeHeaderDelegate.rowHeight +
                (showFallbackHint ? _HomeHeaderDelegate.hintHeight : 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  height: _HomeHeaderDelegate.rowHeight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.xs,
                      0,
                    ),
                    child: Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            DateText.hijri(now),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          location?.isFallback ?? true
                              ? Icons.location_off_outlined
                              : Icons.location_on_outlined,
                          size: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          location?.label ?? 'القاهرة',
                          style: text.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        IconButton(
                          tooltip: 'الإعدادات',
                          onPressed: () => context.push('/home/settings'),
                          icon: const Icon(Icons.settings_outlined, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
                if (showFallbackHint)
                  SizedBox(
                    height: _HomeHeaderDelegate.hintHeight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: InkWell(
                          onTap: () => context.push('/home/settings'),
                          borderRadius: BorderRadius.circular(AppRadius.iconBox),
                          child: Text(
                            'المواقيت على القاهرة. اضغط لتحديد موقعك',
                            style: text.labelSmall?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: AppLayout.contentBottomPadding(context),
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate(<Widget>[
              const SizedBox(height: AppSpacing.xs),
              const HeroPrayerCard(),
              const SizedBox(height: AppSpacing.lg),
              const PrayerStrip(),
              const SizedBox(height: AppSpacing.lg),
              _LiftedList(
                children: <Widget>[
                  _ListRow(
                    icon: isMorning
                        ? Icons.wb_sunny_outlined
                        : Icons.nightlight_outlined,
                    title: isMorning ? 'أذكار الصباح' : 'أذكار المساء',
                    subtitle: '${progress.done} من ${progress.total}',
                    onTap: onOpenAdhkar ?? () {},
                  ),
                  const _Hairline(),
                  _ListRow(
                    icon: Icons.menu_book_outlined,
                    title: lastRead == null ? 'ابدأ القراءة' : 'تابع القراءة',
                    subtitle: lastRead == null
                        ? 'لسه ما بدأتش'
                        : 'سورة ${lastRead.surahName} — صفحة ${lastRead.page}',
                    trailing: lastRead == null
                        ? null
                        : _ThinProgress(value: lastRead.fraction),
                    onTap: onOpenQuran ?? () {},
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }

}

/// هيدر ثابت (pinned) للرئيسية: ارتفاعه = inset النظام + سطر التاريخ/المدينة
/// (+ سطر التلميح لما مفيش موقع). بيلوّن خلفيته بلون الصفحة عشان المحتوى
/// يعدي تحته من غير ما يبان.
class _HomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  _HomeHeaderDelegate({
    required this.topInset,
    required this.height,
    required this.child,
  });

  /// سطر التاريخ والمدينة (IconButton جواه، فالسطر 48).
  static const double rowHeight = 48;

  /// سطر التلميح «المواقيت على القاهرة».
  static const double hintHeight = 24;

  final double topInset;
  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          // خط رفيع بس لما المحتوى يعدي تحت الهيدر، عشان يفصل بينهم.
          border: overlaps
              ? Border(
                  bottom: BorderSide(color: scheme.outlineVariant, width: 0.6),
                )
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(height: topInset),
            child,
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _HomeHeaderDelegate old) =>
      old.height != height || old.topInset != topInset || old.child != child;
}

/// قائمة واحدة مرفوعة: سطح + ظل، حواف 20، وفواصل hairline.
class _LiftedList extends StatelessWidget {
  const _LiftedList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.listCard),
          boxShadow: tokens.shadowSoft,
        ),
        child: Column(children: children),
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  const _ListRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.listCard),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: AppRadius.iconBoxSize,
              height: AppRadius.iconBoxSize,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadius.iconBox),
              ),
              child: Icon(icon, size: 18, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (trailing != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    trailing!,
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_left,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// شريط تقدم رفيع 3px نحاسي.
class _ThinProgress extends StatelessWidget {
  const _ThinProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 3,
        backgroundColor: scheme.surfaceContainerHigh,
        valueColor: AlwaysStoppedAnimation<Color>(tokens.brass),
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline();

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return Divider(
      height: AppStroke.hairline,
      thickness: AppStroke.hairline,
      color: tokens.hairline,
    );
  }
}
