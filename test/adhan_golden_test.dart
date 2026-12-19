@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/adhan/adhan_settings_page.dart';
import 'package:athkar_app/features/adhan/data/adhan_scheduler.dart';
import 'package:athkar_app/features/adhan/domain/adhan_settings.dart';
import 'package:athkar_app/features/adhan/providers/adhan_providers.dart';
import 'package:athkar_app/features/prayer/domain/prayer_models.dart';
import 'package:athkar_app/features/prayer/providers/prayer_providers.dart';

import 'test_fonts.dart';

import 'fake_location.dart';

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

class _FixedStatus extends AdhanScheduleStatusNotifier {
  _FixedStatus(this.result);

  final AdhanScheduleResult? result;

  @override
  AdhanScheduleResult? build() => result;
}

Widget _harness(
  ThemeData theme, {
  bool enabled = false,
  AdhanScheduleResult? status,
}) {
  return ProviderScope(
    overrides: [
      clockProvider.overrideWith((ref) => Stream<DateTime>.value(_fixedNow)),
      todayProvider.overrideWith((ref) => Stream<DateTime>.value(DateTime(_fixedNow.year, _fixedNow.month, _fixedNow.day))),
      appLocationProvider.overrideWith(
      () => FakeAppLocationNotifier(),
    ),
      adhanSettingsProvider.overrideWith(
        enabled ? _EnabledAdhanSettings.new : _FixedAdhanSettings.new,
      ),
      if (status != null)
        adhanScheduleStatusProvider.overrideWith(() => _FixedStatus(status)),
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
    AdhanScheduleResult? status,
  }) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(theme, enabled: enabled, status: status));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('adhan pre preview scrolled', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(AppTheme.light, enabled: true));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -560));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/adhan_pre_preview_light.png'),
    );
  });

  testWidgets('adhan settings light', (tester) async {
    await shoot(tester, AppTheme.light, 'adhan_light');
  });

  testWidgets('adhan settings dark', (tester) async {
    await shoot(tester, AppTheme.dark, 'adhan_dark');
  });

  testWidgets('adhan settings enabled light', (tester) async {
    await shoot(tester, AppTheme.light, 'adhan_enabled_light', enabled: true);
  });

  testWidgets('adhan schedule ok light', (tester) async {
    await shoot(
      tester,
      AppTheme.light,
      'adhan_schedule_ok_light',
      enabled: true,
      status: AdhanScheduleResult(
        scheduled: 7,
        adhanCount: 5,
        preCount: 2,
        inexact: 0,
        failed: 0,
        firstWhen: DateTime(2026, 12, 17, 16, 28),
        firstSlot: PrayerSlot.asr,
        firstIsPre: true,
        at: DateTime(2026, 12, 17, 15, 30),
      ),
    );
  });

  testWidgets('adhan schedule problem light', (tester) async {
    await shoot(
      tester,
      AppTheme.light,
      'adhan_schedule_problem_light',
      enabled: true,
      status: AdhanScheduleResult(
        scheduled: 0,
        inexact: 0,
        failed: 5,
        error: 'exact_alarms_not_permitted',
        at: DateTime(2026, 12, 17, 15, 30),
      ),
    );
  });

  testWidgets('adhan schedule problem dark', (tester) async {
    await shoot(
      tester,
      AppTheme.dark,
      'adhan_schedule_problem_dark',
      enabled: true,
      status: AdhanScheduleResult(
        scheduled: 0,
        inexact: 0,
        failed: 5,
        error: 'exact_alarms_not_permitted',
        at: DateTime(2026, 12, 17, 15, 30),
      ),
    );
  });
}
