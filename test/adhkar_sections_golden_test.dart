@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/adhkar/adhkar_page.dart';
import 'package:athkar_app/features/adhkar/domain/dhikr.dart';
import 'package:athkar_app/features/adhkar/data/adhkar_repository.dart';
import 'package:athkar_app/features/adhkar/providers/adhkar_providers.dart';

import 'test_fonts.dart';

/// بينثبّت القسم المختار قبل ما الشاشة تتبني.
class _FixedPeriod extends AdhkarPeriodNotifier {
  _FixedPeriod(this.period);
  final AdhkarPeriod period;

  @override
  AdhkarPeriod build() => period;
}

/// المحتوى الحقيقي من assets/adhkar/adhkar.json، بيتحمّل مرة واحدة في
/// setUpAll (بـ async حقيقي) وبعدها بيتحقن، فالرندر ثابت وبيعكس الملف.
List<AdhkarCollection> _realCollections = const <AdhkarCollection>[];

Widget _harness(AdhkarPeriod period, ThemeData theme) {
  return ProviderScope(
    overrides: [
      adhkarDataProvider.overrideWith((ref) async => _realCollections),
      adhkarPeriodProvider.overrideWith(() => _FixedPeriod(period)),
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
  setUpAll(() async {
    await loadTestFonts();
    _realCollections = await const AdhkarRepository().load();
  });

  Future<void> render(
    WidgetTester tester, {
    required AdhkarPeriod period,
    required String name,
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

    await tester.pumpWidget(_harness(period, theme ?? AppTheme.light));
    // بنلفّ لحد ما مؤشر التحميل يختفي (البيانات بتيجي من future).
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final period in AdhkarPeriod.values) {
    testWidgets('adhkar section ${period.storageKey}', (tester) async {
      await render(
        tester,
        period: period,
        name: 'adhkar_section_${period.storageKey}',
      );
    });
  }

  testWidgets('adhkar section morning dark', (tester) async {
    await render(
      tester,
      period: AdhkarPeriod.morning,
      name: 'adhkar_section_morning_dark',
      theme: AppTheme.dark,
    );
  });
}
