import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../prayer/domain/prayer_models.dart';
import '../../prayer/providers/prayer_providers.dart';
import '../../../core/system/audio_channel.dart';
import '../data/adhan_scheduler.dart';
import '../domain/adhan_settings.dart';

final adhanSchedulerProvider = Provider<AdhanScheduler>(
  (ref) => AdhanScheduler(),
);

/// آخر نتيجة جدولة، عشان شاشة الأذان تعرض اللي اتسجل فعلًا أو سبب الفشل.
class AdhanScheduleStatusNotifier extends Notifier<AdhanScheduleResult?> {
  @override
  AdhanScheduleResult? build() {
    _restore();
    return null;
  }

  Future<void> _restore() async {
    final saved = await AdhanScheduler.readStatus();
    if (saved != null) state = saved;
  }

  void set(AdhanScheduleResult result) => state = result;
}

final adhanScheduleStatusProvider =
    NotifierProvider<AdhanScheduleStatusNotifier, AdhanScheduleResult?>(
      AdhanScheduleStatusNotifier.new,
    );

/// إعدادات الأذان لكل صلاة + إعادة الجدولة عند أي تغيير.
class AdhanSettingsNotifier extends Notifier<AdhanSettings> {
  static const String _key = AdhanSettings.prefsKey;

  /// آخر بصمة اتجدولت على أساسها، عشان ما نعيدش الجدولة لو النتيجة نفسها.
  String? _lastSignature;

  /// بيمنع التحميل الأولي إنه يكتب فوق تعديل المستخدم لو حصل قبل ما يخلص.
  bool _userTouched = false;

  /// الحالة الحقيقية اتقريت من التخزين خلاص.
  bool _loaded = false;

  /// وعد التحميل الأولي. أي تعديل بيستناه الأول.
  Future<void>? _loading;

  bool get loaded => _loaded;

  @override
  AdhanSettings build() {
    _loaded = false;
    _userTouched = false;
    _lastSignature = null;
    _loading = _restore();
    // إعادة الجدولة بتتحرك بس لما المواقيت أو الإعدادات تتغير فعلًا.
    ref.listen<List<PrayerDay>>(
      prayerHorizonProvider,
      (previous, next) {
        if (next.isEmpty) return;
        _reschedule();
      },
    );
    return AdhanSettings.defaults();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (!_userTouched && raw != null) {
        try {
          state = AdhanSettings.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
          );
        } catch (_) {
          state = AdhanSettings.defaults();
        }
      }
    } catch (_) {
      // التخزين مش متاح: بنكمل بالافتراضي.
    }
    _loaded = true;
    ref.notifyListeners();
    await _reschedule();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.toJson()));
  }

  Future<void> _reschedule({bool force = false}) async {
    final days = ref.read(prayerHorizonProvider);
    if (days.isEmpty) return;
    final signature = _signatureOf(days, state);
    if (!force && signature == _lastSignature) return;
    _lastSignature = signature;
    if (!state.anyEnabled) {
      await ref.read(adhanSchedulerProvider).cancelAll();
      ref
          .read(adhanScheduleStatusProvider.notifier)
          .set(AdhanScheduleResult.empty);
      return;
    }
    // الفشل ما بيتبلعش: النتيجة بتتحفظ وبتتعرض في شاشة الأذان.
    try {
      final result = await ref
          .read(adhanSchedulerProvider)
          .reschedule(settings: state, days: days);
      ref.read(adhanScheduleStatusProvider.notifier).set(result);
    } catch (error) {
      ref
          .read(adhanScheduleStatusProvider.notifier)
          .set(
            AdhanScheduleResult(
              scheduled: 0,
              inexact: 0,
              failed: 1,
              error: error.toString(),
              at: DateTime.now(),
            ),
          );
    }
  }

  String _signatureOf(List<PrayerDay> days, AdhanSettings settings) {
    final times = days
        .map(
          (day) => PrayerSlot.values
              .map(
                (slot) =>
                    '${slot.name}@${day.timeOf(slot)?.millisecondsSinceEpoch}',
              )
              .join(','),
        )
        .join(';');
    return '$times|${jsonEncode(settings.toJson())}';
  }

  /// إعادة الجدولة على طول — بعد ما يرجع من إعدادات النظام مثلًا.
  Future<void> rescheduleNow() => _reschedule(force: true);

  /// تأكيد إذن الإشعارات (وإذن المنبهات الدقيقة لو فيه صوت).
  /// بيرجع false لو إذن الإشعارات مرفوض.
  Future<bool> _ensurePermissions(AdhanMode mode) async {
    if (mode == AdhanMode.off) return true;
    final scheduler = ref.read(adhanSchedulerProvider);
    final notifications = await scheduler.requestNotificationPermission();
    if (!notifications) return false;
    if (mode == AdhanMode.sound) {
      // إذن المنبهات الدقيقة اختياري: لو مرفوض بنكمل بجدولة غير دقيقة.
      await scheduler.requestExactAlarmPermission();
    }
    return true;
  }

  /// المفتاح العام. بيقفل الجدولة كلها أو يرجعها.
  Future<bool> setMaster(bool enabled) async {
    await _loading;
    if (enabled) {
      final ok = await _ensurePermissions(state.defaults.mode);
      if (!ok) return false;
    }
    _userTouched = true;
    state = state.withMaster(enabled);
    await _persist();
    await _reschedule(force: true);
    return true;
  }

  /// تغيير الإعداد الافتراضي العام.
  Future<bool> setDefaults(PrayerAlert alert) async {
    await _loading;
    final ok = await _ensurePermissions(alert.mode);
    if (!ok) return false;
    _userTouched = true;
    state = state.withDefaults(alert);
    await _persist();
    await _reschedule(force: true);
    return true;
  }

  /// تغيير إعداد صلاة واحدة (override). بيرجع false لو الإذن مرفوض.
  Future<bool> update(PrayerSlot slot, PrayerAlert alert) async {
    await _loading;
    final ok = await _ensurePermissions(alert.mode);
    if (!ok) return false;
    _userTouched = true;
    state = state.withOverride(slot, alert);
    await _persist();
    await _reschedule(force: true);
    return true;
  }

  /// اختيار تسجيل مدمج.
  Future<void> setSound(String id) async {
    await _loading;
    _userTouched = true;
    state = state.withBundledSound(id);
    await _persist();
    await _reschedule(force: true);
  }

  /// اختيار ملف صوت من جهاز المستخدم (النسخة محفوظة في مساحة التطبيق).
  Future<void> setCustomSound(PickedAudio picked) async {
    await _loading;
    _userTouched = true;
    state = state.withCustomSound(path: picked.path, name: picked.name);
    await _persist();
    await _reschedule(force: true);
  }

  /// رجوع الصلاة للافتراضي العام.
  Future<void> resetSlot(PrayerSlot slot) async {
    await _loading;
    _userTouched = true;
    state = state.withoutOverride(slot);
    await _persist();
    await _reschedule(force: true);
  }
}

final adhanSettingsProvider =
    NotifierProvider<AdhanSettingsNotifier, AdhanSettings>(
      AdhanSettingsNotifier.new,
    );
