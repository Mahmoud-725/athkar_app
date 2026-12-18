@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/core/widgets/app_nav_bar.dart';
import 'package:athkar_app/features/home/home_page.dart';
import 'package:athkar_app/features/home/providers/home_providers.dart';
import 'package:athkar_app/features/quran/providers/quran_providers.dart';
import 'package:athkar_app/features/prayer/providers/prayer_providers.dart';
import 'package:athkar_app/features/adhkar/domain/dhikr.dart';
import 'package:athkar_app/features/adhkar/providers/adhkar_providers.dart';
import 'package:athkar_app/features/memorization/domain/quran_index.dart';
import 'package:athkar_app/features/memorization/providers/plan_providers.dart';

import 'demo_plan.dart';
import 'fake_location.dart';
import 'test_fonts.dart';

/// وقت ثابت للاختبار: الخميس 17 ديسمبر 2026، 3:30 العصر بتوقيت القاهرة.
final DateTime _fixedNow = DateTime(2026, 12, 17, 15, 30);

QuranIndex? _index;

/// assets النقش اللي لازم تتحمّل قبل الرندر.
const List<String> _patternAssets = <String>[
  'assets/patterns/islamic_star_tile_light.png',
  'assets/patterns/islamic_star_tile_dark.png',
];

/// مستطيلات شفافة فوق ومن تحت عشان تبيّن مناطق شريط الحالة وشريط النظام.
class _InsetOverlay extends StatelessWidget {
  const _InsetOverlay({required this.topInset, required this.bottomInset});

  final double topInset;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Column(
        children: <Widget>[
          Container(
            height: topInset,
            color: const Color(0x33FF3B30),
            alignment: Alignment.center,
            child: topInset > 0
                ? const Text(
                    'status bar',
                    style: TextStyle(fontSize: 9, color: Color(0x99FF3B30)),
                  )
                : null,
          ),
          const Spacer(),
          Container(
            height: bottomInset,
            color: const Color(0x3334C759),
            alignment: Alignment.center,
            child: bottomInset > 0
                ? const Text(
                    'system nav',
                    style: TextStyle(fontSize: 9, color: Color(0x9934C759)),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

Widget _homeHarness(
  ThemeData theme, {
  required double topInset,
  required double bottomInset,
  bool fallback = false,
}) {
  return ProviderScope(
    overrides: [
      adhkarDataProvider.overrideWith(
        (ref) async => <AdhkarCollection>[
          const AdhkarCollection(
            period: AdhkarPeriod.morning,
            items: <Dhikr>[
              Dhikr(
                id: 't-1',
                text: 'سبحان الله وبحمده.',
                repeat: 1,
                reference: '',
              ),
            ],
          ),
        ],
      ),
      clockProvider.overrideWith((ref) => Stream<DateTime>.value(_fixedNow)),
      todayProvider.overrideWith(
        (ref) => Stream<DateTime>.value(
          DateTime(_fixedNow.year, _fixedNow.month, _fixedNow.day),
        ),
      ),
      // إذن الموقع ممنوح واسم المنطقة حقيقي طويل (شبرا الخيمة) زي الجهاز.
      appLocationProvider.overrideWith(
        () => FakeAppLocationNotifier(
          label: fallback ? 'القاهرة' : 'شبرا الخيمة',
          fallback: fallback,
        ),
      ),
      lastReadProvider.overrideWith(
        (ref) => const QuranLastRead(surahName: 'البقرة', page: 25),
      ),
      planProvider.overrideWith(
        () => FixedPlanNotifier(
          demoActiveState(_index!, today: '2026-12-17'),
        ),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Stack(
        children: <Widget>[
          Scaffold(
            body: Stack(
              children: <Widget>[
                const HomePage(),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AppNavBar(currentIndex: 0, onTap: (_) {}),
                ),
              ],
            ),
          ),
          Positioned.fill(
            child: _InsetOverlay(
              topInset: topInset,
              bottomInset: bottomInset,
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  setUpAll(loadTestFonts);

  Future<void> render(
    WidgetTester tester, {
    required String name,
    required ThemeData theme,
    required Size physicalSize,
    required double topInsetDp,
    required double bottomInsetDp,
    bool scrollToBottom = false,
    bool fallback = false,
  }) async {
    const dpr = 3.0;
    tester.view.devicePixelRatio = dpr;
    tester.view.physicalSize = physicalSize;
    tester.view.padding = FakeViewPadding(
      top: topInsetDp * dpr,
      bottom: bottomInsetDp * dpr,
    );
    tester.view.viewPadding = FakeViewPadding(
      top: topInsetDp * dpr,
      bottom: bottomInsetDp * dpr,
    );
    addTearDown(tester.view.reset);

    _index = await QuranIndex.load();
    await tester.pumpWidget(
      _homeHarness(
        theme,
        topInset: topInsetDp,
        bottomInset: bottomInsetDp,
        fallback: fallback,
      ),
    );
    await tester.pumpAndSettle();

    // صور النقش بتتحمّل async؛ لازم نستناها قبل الرندر وإلا الخلفية تطلع سادة.
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      for (final asset in _patternAssets) {
        await precacheImage(ExactAssetImage(asset, scale: 3), ctx);
      }
    });
    await tester.pumpAndSettle();

    if (scrollToBottom) {
      // بنسحب لأقصى تحت عشان نثبت إن آخر عنصر بيطلع فوق الشريط العائم.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  // 1080×2400 = 360×800dp، مع inset علوي 24dp وسفلي 48dp.
  testWidgets('home light with insets', (tester) async {
    await render(
      tester,
      name: 'home_light_insets',
      theme: AppTheme.light,
      physicalSize: const Size(1080, 2400),
      topInsetDp: 24,
      bottomInsetDp: 48,
    );
  });

  testWidgets('home dark with insets', (tester) async {
    await render(
      tester,
      name: 'home_dark_insets',
      theme: AppTheme.dark,
      physicalSize: const Size(1080, 2400),
      topInsetDp: 24,
      bottomInsetDp: 48,
    );
  });

  testWidgets('home light 360dp with insets', (tester) async {
    await render(
      tester,
      name: 'home_light360_insets',
      theme: AppTheme.light,
      physicalSize: const Size(1080, 1920),
      topInsetDp: 24,
      bottomInsetDp: 48,
    );
  });

  // 360dp بارتفاع قصير + سحب لآخر المحتوى: آخر كارت لازم يبان كامل فوق الشريط.
  testWidgets('home light 360dp scrolled to bottom', (tester) async {
    await render(
      tester,
      name: 'home_light360_scrolled',
      theme: AppTheme.light,
      physicalSize: const Size(1080, 1920),
      topInsetDp: 24,
      bottomInsetDp: 48,
      scrollToBottom: true,
    );
  });

  // حالة مفيش موقع خالص: سطر التلميح جوه الهيدر الثابت.
  testWidgets('home light with cairo fallback hint', (tester) async {
    await render(
      tester,
      name: 'home_light_fallback',
      theme: AppTheme.light,
      physicalSize: const Size(1080, 2400),
      topInsetDp: 24,
      bottomInsetDp: 48,
      fallback: true,
    );
  });
}
