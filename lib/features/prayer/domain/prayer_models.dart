import 'package:adhan/adhan.dart';

/// الصلوات اللي بتتعرض في التطبيق بالترتيب.
enum PrayerSlot { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerSlotText on PrayerSlot {
  String get arabicName {
    switch (this) {
      case PrayerSlot.fajr:
        return 'الفجر';
      case PrayerSlot.sunrise:
        return 'الشروق';
      case PrayerSlot.dhuhr:
        return 'الظهر';
      case PrayerSlot.asr:
        return 'العصر';
      case PrayerSlot.maghrib:
        return 'المغرب';
      case PrayerSlot.isha:
        return 'العشاء';
    }
  }

  /// الشروق مش صلاة، فمالوش أذان.
  bool get isPrayer => this != PrayerSlot.sunrise;

  Prayer toAdhan() {
    switch (this) {
      case PrayerSlot.fajr:
        return Prayer.fajr;
      case PrayerSlot.sunrise:
        return Prayer.sunrise;
      case PrayerSlot.dhuhr:
        return Prayer.dhuhr;
      case PrayerSlot.asr:
        return Prayer.asr;
      case PrayerSlot.maghrib:
        return Prayer.maghrib;
      case PrayerSlot.isha:
        return Prayer.isha;
    }
  }

  static PrayerSlot fromAdhan(Prayer prayer) {
    switch (prayer) {
      case Prayer.fajr:
        return PrayerSlot.fajr;
      case Prayer.sunrise:
        return PrayerSlot.sunrise;
      case Prayer.dhuhr:
        return PrayerSlot.dhuhr;
      case Prayer.asr:
        return PrayerSlot.asr;
      case Prayer.maghrib:
        return PrayerSlot.maghrib;
      case Prayer.isha:
        return PrayerSlot.isha;
      case Prayer.none:
        return PrayerSlot.fajr;
    }
  }
}

/// عدد الأيام اللي بنجدول عليها الأذان قدام.
const int kAdhanHorizonDays = 7;

/// مواقيت يوم واحد في التوقيت المحلي للجهاز.
class PrayerDay {
  const PrayerDay({required this.date, required this.times});

  final DateTime date;
  final Map<PrayerSlot, DateTime> times;

  DateTime? timeOf(PrayerSlot slot) => times[slot];

  /// الصلاة القادمة من لحظة [now]، ومعاها الصلاة الحالية إن وجدت.
  NextPrayerInfo? nextFrom(DateTime now) {
    final ordered = PrayerSlot.values
        .map((slot) => MapEntry(slot, times[slot]))
        .where((entry) => entry.value != null)
        .map((entry) => MapEntry(entry.key, entry.value!))
        .toList();

    for (var i = 0; i < ordered.length; i++) {
      if (ordered[i].value.isAfter(now)) {
        final current = i == 0 ? null : ordered[i - 1].key;
        return NextPrayerInfo(
          slot: ordered[i].key,
          at: ordered[i].value,
          remaining: ordered[i].value.difference(now),
          current: current,
        );
      }
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PrayerDay) return false;
    if (date != other.date) return false;
    if (times.length != other.times.length) return false;
    for (final entry in times.entries) {
      if (other.times[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    date,
    Object.hashAll(
      PrayerSlot.values.map((slot) => times[slot]),
    ),
  );

  /// الصلاة الحالية (اللي وقتها دخل ولسه اللي بعده ما جاش).
  PrayerSlot? currentAt(DateTime now) {
    PrayerSlot? current;
    for (final slot in PrayerSlot.values) {
      final time = times[slot];
      if (time != null && !time.isAfter(now)) current = slot;
    }
    return current;
  }
}

/// الصلاة القادمة: من مواقيت النهاردة، ولو النهاردة خلص (بعد العشاء)
/// بناخد أول صلاة من مواقيت بكرة. قبل كده كان بيدور جوه النهاردة بس، فبعد
/// العشاء كان بيرجع فاضي والكارت يفضل «جاري حساب المواقيت».
NextPrayerInfo? nextPrayerAfter({
  required PrayerDay today,
  required PrayerDay tomorrow,
  required DateTime now,
}) => today.nextFrom(now) ?? tomorrow.nextFrom(now);

class NextPrayerInfo {
  const NextPrayerInfo({
    required this.slot,
    required this.at,
    required this.remaining,
    this.current,
  });

  final PrayerSlot slot;
  final DateTime at;
  final Duration remaining;
  final PrayerSlot? current;
}

/// إعدادات حساب المواقيت. الشاشة بتاعة التعديل بتيجي في خطوة الصلاة،
/// والقيم دي هي الافتراضي المصري.
class CalculationSettings {
  const CalculationSettings({
    this.method = CalculationMethod.egyptian,
    this.madhab = Madhab.shafi,
    this.adjustments = const <PrayerSlot, int>{},
  });

  final CalculationMethod method;
  final Madhab madhab;

  /// تعديل يدوي بالدقايق لكل صلاة. موجب يعني بعد الوقت، سالب يعني قبله.
  final Map<PrayerSlot, int> adjustments;

  int adjustmentFor(PrayerSlot slot) => adjustments[slot] ?? 0;

  bool get hasAdjustments => adjustments.values.any((value) => value != 0);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'method': method.name,
    'madhab': madhab.name,
    'adjustments': <String, int>{
      for (final entry in adjustments.entries) entry.key.name: entry.value,
    },
  };

  factory CalculationSettings.fromJson(Map<String, dynamic> json) {
    final methodName = json['method'] as String?;
    final madhabName = json['madhab'] as String?;
    final rawAdjust = json['adjustments'];
    return CalculationSettings(
      method: CalculationMethod.values.firstWhere(
        (m) => m.name == methodName,
        orElse: () => CalculationMethod.egyptian,
      ),
      madhab: Madhab.values.firstWhere(
        (m) => m.name == madhabName,
        orElse: () => Madhab.shafi,
      ),
      adjustments: <PrayerSlot, int>{
        if (rawAdjust is Map)
          for (final entry in rawAdjust.entries)
            if (PrayerSlot.values.any((slot) => slot.name == entry.key))
              PrayerSlot.values.firstWhere(
                    (slot) => slot.name == entry.key,
                  ):
                  (entry.value as num).toInt(),
      },
    );
  }

  CalculationSettings copyWith({
    CalculationMethod? method,
    Madhab? madhab,
    Map<PrayerSlot, int>? adjustments,
  }) {
    return CalculationSettings(
      method: method ?? this.method,
      madhab: madhab ?? this.madhab,
      adjustments: adjustments ?? this.adjustments,
    );
  }
}
