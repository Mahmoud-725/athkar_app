import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/memorization_store.dart';
import '../data/reminder_service.dart';
import '../domain/memorization_models.dart';

final memorizationStoreProvider = Provider<MemorizationStore>(
  (ref) => const MemorizationStore(),
);

/// خطة الحفظ الحالية + السجل. بيتحمّل من التخزين مرة واحدة، وأي تعديل
/// بيتكتب على طول.
class MemorizationNotifier extends Notifier<MemorizationState> {
  /// وعد التحميل الأولي. كل تعديل بيستناه الأول، فمستحيل نكتب فوق
  /// تعديل المستخدم بحالة فاضية أو نضيّع السجل المحفوظ.
  Future<void>? _loading;

  /// تعديل المستخدم حصل قبل ما التحميل يخلص.
  bool _userTouched = false;

  bool _loaded = false;

  /// الحالة الحقيقية (اللي على الجهاز) اتحملت خلاص.
  bool get loaded => _loaded;

  @override
  MemorizationState build() {
    _loaded = false;
    _userTouched = false;
    _loading = _restore();
    return const MemorizationState(
      plan: MemorizationPlan(),
      log: <String, int>{},
    );
  }

  Future<void> _restore() async {
    try {
      final stored = await ref.read(memorizationStoreProvider).load();
      // لو المستخدم عدّل قبل ما نوصل هنا، تعديله هو اللي يكسب.
      if (!_userTouched) state = stored;
    } catch (_) {
      // فشل قراءة التخزين مش سبب لوقوع التطبيق؛ بنكمل بالافتراضي.
    }
    _loaded = true;
    ref.notifyListeners();
  }

  Future<void> _ensureLoaded() async {
    await _loading;
  }

  Future<void> _persist() => ref.read(memorizationStoreProvider).save(state);

  /// تسجيل صفحة واحدة اتحفظت النهاردة.
  Future<void> markPageToday() async {
    await _ensureLoaded();
    _userTouched = true;
    final today = MemorizationState.keyFor(DateTime.now());
    final pages = (state.log[today] ?? 0) + 1;
    final nextCurrent = state.plan.currentPage < state.plan.startPage
        ? state.plan.startPage + pages - 1
        : state.plan.currentPage + 1;
    state = MemorizationState(
      plan: state.plan.copyWith(currentPage: nextCurrent),
      log: <String, int>{...state.log, today: pages},
    );
    await _persist();
  }

  /// تراجع عن آخر صفحة اتسجلت النهاردة.
  Future<void> undoToday() async {
    await _ensureLoaded();
    _userTouched = true;
    final today = MemorizationState.keyFor(DateTime.now());
    final pages = state.log[today] ?? 0;
    if (pages == 0) return;
    final nextLog = Map<String, int>.from(state.log);
    if (pages == 1) {
      nextLog.remove(today);
    } else {
      nextLog[today] = pages - 1;
    }
    final nextCurrent = state.plan.currentPage > state.plan.startPage
        ? state.plan.currentPage - 1
        : 0;
    state = MemorizationState(
      plan: state.plan.copyWith(currentPage: nextCurrent),
      log: nextLog,
    );
    await _persist();
  }

  /// بدء خطة جديدة. السجل بيفضل زي ما هو.
  Future<void> startPlan({
    required PlanMode mode,
    int startPage = 1,
    int endPage = kTotalMushafPages,
    int dailyTarget = 1,
    DateTime? targetDate,
  }) async {
    await _ensureLoaded();
    _userTouched = true;
    state = MemorizationState(
      plan: MemorizationPlan(
        mode: mode,
        startPage: startPage,
        endPage: endPage,
        currentPage: 0,
        dailyTarget: dailyTarget,
        targetDate: targetDate,
      ),
      log: state.log,
    );
    await _persist();
  }

  Future<void> setDailyTarget(int pages) async {
    await _ensureLoaded();
    _userTouched = true;
    if (pages < 1 || pages > 60) return;
    state = MemorizationState(
      plan: state.plan.copyWith(dailyTarget: pages),
      log: state.log,
    );
    await _persist();
  }

  Future<void> setStartPage(int page) async {
    await _ensureLoaded();
    _userTouched = true;
    if (page < 1 || page > kTotalMushafPages) return;
    state = MemorizationState(
      plan: state.plan.copyWith(startPage: page),
      log: state.log,
    );
    await _persist();
  }

  Future<void> resetPlan() async {
    await _ensureLoaded();
    _userTouched = true;
    state = const MemorizationState(
      plan: MemorizationPlan(),
      log: <String, int>{},
    );
    await _persist();
  }
}

final memorizationProvider =
    NotifierProvider<MemorizationNotifier, MemorizationState>(
      MemorizationNotifier.new,
    );

/// تذكير الورد اليومي: مفعّل ولا لأ، وفي أي ساعة.
class ReminderSettings {
  const ReminderSettings({this.enabled = false, this.hour = 20, this.minute = 0});

  final bool enabled;
  final int hour;
  final int minute;

  String get timeLabel {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m ${hour < 12 ? 'ص' : 'م'}';
  }

  ReminderSettings copyWith({bool? enabled, int? hour, int? minute}) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }
}

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);

class ReminderNotifier extends Notifier<ReminderSettings> {
  Future<void>? _loading;
  bool _userTouched = false;
  bool _loaded = false;

  bool get loaded => _loaded;

  @override
  ReminderSettings build() {
    _loaded = false;
    _userTouched = false;
    _loading = _restore();
    return const ReminderSettings();
  }

  static const String _key = 'memorization.reminder';

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && !_userTouched) {
        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          state = ReminderSettings(
            enabled: (map['enabled'] as bool?) ?? false,
            hour: (map['hour'] as int?) ?? 20,
            minute: (map['minute'] as int?) ?? 0,
          );
        } catch (_) {
          // إعدادات تالفة: بنرجع للافتراضي.
        }
      }
    } catch (_) {
      // التخزين مش متاح: بنكمل بالافتراضي.
    }
    _loaded = true;
    ref.notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(<String, dynamic>{
        'enabled': state.enabled,
        'hour': state.hour,
        'minute': state.minute,
      }),
    );
  }

  /// تفعيل/إيقاف التذكير. بيرجع false لو الإذن اترفض.
  Future<bool> setEnabled(bool enabled) async {
    await _loading;
    _userTouched = true;
    final service = ref.read(reminderServiceProvider);
    if (!enabled) {
      await service.cancel();
      state = state.copyWith(enabled: false);
      await _persist();
      return true;
    }
    final ok = await service.scheduleDaily(
      hour: state.hour,
      minute: state.minute,
    );
    state = state.copyWith(enabled: ok);
    await _persist();
    return ok;
  }

  Future<void> setTime(int hour, int minute) async {
    await _loading;
    _userTouched = true;
    state = state.copyWith(hour: hour, minute: minute);
    await _persist();
    if (state.enabled) {
      await ref
          .read(reminderServiceProvider)
          .scheduleDaily(hour: hour, minute: minute);
    }
  }
}

final reminderProvider = NotifierProvider<ReminderNotifier, ReminderSettings>(
  ReminderNotifier.new,
);
