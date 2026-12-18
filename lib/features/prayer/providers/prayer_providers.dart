import 'package:adhan/adhan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/providers/clock_providers.dart';
import '../domain/prayer_models.dart';

export '../../../core/providers/clock_providers.dart';

/// مكان الحساب. لو الجهاز مش مدّي موقع (أو الإذن مرفوض) بنرجع للقاهرة،
/// والتطبيق بيفضل شغال ويعرض المواقيت مع تنبيه إن الموقع تقديري.
class AppLocation {
  const AppLocation({
    required this.latitude,
    required this.longitude,
    required this.isFallback,
    this.label,
  });

  final double latitude;
  final double longitude;
  final bool isFallback;
  final String? label;

  static const AppLocation cairoFallback = AppLocation(
    latitude: 30.0444,
    longitude: 31.2357,
    isFallback: true,
    label: 'القاهرة',
  );
}

final appLocationProvider = FutureProvider<AppLocation>((ref) async {
  try {
    if (await Geolocator.isLocationServiceEnabled()) {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 15),
          ),
        );
        return AppLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          isFallback: false,
        );
      }
    }
  } catch (_) {
    // أي فشل في الموقع مايوقفش التطبيق.
  }
  return AppLocation.cairoFallback;
});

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

  final raw = <PrayerSlot, DateTime>{
    PrayerSlot.fajr: times.fajr.toLocal(),
    PrayerSlot.sunrise: times.sunrise.toLocal(),
    PrayerSlot.dhuhr: times.dhuhr.toLocal(),
    PrayerSlot.asr: times.asr.toLocal(),
    PrayerSlot.maghrib: times.maghrib.toLocal(),
    PrayerSlot.isha: times.isha.toLocal(),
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
