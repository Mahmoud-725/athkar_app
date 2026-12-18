import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../prayer/domain/prayer_models.dart';
import '../../prayer/providers/prayer_providers.dart';
import '../data/adhan_scheduler.dart';
import '../domain/adhan_settings.dart';

final adhanSchedulerProvider = Provider<AdhanScheduler>(
  (ref) => AdhanScheduler(),
);

/// إعدادات الأذان لكل صلاة + إعادة الجدولة عند أي تغيير.
class AdhanSettingsNotifier extends Notifier<AdhanSettings> {
  static const String _key = 'adhan.settings';

  @override
  AdhanSettings build() {
    _restore();
    // أي تغيير في المواقيت أو الإعدادات بيعيد الجدولة.
    ref.listen<PrayerDay?>(
      prayerDayProvider,
      (previous, next) {
        if (next != null) _reschedule();
      },
    );
    return AdhanSettings.defaults();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      state = AdhanSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      state = AdhanSettings.defaults();
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.toJson()));
  }

  Future<void> _reschedule() async {
    final day = ref.read(prayerDayProvider);
    if (day == null) return;
    if (!state.anyEnabled) {
      await ref.read(adhanSchedulerProvider).cancelAll();
      return;
    }
    await ref.read(adhanSchedulerProvider).reschedule(
      settings: state,
      day: day,
    );
  }

  /// تغيير إعداد صلاة. بيرجع false لو الإذن مرفوض.
  Future<bool> update(PrayerSlot slot, PrayerAlert alert) async {
    if (alert.mode != AdhanMode.off) {
      final scheduler = ref.read(adhanSchedulerProvider);
      final notifications = await scheduler.requestNotificationPermission();
      if (!notifications) return false;
      if (alert.mode == AdhanMode.sound) {
        // إذن المنبهات الدقيقة اختياري: لو مرفوض بنكمل بجدولة غير دقيقة.
        await scheduler.requestExactAlarmPermission();
      }
    }
    state = state.withAlert(slot, alert);
    await _persist();
    await _reschedule();
    return true;
  }
}

final adhanSettingsProvider =
    NotifierProvider<AdhanSettingsNotifier, AdhanSettings>(
      AdhanSettingsNotifier.new,
    );
