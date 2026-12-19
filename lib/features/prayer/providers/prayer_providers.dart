import 'dart:convert';

import 'package:adhan/adhan.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/clock_providers.dart';
import '../domain/location_models.dart';
import '../domain/prayer_models.dart';
import 'location_providers.dart';

export '../../../core/providers/clock_providers.dart';
export '../domain/location_models.dart';
export 'location_providers.dart';

/// إعدادات الحساب (الطريقة والمذهب). التعديل اليدوي بييجي مع شاشة الصلاة.
class CalculationSettingsNotifier extends Notifier<CalculationSettings> {
  /// مفتاح التخزين. البوت بعد إعادة تشغيل الموبايل بيقرا نفس المفتاح عشان
  /// يحسب بنفس الطريقة اللي المستخدم شايفها.
  static const String key = 'prayer.calculation';

  @override
  CalculationSettings build() {
    _restore();
    return const CalculationSettings();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return;
      state = CalculationSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      // التخزين مش متاح: بنكمل بالافتراضي.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(state.toJson()));
    } catch (_) {
      // مش مشكلة: الإعداد بيفضل شغال في الجلسة الحالية.
    }
  }

  void setMethod(CalculationMethod method) {
    state = state.copyWith(method: method);
    _persist();
  }

  void setMadhab(Madhab madhab) {
    state = state.copyWith(madhab: madhab);
    _persist();
  }

  /// تعديل يدوي لصلاة واحدة بالدقايق. صفر معناه نشيل التعديل.
  void setAdjustment(PrayerSlot slot, int minutes) {
    final next = Map<PrayerSlot, int>.from(state.adjustments);
    if (minutes == 0) {
      next.remove(slot);
    } else {
      next[slot] = minutes;
    }
    state = state.copyWith(adjustments: next);
    _persist();
  }

  void resetAdjustments() {
    state = state.copyWith(adjustments: const <PrayerSlot, int>{});
    _persist();
  }
}

final calculationSettingsProvider =
    NotifierProvider<CalculationSettingsNotifier, CalculationSettings>(
      CalculationSettingsNotifier.new,
    );

/// مواقيت اليوم لمكان الحساب والإعدادات الحالية.
///
/// الحساب بيتم مرة واحدة لكل (يوم + موقع + إعدادات) — مش كل ثانية — لأن
/// PrayerTimes حساب فلكي. العد التنازلي لوحده هو اللي بيقرا [clockProvider].
final prayerDayProvider = Provider<PrayerDay?>((ref) {
  final location = ref.watch(appLocationProvider).value;
  final settings = ref.watch(calculationSettingsProvider);
  final day = ref.watch(todayProvider).value ?? _today();
  if (location == null) return null;
  return computePrayerDay(day: day, location: location, settings: settings);
});

/// مواقيت يوم واحد لمكان وإعدادات محددين.
///
/// برا الـ provider عشان الأذان يقدر يحسب أيام قدام بمواقيتها الحقيقية،
/// بدل ما يجدول نفس الساعة كل يوم.
PrayerDay computePrayerDay({
  required DateTime day,
  required AppLocation location,
  required CalculationSettings settings,
}) {
  final parameters = settings.method.getParameters()
    ..madhab = settings.madhab;

  final times = PrayerTimes(
    Coordinates(location.latitude, location.longitude),
    DateComponents.from(day),
    parameters,
  );

  // adhan بيرجع أوقات UTC؛ بنحوّلها لتوقيت المكان المختار (أو الجهاز).
  final raw = <PrayerSlot, DateTime>{
    PrayerSlot.fajr: location.toLocalTime(times.fajr),
    PrayerSlot.sunrise: location.toLocalTime(times.sunrise),
    PrayerSlot.dhuhr: location.toLocalTime(times.dhuhr),
    PrayerSlot.asr: location.toLocalTime(times.asr),
    PrayerSlot.maghrib: location.toLocalTime(times.maghrib),
    PrayerSlot.isha: location.toLocalTime(times.isha),
  };

  // التعديل اليدوي بيتطبق على المواقيت المحسوبة، وبيفضل ترتيب اليوم زي ما هو.
  final adjusted = <PrayerSlot, DateTime>{
    for (final entry in raw.entries)
      entry.key: entry.value.add(
        Duration(minutes: settings.adjustmentFor(entry.key)),
      ),
  };

  return PrayerDay(date: day, times: adjusted);
}

/// مواقيت الأذان للأيام الجاية (النهاردة + اللي بعده) بمواقيتها الحقيقية.
final prayerHorizonProvider = Provider<List<PrayerDay>>((ref) {
  final location = ref.watch(appLocationProvider).value;
  final settings = ref.watch(calculationSettingsProvider);
  final today = ref.watch(todayProvider).value ?? _today();
  if (location == null) return const <PrayerDay>[];
  return <PrayerDay>[
    for (var d = 0; d < kAdhanHorizonDays; d++)
      computePrayerDay(
        day: DateTime(today.year, today.month, today.day + d),
        location: location,
        settings: settings,
      ),
  ];
});

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// الصلاة القادمة والعد التنازلي بتاعها.
final nextPrayerProvider = Provider<NextPrayerInfo?>((ref) {
  final day = ref.watch(prayerDayProvider);
  final now = ref.watch(clockProvider).value ?? DateTime.now();
  if (day == null) return null;
  final next = day.nextFrom(now);
  if (next != null) return next;
  // بعد العشاء: مفيش صلاة جاية النهاردة، فالقادمة هي فجر بكرة.
  final location = ref.watch(appLocationProvider).value;
  if (location == null) return next;
  final settings = ref.watch(calculationSettingsProvider);
  final tomorrow = computePrayerDay(
    day: DateTime(day.date.year, day.date.month, day.date.day + 1),
    location: location,
    settings: settings,
  );
  return nextPrayerAfter(today: day, tomorrow: tomorrow, now: now);
});
