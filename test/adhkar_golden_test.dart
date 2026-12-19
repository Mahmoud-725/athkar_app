@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/adhkar/adhkar_page.dart';
import 'package:athkar_app/features/adhkar/domain/adhkar_text_settings.dart';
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

/// عدّادات مثبّتة للرندر: بنتخطى التحميل من التخزين.
class _FixedCounts extends DhikrCounterNotifier {
  _FixedCounts(this.seed);

  final Map<String, int> seed;

  @override
  Map<String, int> build() => seed;
}

/// إعداد خط مثبّت للرندر.
class _FixedTextSettings extends AdhkarTextSettingsNotifier {
  _FixedTextSettings(this.value);

  final AdhkarTextSettings value;

  @override
  AdhkarTextSettings build() => value;
}

Widget _harness(
  ThemeData theme, {
  Map<String, int> counts = const <String, int>{},
  AdhkarTextSettings textSettings = const AdhkarTextSettings(),
}) {
  return ProviderScope(
    overrides: [
      adhkarDataProvider.overrideWith((ref) async => _sampleCollections),
      dhikrCountsProvider.overrideWith(() => _FixedCounts(counts)),
      adhkarTextSettingsProvider.overrideWith(
        () => _FixedTextSettings(textSettings),
      ),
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

  Future<void> shootWith(
    WidgetTester tester,
    ThemeData theme,
    String name, {
    Map<String, int> counts = const <String, int>{},
  }) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(theme, counts: counts));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  Future<void> shootText(
    WidgetTester tester,
    ThemeData theme,
    String name,
    AdhkarTextSettings settings, {
    bool openSheet = false,
  }) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _harness(theme, textSettings: settings),
    );
    await tester.pumpAndSettle();
    if (openSheet) {
      await tester.tap(find.byTooltip('حجم الخط'));
      await tester.pumpAndSettle();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final theme in <String, ThemeData>{
    'light': AppTheme.light,
    'dark': AppTheme.dark,
  }.entries) {
    for (final size in AdhkarTextSize.values) {
      testWidgets('adhkar text ${size.name} ${theme.key}', (tester) async {
        await shootText(
          tester,
          theme.value,
          'adhkar_text_${size.name}_${theme.key}',
          AdhkarTextSettings(size: size),
        );
      });
    }
    testWidgets('adhkar text sheet ${theme.key}', (tester) async {
      await shootText(
        tester,
        theme.value,
        'adhkar_text_sheet_${theme.key}',
        const AdhkarTextSettings(size: AdhkarTextSize.large, bold: true),
        openSheet: true,
      );
    });
  }

  testWidgets('adhkar light', (tester) async {
    await shoot(tester, AppTheme.light, 'adhkar_light');
  });

  testWidgets('adhkar dark', (tester) async {
    await shoot(tester, AppTheme.dark, 'adhkar_dark');
  });

  // حالات العدّاد: فاضي / في النص / مكتمل ✓
  const empty = <String, int>{};
  const mid = <String, int>{'sample-1': 2, 'sample-2': 4};
  const done = <String, int>{'sample-1': 3, 'sample-2': 10};

  for (final entry in <String, Map<String, int>>{
    'empty': empty,
    'mid': mid,
    'done': done,
  }.entries) {
    testWidgets('counter ${entry.key} light', (tester) async {
      await shootWith(
        tester,
        AppTheme.light,
        'adhkar_counter_${entry.key}_light',
        counts: entry.value,
      );
    });
    testWidgets('counter ${entry.key} dark', (tester) async {
      await shootWith(
        tester,
        AppTheme.dark,
        'adhkar_counter_${entry.key}_dark',
        counts: entry.value,
      );
    });
  }
}
