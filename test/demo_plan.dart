import 'package:athkar_app/features/memorization/domain/plan_engine.dart';
import 'package:athkar_app/features/memorization/domain/plan_models.dart';
import 'package:athkar_app/features/memorization/domain/quran_index.dart';
import 'package:athkar_app/features/memorization/providers/plan_providers.dart';

/// خطة عرض واقعية للرندرات: ٣٠ يوم من الفاتحة ١ بمراجعة على الجزء الأول،
/// بدأت قبل ٤ أيام، وأول ٣ أيام مكتملة.
MemorizationPlan demoPlan(
  QuranIndex index, {
  required String today,
  int days = 30,
  bool active = true,
}) {
  final plan = MemorizationPlan(
    active: active,
    edition: MushafEdition.madinah,
    unit: PlanUnit.q1,
    direction: PlanDirection.asc,
    startVerse: index.verseIndexOf(1, 1),
    endVerse: index.verseIndexOf(1, 1),
    days: days,
    startDate: PlanEngine.addDays(today, -4),
    reviewEnabled: true,
    reviewStartVerse: index.verseIndexOf(1, 1),
    reviewEndVerse: index.verseIndexOf(2, 141),
    missedAsked: true,
  );
  // النهاية بتتحسب من البداية + المدة زي pzSave.
  final engine = PlanEngine(index);
  final range = engine.planRange(plan);
  return plan.copyWith(startVerse: range.start, endVerse: range.end);
}

MemorizationState demoActiveState(
  QuranIndex index, {
  required String today,
  int doneDays = 3,
}) {
  final plan = demoPlan(index, today: today);
  final log = <String, DayLog>{};
  for (var i = 0; i < doneDays; i++) {
    final iso = PlanEngine.addDays(today, i - 4);
    log[iso] = const DayLog(bits: 3, reviewRequired: true);
  }
  final yesterday = PlanEngine.addDays(today, -1);
  log[yesterday] = const DayLog(
    bits: DayLog.memorizedBit,
    reviewRequired: true,
  );
  log.removeWhere((key, value) => false);
  return MemorizationState(
    plan: plan,
    log: log,
    archive: <ArchivedPlan>[
      ArchivedPlan(
        date: PlanEngine.addDays(today, -40),
        done: 30,
        total: 30,
        plan: demoPlan(index, today: PlanEngine.addDays(today, -70)),
      ),
      ArchivedPlan(
        date: PlanEngine.addDays(today, -12),
        done: 4,
        total: 15,
        plan: demoPlan(
          index,
          today: PlanEngine.addDays(today, -27),
          days: 15,
        ).copyWith(reviewEnabled: false),
      ),
    ],
  );
}

/// نفس الخطة الجارية لكن ورد النهاردة ومراجعته متعلّمين (عشان علامة ✓).
MemorizationState demoMarkedState(QuranIndex index, {required String today}) {
  final base = demoActiveState(index, today: today);
  final log = <String, DayLog>{...base.log};
  log[today] = const DayLog(bits: 3, reviewRequired: true);
  return base.copyWith(log: log);
}

MemorizationState demoWaitingState(QuranIndex index, {required String today}) {
  return MemorizationState(
    plan: demoPlan(index, today: today).copyWith(
      startDate: PlanEngine.addDays(today, 2),
    ),
  );
}

MemorizationState demoCompleteState(QuranIndex index, {required String today}) {
  final plan = demoPlan(
    index,
    today: today,
  ).copyWith(startDate: PlanEngine.addDays(today, -30));
  final log = <String, DayLog>{};
  for (var i = 0; i < 30; i++) {
    log[PlanEngine.addDays(today, i - 30)] = const DayLog(
      bits: 3,
      reviewRequired: true,
    );
  }
  return MemorizationState(plan: plan, log: log);
}

/// مزوّد ثابت للخطة في الاختبارات.
class FixedPlanNotifier extends PlanNotifier {
  FixedPlanNotifier(this.state0);

  final MemorizationState state0;

  @override
  Future<MemorizationState> build() async => state0;
}
