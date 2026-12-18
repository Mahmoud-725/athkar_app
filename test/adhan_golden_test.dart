@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/adhan/adhan_settings_page.dart';
import 'package:athkar_app/features/adhan/domain/adhan_settings.dart';
import 'package:athkar_app/features/adhan/providers/adhan_providers.dart';
import 'package:athkar_app/features/prayer/domain/prayer_models.dart';
import 'package:athkar_app/features/prayer/providers/prayer_providers.dart';

import 'test_fonts.dart';

final DateTime _fixedNow = DateTime(2026, 12, 17, 15, 30);

class _FixedAdhanSettings extends AdhanSettingsNotifier {
  @override
  AdhanSettings build() => AdhanSettings.defaults().withOverride(
    PrayerSlot.fajr,
    const PrayerAlert(mode: AdhanMode.silent, preMinutes: 10),
  );
}

/// نفس الإعدادات بس المفتاح العام شغّال، عشان نشوف كارت الافتراضي
/// وكروت الصلوات.
class _EnabledAdhanSettings extends AdhanSettingsNotifier {
  @override
  AdhanSettings build() => AdhanSettings.defaults()
      .withMaster(true)
      .withOverride(
        PrayerSlot.fajr,
        const PrayerAlert(mode: AdhanMode.silent, preMinutes: 10),
      );
}

Widget _harness(ThemeData theme, {bool enabled = false}) {
  return ProviderScope(
    overrides: [
      clockProvider.overrideWith((ref) => Stream<DateTime>.value(_fixedNow)),
      todayProvider.overrideWith((ref) => Stream<DateTime>.value(DateTime(_fixedNow.year, _fixedNow.month, _fixedNow.day))),
      appLocationProvider.overrideWith(
        (ref) async => const AppLocation(
          latitude: 30.0444,
          longitude: 31.2357,
          isFallback: false,
        ),
      ),
      adhanSettingsProvider.overrideWith(
        enabled ? _EnabledAdhanSettings.new : _FixedAdhanSettings.new,
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const AdhanSettingsPage(),
    ),
  );
}

void main() {
  setUpAll(loadTestFonts);

  Future<void> shoot(
    WidgetTester tester,
    ThemeData theme,
    String name, {
    bool enabled = false,
  }) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(theme, enabled: enabled));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('adhan settings light', (tester) async {
    await shoot(tester, AppTheme.light, 'adhan_light');
  });

  testWidgets('adhan settings dark', (tester) async {
    await shoot(tester, AppTheme.dark, 'adhan_dark');
  });

  testWidgets('adhan settings enabled light', (tester) async {
    await shoot(tester, AppTheme.light, 'adhan_enabled_light', enabled: true);
  });
}
