@Tags(<String>['golden'])
library;

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/adhkar/domain/dhikr.dart';
import 'package:athkar_app/features/adhkar/providers/adhkar_providers.dart';
import 'package:athkar_app/features/home/widgets/adhkar_pair_cards.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_fonts.dart';

/// أذكار تجريبية للرندر بس: ٣٠ في كل مجموعة زي الأصل.
List<Dhikr> _items(String prefix, int count) => <Dhikr>[
  for (var i = 0; i < count; i++)
    Dhikr(
      id: '$prefix-$i',
      text: 'ذكر تجريبي ${i + 1}',
      repeat: 1,
      reference: '',
    ),
];

/// عدّادات مثبّتة: ١٢ من الصباح مكتملة، والمساء لسه فاضي.
class _FixedCounts extends DhikrCounterNotifier {
  _FixedCounts(this.seed);

  final Map<String, int> seed;

  @override
  Map<String, int> build() => seed;
}

Widget _harness(ThemeData theme, {int morningDone = 12}) {
  return ProviderScope(
    overrides: [
      adhkarDataProvider.overrideWith(
        (ref) async => <AdhkarCollection>[
          AdhkarCollection(
            period: AdhkarPeriod.morning,
            items: _items('m', 30),
          ),
          AdhkarCollection(
            period: AdhkarPeriod.evening,
            items: _items('e', 30),
          ),
        ],
      ),
      dhikrCountsProvider.overrideWith(
        () => _FixedCounts(<String, int>{
          for (var i = 0; i < morningDone; i++) 'm-$i': 1,
        }),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(top: 24),
            children: const <Widget>[
              AdhkarPairCards(),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadTestFonts);

  Future<void> shoot(
    WidgetTester tester,
    ThemeData theme,
    String name, {
    int morningDone = 12,
  }) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(theme, morningDone: morningDone));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('home adhkar pair light', (tester) async {
    await shoot(tester, AppTheme.light, 'home_adhkar_pair_light');
  });

  testWidgets('home adhkar pair dark', (tester) async {
    await shoot(tester, AppTheme.dark, 'home_adhkar_pair_dark');
  });

  testWidgets('home adhkar pair done light', (tester) async {
    await shoot(
      tester,
      AppTheme.light,
      'home_adhkar_pair_done_light',
      morningDone: 30,
    );
  });

  testWidgets('home adhkar pair done dark', (tester) async {
    await shoot(
      tester,
      AppTheme.dark,
      'home_adhkar_pair_done_dark',
      morningDone: 30,
    );
  });
}
