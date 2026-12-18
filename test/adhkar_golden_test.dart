@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/adhkar/adhkar_page.dart';
import 'package:athkar_app/features/adhkar/domain/dhikr.dart';
import 'package:athkar_app/features/adhkar/providers/adhkar_providers.dart';

import 'test_fonts.dart';

/// بيانات عرض للاختبار بس — مش محتوى التطبيق النهائي.
const _sampleCollections = <AdhkarCollection>[
  AdhkarCollection(
    period: AdhkarPeriod.morning,
    items: <Dhikr>[
      Dhikr(
        id: 'sample-1',
        text: 'سبحان الله وبحمده.',
        repeat: 3,
        reference: 'مرجع تجريبي 1/ 1',
      ),
      Dhikr(
        id: 'sample-2',
        text: 'سبحان الله والحمد لله ولا إله إلا الله والله أكبر.\n'
            'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد.',
        repeat: 10,
        reference: 'مرجع تجريبي 2/ 2',
      ),
    ],
  ),
  AdhkarCollection(
    period: AdhkarPeriod.evening,
    items: <Dhikr>[
      Dhikr(
        id: 'sample-3',
        text: 'أستغفر الله.',
        repeat: 3,
        reference: 'مرجع تجريبي 3/ 3',
      ),
    ],
  ),
];

Widget _harness(ThemeData theme) {
  return ProviderScope(
    overrides: [
      adhkarDataProvider.overrideWith((ref) async => _sampleCollections),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const AdhkarPage(),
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

  testWidgets('adhkar light', (tester) async {
    await shoot(tester, AppTheme.light, 'adhkar_light');
  });

  testWidgets('adhkar dark', (tester) async {
    await shoot(tester, AppTheme.dark, 'adhkar_dark');
  });
}
