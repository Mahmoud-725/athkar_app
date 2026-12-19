import 'package:athkar_app/core/providers/clock_providers.dart';
import 'package:athkar_app/features/memorization/domain/plan_models.dart';
import 'package:athkar_app/features/memorization/providers/plan_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kToday = '2026-12-18';

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWith(
        (ref) => Stream<DateTime>.value(DateTime(2026, 12, 18, 9)),
      ),
      // اليوم مثبّت صريح: قبل كده كان بيتاخد من الساعة الحقيقية لو الـ stream
      // ما زقش القيمة بعد، فالاختبار كان بيفشل بعد نص الليل.
      planTodayProvider.overrideWithValue(kToday),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _settle(ProviderContainer container) async {
  // استنى فهرس القرآن يتحمّل.
  await container.read(quranIndexProvider.future);
  await container.read(planProvider.future);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('بدء خطة ثم تعليم الورد والمراجعة', () async {
    final container = _container();
    await _settle(container);
    final notifier = container.read(planProvider.notifier);

    await notifier.startPlan(
      const MemorizationPlan(startVerse: 0, endVerse: 0, days: 30),
    );
    var state = container.read(planProvider).value!;
    expect(state.plan.active, isTrue);
    expect(state.plan.startDate, kToday);

    final engine = container.read(planEngineProvider)!;
    final pieces = engine.pieces(state.plan);
    expect(pieces.length, 30);
    final today = engine.today(state.plan, state.log, kToday);
    expect(today.idx, 0);
    expect(engine.cntDone(state.plan, state.log), 0);

    await notifier.toggleBit(DayLog.memorizedBit);
    state = container.read(planProvider).value!;
    expect(state.log[kToday]!.bits, DayLog.memorizedBit);
    // بلا مراجعة اليوم مش بيتحسب مكتمل، والمراجعة مفعّلة في الخطة دي؟ لأ.
    expect(engine.cntDone(state.plan, state.log), 1);

    await notifier.toggleBit(DayLog.memorizedBit);
    state = container.read(planProvider).value!;
    expect(state.log[kToday], isNull);
  });

  test('مودال الأيام الفايتة يحفظ الاختيار', () async {
    final container = _container();
    await _settle(container);
    final notifier = container.read(planProvider.notifier);
    await notifier.startPlan(
      const MemorizationPlan(
        startVerse: 0,
        endVerse: 0,
        days: 30,
        startDate: '2026-12-15',
      ),
    );
    var state = container.read(planProvider).value!;
    expect(state.plan.missedAsked, isFalse);
    await notifier.setMissedPolicy(MissedPolicy.post);
    state = container.read(planProvider).value!;
    expect(state.plan.missedPolicy, MissedPolicy.post);
    expect(state.plan.missedAsked, isTrue);
  });

  test('إنهاء الخطة واسترجاع خطة من الأرشيف', () async {
    final container = _container();
    await _settle(container);
    final notifier = container.read(planProvider.notifier);

    await notifier.startPlan(
      const MemorizationPlan(startVerse: 0, endVerse: 0, days: 30),
    );
    await notifier.toggleBit(DayLog.memorizedBit);
    await notifier.endPlan();
    var state = container.read(planProvider).value!;
    expect(state.plan.active, isFalse);
    expect(state.log, isEmpty);

    // خطة جديدة بتأرشف اللي قبلها لو كانت شغالة، وهنا مفيش.
    await notifier.startPlan(
      const MemorizationPlan(
        startVerse: 0,
        endVerse: 0,
        days: 60,
        startDate: kToday,
      ),
    );
    state = container.read(planProvider).value!;
    expect(container.read(planEngineProvider)!.pieces(state.plan).length, 60);

    // خطة تالتة بتأرشف التانية.
    await notifier.startPlan(
      const MemorizationPlan(startVerse: 0, endVerse: 0, days: 7),
    );
    state = container.read(planProvider).value!;
    expect(state.archive.length, 1);
    expect(state.archive.first.total, 60);
    expect(state.archive.first.done, 0);

    await notifier.restoreFromArchive(0);
    state = container.read(planProvider).value!;
    expect(container.read(planEngineProvider)!.pieces(state.plan).length, 60);
    expect(state.archive.length, 1); // الخطة ٧ أيام اتأرشفت مكانها
  });

  test('التعديل بيحافظ على السجل لو النطاق والمدة ما اتغيروش', () async {
    final container = _container();
    await _settle(container);
    final notifier = container.read(planProvider.notifier);
    await notifier.startPlan(
      const MemorizationPlan(startVerse: 0, endVerse: 0, days: 30),
    );
    await notifier.toggleBit(DayLog.memorizedBit);

    var state = container.read(planProvider).value!;
    final engine = container.read(planEngineProvider)!;
    final today = engine.today(state.plan, state.log, kToday);
    final keepVerse = today.piece!.first.start;

    await notifier.editPlan(state.plan, keepVerse: keepVerse);
    state = container.read(planProvider).value!;
    expect(state.log[kToday], isNotNull);
    expect(state.log[kToday]!.bits, DayLog.memorizedBit);
  });
}
