import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/clock_providers.dart';
import '../data/plan_store.dart';
import '../data/reminder_service.dart';
import '../domain/plan_engine.dart';
import '../domain/plan_models.dart';
import '../domain/plan_text.dart';
import '../domain/quran_index.dart';

/// فهرس القرآن (بيتحمّل مرة واحدة).
final quranIndexProvider = FutureProvider<QuranIndex>(
  (ref) => QuranIndex.load(),
);

final planStoreProvider = Provider<PlanStore>((ref) => const PlanStore());

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);

/// محرك الخطة جاهز لما الفهرس يتحمّل.
final planEngineProvider = Provider<PlanEngine?>((ref) {
  final index = ref.watch(quranIndexProvider).value;
  return index == null ? null : PlanEngine(index);
});

final planTextProvider = Provider<PlanText?>((ref) {
  final index = ref.watch(quranIndexProvider).value;
  return index == null ? null : PlanText(index);
});

/// اليوم الحالي بصيغة yyyy-mm-dd.
final planTodayProvider = Provider<String>((ref) {
  final now = ref.watch(clockProvider).value ?? DateTime.now();
  return PlanEngine.isoDate(now);
});

/// حالة القسم: الخطة + السجل + الأرشيف، بنفس منطق رفيق.
class PlanNotifier extends AsyncNotifier<MemorizationState> {
  @override
  Future<MemorizationState> build() => ref.read(planStoreProvider).load();

  PlanStore get _store => ref.read(planStoreProvider);

  PlanEngine? get _engine => ref.read(planEngineProvider);

  String get _today => ref.read(planTodayProvider);

  Future<void> _commit(
    MemorizationState next, {
    bool requestPermission = false,
  }) async {
    state = AsyncValue<MemorizationState>.data(next);
    await _store.save(next);
    final engine = _engine;
    final text = ref.read(planTextProvider);
    if (engine == null || text == null) return;
    try {
      await ref
          .read(reminderServiceProvider)
          .sync(
            plan: next.plan,
            log: next.log,
            todayIso: _today,
            engine: engine,
            text: text,
            requestPermissionIfNeeded: requestPermission,
          );
    } catch (_) {
      // الإشعارات مش متاحة (إذن مرفوض أو منصة مش مدعومة): الخطة بتشتغل عادي.
    }
  }

  /// بدء خطة جديدة (pzSave بدون تعديل). الخطة الشغالة بتتحفظ في الأرشيف.
  Future<void> startPlan(MemorizationPlan plan) async {
    final current = state.value ?? const MemorizationState();
    final engine = _engine;
    var archive = current.archive;
    if (current.plan.active && engine != null) {
      archive = _pushArchive(
        archive,
        ArchivedPlan(
          date: _today,
          done: engine.cntDone(current.plan, current.log),
          total: engine.pieces(current.plan).length,
          plan: current.plan,
        ),
      );
    }
    final next = MemorizationState(
      plan: plan.copyWith(
        active: true,
        version: MemorizationPlan.schemaVersion,
        payloadVersion: 2,
        startDate: plan.startDate ?? _today,
        missedAsked: false,
      ),
      log: <String, DayLog>{},
      archive: archive,
    );
    await _commit(next, requestPermission: true);
  }

  /// بيحط سجل جديد في أول الأرشيف، ويشيل أي نسخة مطابقة له.
  ///
  /// المطابقة = نفس الخطة بنفس يوم الأرشفة، فالضغط المتكرر مابيضيفش نسخ زيادة.
  static List<ArchivedPlan> _pushArchive(
    List<ArchivedPlan> archive,
    ArchivedPlan entry,
  ) {
    final key = _archiveKey(entry);
    final kept = <ArchivedPlan>[entry];
    for (final item in archive) {
      if (_archiveKey(item) == key) continue;
      kept.add(item);
    }
    return kept.take(20).toList();
  }

  static String _archiveKey(ArchivedPlan entry) =>
      '${jsonEncode(entry.plan.toJson())}|${entry.date}';

  /// تعديل الخطة الحالية (pzSave مع تعديل).
  ///
  /// [keepVerse] هو بداية ورد اليوم الحالي وقت فتح شاشة التعديل؛ لو النطاق
  /// والمدة ما اتغيروش، السجل بيفضل و`dayOff` بيتحرك عشان اليوم يفضل يومه.
  Future<void> editPlan(MemorizationPlan next, {int? keepVerse}) async {
    final current = state.value;
    final engine = _engine;
    if (current == null || engine == null) return;

    final today = _today;
    var plan = next.copyWith(
      active: true,
      version: MemorizationPlan.schemaVersion,
      payloadVersion: 2,
      startDate: next.startDate ?? today,
    );
    var log = <String, DayLog>{};

    final previousStart = current.plan.startDate;
    final defaultDate = previousStart != null && previousStart.compareTo(today) > 0
        ? previousStart
        : today;
    if (plan.startDate == defaultDate) {
      log = Map<String, DayLog>.from(current.log);
      final before = engine.today(current.plan, current.log, today);
      final keep = keepVerse != null &&
          plan.startVerse == keepVerse &&
          plan.endVerse == current.plan.endVerse &&
          plan.days == current.plan.days &&
          before.hasPiece &&
          !before.fin &&
          !before.wait;
      if (keep) {
        plan = plan.copyWith(
          startVerse: before.piece!.first.start,
          startDate: plan.startDate!.compareTo(today) > 0 ? plan.startDate : today,
          dayOff: current.plan.dayOff + math.max(0, before.idx),
        );
        final entry = log[today];
        if (entry != null) {
          final pieces = engine.pieces(plan);
          final index = engine.idxFor(plan, log, today);
          if (index >= 0 && index < pieces.length) {
            final piece = pieces[index];
            log[today] = entry.copyWith(
              verseStart: piece.first.start,
              verseEnd: piece.last.end,
              reviewRequired:
                  engine.reviewFor(plan, plan.dayOff + index) != null,
            );
          }
        }
      }
    }
    await _commit(current.copyWith(plan: plan, log: log), requestPermission: true);
  }

  /// تعليم/إلغاء بت النهاردة (pzMark): 1 ورد، 2 مراجعة.
  Future<void> toggleBit(int bit) async {
    final current = state.value;
    final engine = _engine;
    if (current == null || engine == null) return;
    final today = _today;
    final now = engine.today(current.plan, current.log, today);
    if (!now.hasPiece) return;
    final log = Map<String, DayLog>.from(current.log);
    final existing = log[today] ??
        DayLog(
          verseStart: now.piece!.first.start,
          verseEnd: now.piece!.last.end,
          reviewRequired: now.review != null,
        );
    final toggled = existing.toggle(bit);
    if (toggled.bits == 0) {
      log.remove(today);
    } else {
      log[today] = toggled;
    }
    await _commit(current.copyWith(log: log));
  }

  /// تعويض يوم فايت من قايمة الأيام (pzDayDone): بيعلّم الورد والمراجعة معًا.
  Future<void> completeDay(String iso) async {
    final current = state.value;
    final engine = _engine;
    if (current == null || engine == null) return;
    final pieces = engine.pieces(current.plan);
    final index = engine.idxFor(current.plan, current.log, iso);
    if (index < 0 || index >= pieces.length) return;
    final piece = pieces[index];
    final log = Map<String, DayLog>.from(current.log);
    final existing = log[iso] ??
        DayLog(
          verseStart: piece.first.start,
          verseEnd: piece.last.end,
          reviewRequired:
              engine.reviewFor(current.plan, current.plan.dayOff + index) != null,
        );
    log[iso] = existing.copyWith(
      bits: existing.bits | DayLog.memorizedBit | DayLog.reviewedBit,
    );
    await _commit(current.copyWith(log: log));
  }

  /// اختيار «تستمر» أو «يتأجل» (مودال الأيام الفايتة).
  Future<void> setMissedPolicy(MissedPolicy policy) async {
    final current = state.value;
    if (current == null) return;
    await _commit(
      current.copyWith(
        plan: current.plan.copyWith(
          missedPolicy: policy,
          missedAsked: true,
        ),
      ),
    );
  }

  /// تعديل موعد تذكير (0 = a، 1 = b، 2 = c).
  Future<void> setReminder(int index, PlanReminder reminder) async {
    final current = state.value;
    if (current == null) return;
    final reminders = <PlanReminder>[...current.plan.reminders];
    while (reminders.length < ReminderService.slots) {
      reminders.add(const PlanReminder());
    }
    reminders[index] = reminder;
    await _commit(
      current.copyWith(plan: current.plan.copyWith(reminders: reminders)),
      requestPermission: true,
    );
  }

  /// إنهاء الخطة: بتمسح الخطة الحالية وتسيب الأرشيف.
  Future<void> endPlan() async {
    final current = state.value;
    if (current == null) return;
    await _store.clearPlan();
    final next = MemorizationState(
      plan: const MemorizationPlan(),
      log: const <String, DayLog>{},
      archive: current.archive,
    );
    await _commit(next);
  }

  /// مسح خطة من الأرشيف (azplans1 بس). الخطة الشغالة مش بتتلمس.
  Future<void> deleteArchiveAt(int index) async {
    final current = state.value;
    if (current == null) return;
    if (index < 0 || index >= current.archive.length) return;
    final archive = <ArchivedPlan>[...current.archive]..removeAt(index);
    await _commit(current.copyWith(archive: archive));
  }

  /// استرجاع خطة من الأرشيف (والحالية بتتحفظ مكانها).
  Future<void> restoreFromArchive(int index) async {
    final current = state.value;
    final engine = _engine;
    if (current == null || engine == null) return;
    if (index < 0 || index >= current.archive.length) return;
    final archive = <ArchivedPlan>[...current.archive];
    final entry = archive.removeAt(index);
    var nextArchive = archive;
    if (current.plan.active) {
      nextArchive = _pushArchive(
        archive,
        ArchivedPlan(
          date: _today,
          done: engine.cntDone(current.plan, current.log),
          total: engine.pieces(current.plan).length,
          plan: current.plan,
        ),
      );
    }
    await _commit(
      MemorizationState(
        plan: entry.plan.copyWith(active: true, missedAsked: true),
        log: const <String, DayLog>{},
        archive: nextArchive,
      ),
      requestPermission: true,
    );
  }
}

final planProvider =
    AsyncNotifierProvider<PlanNotifier, MemorizationState>(PlanNotifier.new);
