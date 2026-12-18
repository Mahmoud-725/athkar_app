import 'package:adhan/adhan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/clock_providers.dart';
import '../domain/prayer_models.dart';
import 'location_providers.dart';

export '../../../core/providers/clock_providers.dart';
export '../domain/location_models.dart';
export 'location_providers.dart';

/// إعدادات الحساب (الطريقة والمذهب). التعديل اليدوي بييجي مع شاشة الصلاة.
class CalculationSettingsNotifier extends Notifier<CalculationSettings> {
  @override
  CalculationSettings build() => const CalculationSettings();

  void setMethod(CalculationMethod method) {
    state = state.copyWith(method: method);
  }

  void setMadhab(Madhab madhab) {
    state = state.copyWith(madhab: madhab);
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
  }

  void resetAdjustments() {
    state = state.copyWith(adjustments: const <PrayerSlot, int>{});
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
});

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// الصلاة القادمة والعد التنازلي بتاعها.
final nextPrayerProvider = Provider<NextPrayerInfo?>((ref) {
  final day = ref.watch(prayerDayProvider);
  final now = ref.watch(clockProvider).value ?? DateTime.now();
  return day?.nextFrom(now);
});
