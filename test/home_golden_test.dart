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
import 'test_fonts.dart';

Future<void> _loadFonts() => loadTestFonts();

/// وقت ثابت للاختبار: الخميس 17 ديسمبر 2026، 3:30 العصر بتوقيت القاهرة.
final DateTime _fixedNow = DateTime(2026, 12, 17, 15, 30);


final _overrides = [
  adhkarDataProvider.overrideWith(
    (ref) async => <AdhkarCollection>[
      const AdhkarCollection(
        period: AdhkarPeriod.morning,
        items: <Dhikr>[
          Dhikr(
            id: 't-1',
            text: 'سبحان الله.',
            repeat: 1,
            reference: 'مرجع تجريبي',
          ),
        ],
      ),
      const AdhkarCollection(
        period: AdhkarPeriod.evening,
        items: <Dhikr>[
          Dhikr(
            id: 't-2',
            text: 'الحمد لله.',
            repeat: 1,
            reference: 'مرجع تجريبي',
          ),
        ],
      ),
    ],
  ),
  clockProvider.overrideWith((ref) => Stream<DateTime>.value(_fixedNow)),
  todayProvider.overrideWith((ref) => Stream<DateTime>.value(DateTime(_fixedNow.year, _fixedNow.month, _fixedNow.day))),
  appLocationProvider.overrideWith(
    (ref) async => const AppLocation(
      latitude: 30.0444,
      longitude: 31.2357,
      isFallback: false,
    ),
  ),
  lastReadProvider.overrideWith(
    (ref) => const QuranLastRead(surahName: 'البقرة', page: 25),
  ),
];

Widget _homeHarness(ThemeData theme) {
  return ProviderScope(
    overrides: _overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: const HomePage(),
        bottomNavigationBar: AppNavBar(currentIndex: 0, onTap: (_) {}),
      ),
    ),
  );
}

void main() {
  setUpAll(_loadFonts);

  for (final mode in <String>['light', 'dark', 'light360']) {
    testWidgets('home $mode', (tester) async {
      // 1179×2556 = تليفون عادي، و 1080×1920@3 = 360dp عرض (أصغر شاشة مدعومة).
      tester.view.physicalSize = mode == 'light360'
          ? const Size(1080, 1920)
          : const Size(1179, 2556);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _homeHarness(mode == 'dark' ? AppTheme.dark : AppTheme.light),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/home_$mode.png'),
      );
    });
  }

}
