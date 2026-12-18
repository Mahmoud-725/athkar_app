import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/date_text.dart';
import '../adhkar/domain/dhikr.dart';
import '../adhkar/providers/adhkar_providers.dart';
import '../prayer/providers/prayer_providers.dart';
import 'providers/home_providers.dart';
import 'widgets/dhikr_progress_card.dart';
import 'widgets/last_read_card.dart';
import 'widgets/next_prayer_card.dart';
import 'widgets/prayer_strip.dart';
import 'painters/eight_star_painter.dart';

/// الرئيسية: هيدر بنمط النجمة الثمانية، كارت الصلاة القادمة، شريط الصلوات،
/// كارتي أذكار الصباح والمساء، وكارت آخر موضع في المصحف.
class HomePage extends ConsumerWidget {
  const HomePage({super.key, this.onOpenAdhkar, this.onOpenQuran});

  /// التنقل للتبويبات التانية بيتمرر من الهيكل، عشان الشاشة تفضل قابلة
  /// للاختبار من غير راوتر.
  final VoidCallback? onOpenAdhkar;
  final VoidCallback? onOpenQuran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    // الأرقام الحقيقية من assets/adhkar/adhkar.json (24 صباح، 22 مساء).
    final morning = ref.watch(adhkarProgressProvider(AdhkarPeriod.morning));
    final evening = ref.watch(adhkarProgressProvider(AdhkarPeriod.evening));
    final lastRead = ref.watch(lastReadProvider);
    final location = ref.watch(appLocationProvider).value;

    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        Stack(
          children: <Widget>[
            _Header(
              palette: palette,
              text: text,
              date: now,
              isFallbackLocation: location?.isFallback ?? false,
            ),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: IconButton(
                tooltip: 'الإعدادات',
                onPressed: () => context.push('/home/settings'),
                icon: Icon(
                  Icons.settings_outlined,
                  color: palette.textMuted,
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            children: <Widget>[
              const NextPrayerCard(),
              const SizedBox(height: 12),
              const PrayerStrip(),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: DhikrProgressCard(
                      title: 'أذكار الصباح',
                      icon: Icons.wb_sunny_outlined,
                      done: morning.done,
                      total: morning.total,
                      onTap: onOpenAdhkar ?? () {},
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DhikrProgressCard(
                      title: 'أذكار المساء',
                      icon: Icons.nightlight_outlined,
                      done: evening.done,
                      total: evening.total,
                      onTap: onOpenAdhkar ?? () {},
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LastReadCard(lastRead: lastRead, onTap: onOpenQuran ?? () {}),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.palette,
    required this.text,
    required this.date,
    required this.isFallbackLocation,
  });

  final AppPalette palette;
  final TextTheme text;
  final DateTime date;
  final bool isFallbackLocation;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: EightStarBackground(
        // النمط بيخف لتحت عشان ما يزاحمش النص.
        fadeBottom: 0.2,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.nightlight_round, size: 20, color: palette.gold),
                    const SizedBox(width: 8),
                    Text('أذكار', style: text.titleLarge),
                  ],
                ),
                const SizedBox(height: 14),
                Text(DateText.hijri(date), style: text.bodyMedium),
                const SizedBox(height: 2),
                Text(DateText.gregorian(date), style: text.bodySmall),
                if (isFallbackLocation) ...<Widget>[
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.location_off_outlined,
                        size: 14,
                        color: palette.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'المواقيت محسوبة على القاهرة (الموقع مش متاح)',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
