import 'package:athkar_app/core/providers/clock_providers.dart';
import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/memorization/domain/plan_engine.dart';
import 'package:athkar_app/features/memorization/domain/plan_models.dart';
import 'package:athkar_app/features/memorization/domain/plan_text.dart';
import 'package:athkar_app/features/memorization/domain/quran_index.dart';
import 'package:athkar_app/features/memorization/memorization_page.dart';
import 'package:athkar_app/features/memorization/providers/plan_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'demo_plan.dart';

/// خطة زي خطة المستخدم: تنازلي من ص ١، ٧ أيام، ربع، مصحف الشمرلي،
/// مراجعة تنازلية من الناس ٦ للزمر ٧٥. أول ٣ أيام مكتملة.
Future<(MemorizationState, QuranIndex, PlanText)> userPlan() async {
  final index = await QuranIndex.load();
  final engine = PlanEngine(index);
  final start = index.verseIndexOf(38, 1);
  final seed = MemorizationPlan(
    active: true,
    edition: MushafEdition.shamerli,
    unit: PlanUnit.q1,
    direction: PlanDirection.desc,
    startVerse: start,
    endVerse: start,
    days: 7,
    startDate: '2026-12-19',
    reviewEnabled: true,
    reviewDirection: PlanDirection.desc,
    reviewStartVerse: index.verseIndexOf(114, 6),
    reviewEndVerse: index.verseIndexOf(39, 75),
    missedAsked: true,
  );
  final range = engine.planRange(seed);
  final plan = seed.copyWith(startVerse: range.start, endVerse: start);
  final log = <String, DayLog>{};
  for (var i = 0; i < 3; i++) {
    log[PlanEngine.addDays('2026-12-19', i)] = const DayLog(
      bits: 3,
      reviewRequired: true,
    );
  }
  return (MemorizationState(plan: plan, log: log), index, PlanText(index));
}

void main() {
  testWidgets('قايمة الأيام: كارت لكل يوم بأرقام وتواريخ فريدة', (tester) async {
    const dpr = 3.0;
    tester.view.devicePixelRatio = dpr;
    tester.view.physicalSize = const Size(1080, 6300);
    tester.view.padding = const FakeViewPadding(top: 24 * dpr, bottom: 48 * dpr);
    tester.view.viewPadding = const FakeViewPadding(
      top: 24 * dpr,
      bottom: 48 * dpr,
    );
    addTearDown(tester.view.reset);

    final (state, index, text) = await userPlan();
    final plan = state.plan;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          planProvider.overrideWith(() => FixedPlanNotifier(state)),
          clockProvider.overrideWith(
            (ref) => Stream<DateTime>.value(DateTime(2026, 12, 22, 20, 30)),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: const Locale('ar'),
          supportedLocales: const <Locale>[Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const MemorizationPage(),
        ),
      ),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }

    final days = plan.days;
    expect(days, 7);

    // ١) عدد كروت الأيام = عدد أيام الخطة بالظبط.
    final cards = find.byWidgetPredicate(
      (Widget w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('plan-day-') &&
          !(w.key! as ValueKey<String>).value.startsWith('plan-day-num-'),
    );
    expect(cards.evaluate().length, days, reason: 'كارت لكل يوم، لا زيادة ولا نقص');

    // ٢) أرقام الأيام ١..٧ كل واحد مرة واحدة.
    final numbers = <String>{};
    for (var j = 1; j <= days; j++) {
      final finder = find.byKey(ValueKey<String>('plan-day-num-$j'));
      expect(finder, findsOneWidget, reason: 'رقم اليوم $j لازم يظهر مرة واحدة');
      final widget = tester.widget<Text>(finder);
      expect(widget.data, PlanText.ad('$j'));
      expect(numbers.add(widget.data!), isTrue, reason: 'رقم مكرر: ${widget.data}');
    }
    expect(numbers.length, days);

    // ٣) تواريخ الأيام مختلفة، وتاريخ كل يوم جوّه كارته.
    final dates = <String>{};
    for (var j = 0; j < days; j++) {
      final iso = PlanEngine.addDays('2026-12-19', j);
      final label = text.date(iso);
      expect(dates.add(label), isTrue, reason: 'تاريخ مكرر: $label');
      expect(
        find.descendant(
          of: find.byKey(ValueKey<String>('plan-day-${j + 1}')),
          matching: find.textContaining(label),
        ),
        findsOneWidget,
        reason: 'يوم ${j + 1} لازم يعرض تاريخ $label مرة واحدة',
      );
    }
    expect(dates.length, days);

    // ٤) كل كارت فيه بلوك حفظ واحد وبلوك مراجعة واحد — مفيش كارت مدموج.
    expect(find.textContaining('ورد الحفظ'), findsNWidgets(days));
    expect(find.textContaining('ورد المراجعة'), findsNWidgets(days));

    // ٥) نصوص المراجعة التنازلية بتبدأ من أول آية مقروءة.
    expect(index.ayahOf(index.verseIndexOf(114, 6)), 6);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('plan-day-1')),
        matching: find.textContaining('من سورة الناس آية 6 إلى سورة عبس آية 1'),
      ),
      findsOneWidget,
      reason: 'يوم ١ مراجعته لازم تبدأ من الناس ٦',
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('plan-day-4')),
        matching: find.textContaining(
          'من سورة الممتحنة آية 6 إلى سورة الرحمن آية 1',
        ),
      ),
      findsOneWidget,
      reason: 'يوم ٤ مراجعته لازم تبدأ من الممتحنة ٦',
    );
  });
}
