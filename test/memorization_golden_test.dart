@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/memorization/domain/memorization_models.dart';
import 'package:athkar_app/features/memorization/memorization_page.dart';
import 'package:athkar_app/features/memorization/providers/memorization_providers.dart';

import 'test_fonts.dart';

class _FixedMemorization extends MemorizationNotifier {
  @override
  MemorizationState build() => _state;
}

class _FixedReminder extends ReminderNotifier {
  @override
  ReminderSettings build() =>
      const ReminderSettings(enabled: true, hour: 20, minute: 0);
}

String _key(DateTime day) => MemorizationState.keyFor(day);

final _state = MemorizationState(
  plan: const MemorizationPlan(currentPage: 42, dailyTarget: 2),
  log: <String, int>{
    _key(DateTime.now()): 1,
    _key(DateTime.now().subtract(const Duration(days: 1))): 2,
    _key(DateTime.now().subtract(const Duration(days: 2))): 2,
    _key(DateTime.now().subtract(const Duration(days: 4))): 3,
  },
);

Widget _harness(ThemeData theme) {
  return ProviderScope(
    overrides: [
      memorizationProvider.overrideWith(_FixedMemorization.new),
      reminderProvider.overrideWith(_FixedReminder.new),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const MemorizationPage(),
    ),
  );
}

void main() {
  setUpAll(loadTestFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> shoot(WidgetTester tester, ThemeData theme, String name) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(theme));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('memorization light', (tester) async {
    await shoot(tester, AppTheme.light, 'memorization_light');
  });

  testWidgets('memorization dark', (tester) async {
    await shoot(tester, AppTheme.dark, 'memorization_dark');
  });
}
