@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/about/about_page.dart';
import 'package:athkar_app/features/settings/settings_page.dart';
import 'package:athkar_app/features/prayer/providers/prayer_providers.dart';

import 'test_fonts.dart';

Widget _harness(ThemeData theme, Widget home) {
  return ProviderScope(
    overrides: [
      appLocationProvider.overrideWith(
        (ref) async => const AppLocation(
          latitude: 30.0444,
          longitude: 31.2357,
          isFallback: true,
          label: 'القاهرة',
        ),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home,
    ),
  );
}

void main() {
  setUpAll(loadTestFonts);

  Future<void> shoot(
    WidgetTester tester,
    ThemeData theme,
    Widget page,
    String name,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(theme, page));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('about light', (tester) async {
    await shoot(tester, AppTheme.light, const AboutPage(), 'about_light');
  });

  testWidgets('settings light', (tester) async {
    await shoot(tester, AppTheme.light, const SettingsPage(), 'settings_light');
  });
}
