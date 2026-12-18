@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/prayer/prayer_times_page.dart';
import 'package:athkar_app/features/prayer/providers/prayer_providers.dart';

import 'test_fonts.dart';

/// وقت ثابت: الخميس 17 ديسمبر 2026، 3:30 العصر بتوقيت القاهرة.
final DateTime _fixedNow = DateTime(2026, 12, 17, 15, 30);

final _overrides = [
  clockProvider.overrideWith((ref) => Stream<DateTime>.value(_fixedNow)),
  todayProvider.overrideWith((ref) => Stream<DateTime>.value(DateTime(_fixedNow.year, _fixedNow.month, _fixedNow.day))),
  appLocationProvider.overrideWith(
    (ref) async => const AppLocation(
      latitude: 30.0444,
      longitude: 31.2357,
      isFallback: false,
    ),
  ),
];

Widget _harness(ThemeData theme) {
  return ProviderScope(
    overrides: _overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const PrayerTimesPage(),
    ),
  );
}

void main() {
  setUpAll(loadTestFonts);

  Future<void> shoot(WidgetTester tester, ThemeData theme, String name) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(theme));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('prayer light', (tester) async {
    await shoot(tester, AppTheme.light, 'prayer_light');
  });

  testWidgets('prayer dark', (tester) async {
    await shoot(tester, AppTheme.dark, 'prayer_dark');
  });

  testWidgets('prayer settings sheet', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(AppTheme.light));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/prayer_settings.png'),
    );
  });
}
