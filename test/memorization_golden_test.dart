@Tags(<String>['golden'])
library;

import 'package:athkar_app/core/providers/clock_providers.dart';
import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/home/widgets/today_wird_card.dart';
import 'package:athkar_app/features/memorization/domain/plan_engine.dart';
import 'package:athkar_app/features/memorization/domain/plan_models.dart';
import 'package:athkar_app/features/memorization/domain/quran_index.dart';
import 'package:athkar_app/features/memorization/memorization_page.dart';
import 'package:athkar_app/features/memorization/plan_history_page.dart';
import 'package:athkar_app/features/memorization/plan_setup_page.dart';
import 'package:athkar_app/features/memorization/providers/plan_providers.dart';
import 'package:athkar_app/features/memorization/widgets/picker_sheet.dart';
import 'package:athkar_app/features/memorization/widgets/plan_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'demo_plan.dart';
import 'test_fonts.dart';

const String kToday = '2026-12-18';

Widget _app(Widget child, MemorizationState state, ThemeData theme) {
  return ProviderScope(
    overrides: [
      planProvider.overrideWith(() => FixedPlanNotifier(state)),
      clockProvider.overrideWith(
        (ref) => Stream<DateTime>.value(DateTime(2026, 12, 18, 20, 30)),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: child,
    ),
  );
}

void main() {
  setUpAll(loadTestFonts);

  Future<void> render(
    WidgetTester tester, {
    required String name,
    required Widget child,
    required MemorizationState state,
    ThemeData? theme,
    int settleRounds = 24,
    double scrollBy = 0,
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

    await tester.pumpWidget(_app(child, state, theme ?? AppTheme.light));
    for (var i = 0; i < settleRounds; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    if (scrollBy != 0) {
      final scrollable = find.byType(Scrollable).last;
      await tester.drag(scrollable, Offset(0, -scrollBy));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  Widget card() => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(top: 16, bottom: 24),
        children: <Widget>[
          TodayWirdCard(onOpenPlan: () {}, onOpenSetup: () {}),
        ],
      ),
    ),
  );

  Future<MemorizationState> stateFor(String name) async {
    final index = await QuranIndex.load();
    switch (name) {
      case 'card_none':
        return const MemorizationState();
      case 'card_waiting':
        return demoWaitingState(index, today: kToday);
      case 'card_complete':
        return demoCompleteState(index, today: kToday);
      case 'card_marked':
        return demoMarkedState(index, today: kToday);
      default:
        return demoActiveState(index, today: kToday);
    }
  }

  /// خطة بدأت قبل ٦ أيام وفيه ٤ أيام فايتة، عشان مودال «فاتك الورد» يطلع.
  Future<MemorizationState> missedState() async {
    final index = await QuranIndex.load();
    final plan = demoPlan(index, today: kToday).copyWith(
      startDate: PlanEngine.addDays(kToday, -6),
      missedAsked: false,
    );
    return MemorizationState(
      plan: plan,
      log: <String, DayLog>{
        PlanEngine.addDays(kToday, -3): const DayLog(
          bits: 3,
          reviewRequired: true,
        ),
        PlanEngine.addDays(kToday, -2): const DayLog(
          bits: 3,
          reviewRequired: true,
        ),
      },
    );
  }

  for (final name in <String>[
    'card_none',
    'card_waiting',
    'card_active',
    'card_marked',
    'card_complete',
  ]) {
    testWidgets('$name light', (tester) async {
      await render(
        tester,
        name: 'mem_${name}_light',
        child: card(),
        state: await stateFor(name),
      );
    });
    testWidgets('$name dark', (tester) async {
      await render(
        tester,
        name: 'mem_${name}_dark',
        child: card(),
        state: await stateFor(name),
        theme: AppTheme.dark,
      );
    });
  }

  testWidgets('plan light', (tester) async {
    await render(
      tester,
      name: 'mem_plan_light',
      child: const MemorizationPage(),
      state: await stateFor('card_active'),
    );
  });

  testWidgets('plan dark', (tester) async {
    await render(
      tester,
      name: 'mem_plan_dark',
      child: const MemorizationPage(),
      state: await stateFor('card_active'),
      theme: AppTheme.dark,
    );
  });

  testWidgets('plan marked light', (tester) async {
    await render(
      tester,
      name: 'mem_plan_marked_light',
      child: const MemorizationPage(),
      state: await stateFor('card_marked'),
    );
  });

  testWidgets('plan marked dark', (tester) async {
    await render(
      tester,
      name: 'mem_plan_marked_dark',
      child: const MemorizationPage(),
      state: await stateFor('card_marked'),
      theme: AppTheme.dark,
    );
  });

  testWidgets('setup light', (tester) async {
    await render(
      tester,
      name: 'mem_setup_light',
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إعداد الخطة'),
          leading: const PlanBackButton(fallbackLocation: '/memorization'),
        ),
        body: const PlanSetupView(),
      ),
      state: const MemorizationState(),
    );
  });

  testWidgets('setup dark', (tester) async {
    await render(
      tester,
      name: 'mem_setup_dark',
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إعداد الخطة'),
          leading: const PlanBackButton(fallbackLocation: '/memorization'),
        ),
        body: const PlanSetupView(),
      ),
      state: const MemorizationState(),
      theme: AppTheme.dark,
    );
  });


  testWidgets('plan bottom light', (tester) async {
    await render(
      tester,
      name: 'mem_plan_bottom_light',
      child: const MemorizationPage(),
      state: await stateFor('card_active'),
      scrollBy: 1400,
    );
  });

  testWidgets('plan bottom dark', (tester) async {
    await render(
      tester,
      name: 'mem_plan_bottom_dark',
      child: const MemorizationPage(),
      state: await stateFor('card_active'),
      theme: AppTheme.dark,
      scrollBy: 1400,
    );
  });

  /// وسط شاشة الإعداد: كارت «المراجعة اليومية» وكارت «لو فات يوم» والمسافة بينهم.
  testWidgets('setup mid light', (tester) async {
    await render(
      tester,
      name: 'mem_setup_mid_light',
      child: Scaffold(
        appBar: AppBar(title: const Text('إعداد الخطة')),
        body: const PlanSetupView(),
      ),
      state: const MemorizationState(),
      scrollBy: 760,
    );
  });

  testWidgets('setup mid dark', (tester) async {
    await render(
      tester,
      name: 'mem_setup_mid_dark',
      child: Scaffold(
        appBar: AppBar(title: const Text('إعداد الخطة')),
        body: const PlanSetupView(),
      ),
      state: const MemorizationState(),
      scrollBy: 760,
      theme: AppTheme.dark,
    );
  });

  testWidgets('setup bottom light', (tester) async {
    await render(
      tester,
      name: 'mem_setup_bottom_light',
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إعداد الخطة'),
          leading: const PlanBackButton(fallbackLocation: '/memorization'),
        ),
        body: const PlanSetupView(),
      ),
      state: const MemorizationState(),
      scrollBy: 1600,
    );
  });

  testWidgets('setup bottom dark', (tester) async {
    await render(
      tester,
      name: 'mem_setup_bottom_dark',
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إعداد الخطة'),
          leading: const PlanBackButton(fallbackLocation: '/memorization'),
        ),
        body: const PlanSetupView(),
      ),
      state: const MemorizationState(),
      theme: AppTheme.dark,
      scrollBy: 1600,
    );
  });


  Future<void> renderSheet(
    WidgetTester tester, {
    required String name,
    ThemeData? theme,
    String? query,
    bool scrollEnd = false,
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
    final themeData = theme ?? AppTheme.light;
    await tester.pumpWidget(
      _app(
        Stack(
          children: <Widget>[
            Scaffold(
              appBar: AppBar(
                title: const Text('إعداد الخطة'),
                leading: const PlanBackButton(
                  fallbackLocation: '/memorization',
                ),
              ),
              body: const PlanSetupView(),
            ),
            // شريط تبويبات وهمي بنفس المقاسات، عشان الرندر يبان فيه
            // إن آخر عناصر الشيت بقت فوقه مش تحته.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 64 + 12 + 16,
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                decoration: BoxDecoration(
                  color: themeData.colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: themeData.colorScheme.outlineVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
        const MemorizationState(),
        themeData,
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    // بنزحلق الفورم لفوق شوية عشان الشريط الوهمي ميبقاش فوق خانة الاختيار.
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -320));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.tap(find.byType(PickerField<int>).first);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    if (query != null) {
      await tester.enterText(find.byType(TextField).last, query);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }
    if (scrollEnd) {
      // آخر الشيت: عشان نتأكد إن آخر السور (١١٣، ١١٤) بقت فوق الشريط.
      await tester.scrollUntilVisible(
        find.textContaining('الناس'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }


  /// رندر الإعداد جوه هيكل التطبيق (شريط تبويبات عائم فوق المحتوى) بعد التمرير
  /// لآخر الصفحة، عشان نتأكد إن زر الحفظ مش تحت الشريط.
  Future<void> renderSetupInShell(
    WidgetTester tester, {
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
    final themeData = theme ?? AppTheme.light;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Stack(
            children: <Widget>[
              Scaffold(
                appBar: AppBar(
                  title: const Text('إعداد الخطة'),
                  leading: const PlanBackButton(
                    fallbackLocation: '/memorization',
                  ),
                ),
                body: const PlanSetupView(),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 64 + 12 + 16,
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  decoration: BoxDecoration(
                    color: themeData.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: themeData.colorScheme.outlineVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const MemorizationState(),
        themeData,
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    final scrollable = find.byType(Scrollable).last;
    await tester.drag(scrollable, const Offset(0, -4000));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('setup in shell light', (tester) async {
    await renderSetupInShell(tester, name: 'mem_setup_shell_light');
  });

  testWidgets('setup in shell dark', (tester) async {
    await renderSetupInShell(
      tester,
      name: 'mem_setup_shell_dark',
      theme: AppTheme.dark,
    );
  });


  testWidgets('history light', (tester) async {
    await render(
      tester,
      name: 'mem_history_light',
      child: const PlanHistoryPage(),
      state: await stateFor('card_active'),
    );
  });

  testWidgets('history dark', (tester) async {
    await render(
      tester,
      name: 'mem_history_dark',
      child: const PlanHistoryPage(),
      state: await stateFor('card_active'),
      theme: AppTheme.dark,
    );
  });

  testWidgets('history empty light', (tester) async {
    await render(
      tester,
      name: 'mem_history_empty_light',
      child: const PlanHistoryPage(),
      state: const MemorizationState(),
    );
  });

  testWidgets('picker sheet light', (tester) async {
    await renderSheet(tester, name: 'mem_sheet_light');
  });

  testWidgets('picker sheet dark', (tester) async {
    await renderSheet(tester, name: 'mem_sheet_dark', theme: AppTheme.dark);
  });

  testWidgets('picker sheet search light', (tester) async {
    await renderSheet(tester, name: 'mem_sheet_search_light', query: 'بقرة');
  });

  testWidgets('picker sheet end light', (tester) async {
    await renderSheet(
      tester,
      name: 'mem_sheet_end_light',
      scrollEnd: true,
    );
  });

  testWidgets('picker sheet end dark', (tester) async {
    await renderSheet(
      tester,
      name: 'mem_sheet_end_dark',
      scrollEnd: true,
      theme: AppTheme.dark,
    );
  });

  testWidgets('missed dialog light', (tester) async {
    await render(
      tester,
      name: 'mem_missed_light',
      child: const MemorizationPage(),
      state: await missedState(),
      settleRounds: 40,
    );
  });


  testWidgets('missed dialog dark', (tester) async {
    await render(
      tester,
      name: 'mem_missed_dark',
      child: const MemorizationPage(),
      state: await missedState(),
      theme: AppTheme.dark,
      settleRounds: 40,
    );
  });

  // قايمة الأيام: السكرول ده بيوقّف على أول الأيام اللي فيها النهارده.
  testWidgets('days light', (tester) async {
    await render(
      tester,
      name: 'mem_days_light',
      child: const MemorizationPage(),
      state: await stateFor('card_active'),
      scrollBy: 1100,
    );
  });

  testWidgets('days dark', (tester) async {
    await render(
      tester,
      name: 'mem_days_dark',
      child: const MemorizationPage(),
      state: await stateFor('card_active'),
      theme: AppTheme.dark,
      scrollBy: 1100,
    );
  });

  testWidgets('days2 light', (tester) async {
    await render(
      tester,
      name: 'mem_days2_light',
      child: const MemorizationPage(),
      state: await stateFor('card_active'),
      scrollBy: 1250,
    );
  });

  testWidgets('days2 dark', (tester) async {
    await render(
      tester,
      name: 'mem_days2_dark',
      child: const MemorizationPage(),
      state: await stateFor('card_active'),
      theme: AppTheme.dark,
      scrollBy: 1250,
    );
  });

  // نفس القايمة بس فيه يوم مكتمل، عشان دايرة اليوم المكتمل تبان.
  testWidgets('days done light', (tester) async {
    final base = demoActiveState(await QuranIndex.load(), today: kToday);
    final log = <String, DayLog>{
      ...base.log,
      PlanEngine.addDays(kToday, -1): const DayLog(
        bits: 3,
        reviewRequired: true,
      ),
    };
    await render(
      tester,
      name: 'mem_days_done_light',
      child: const MemorizationPage(),
      state: MemorizationState(plan: base.plan, log: log),
      scrollBy: 1100,
    );
  });

  testWidgets('days done dark', (tester) async {
    final base = demoActiveState(await QuranIndex.load(), today: kToday);
    final log = <String, DayLog>{
      ...base.log,
      PlanEngine.addDays(kToday, -1): const DayLog(
        bits: 3,
        reviewRequired: true,
      ),
    };
    await render(
      tester,
      name: 'mem_days_done_dark',
      child: const MemorizationPage(),
      state: MemorizationState(plan: base.plan, log: log),
      theme: AppTheme.dark,
      scrollBy: 1100,
    );
  });
}
