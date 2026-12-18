@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/prayer/providers/prayer_providers.dart';
import 'package:athkar_app/features/settings/settings_page.dart';

import 'fake_location.dart';
import 'test_fonts.dart';

Widget _harness(ThemeData theme, {required bool fallback}) {
  return ProviderScope(
    overrides: [
      appLocationProvider.overrideWith(
        () => FakeAppLocationNotifier(
          label: fallback ? 'القاهرة' : 'شبرا الخيمة',
          fallback: fallback,
        ),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const SettingsPage(),
    ),
  );
}

void main() {
  setUpAll(loadTestFonts);

  Future<void> render(
    WidgetTester tester, {
    required String name,
    required bool fallback,
    ThemeData? theme,
  }) async {
    const dpr = 3.0;
    tester.view.devicePixelRatio = dpr;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.padding = const FakeViewPadding(top: 24 * dpr, bottom: 48 * dpr);
    tester.view.viewPadding = const FakeViewPadding(
      top: 24 * dpr,
      bottom: 48 * dpr,
    );
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_harness(theme ?? AppTheme.light, fallback: fallback));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('settings with device location', (tester) async {
    await render(tester, name: 'settings_light', fallback: false);
  });

  testWidgets('settings with cairo fallback', (tester) async {
    await render(tester, name: 'settings_light_fallback', fallback: true);
  });

  testWidgets('settings dark', (tester) async {
    await render(
      tester,
      name: 'settings_dark',
      fallback: false,
      theme: AppTheme.dark,
    );
  });
}
