import 'package:flutter_test/flutter_test.dart';

import 'package:athkar_app/features/prayer/domain/prayer_models.dart';

PrayerDay _day(DateTime date, {required int startHour}) {
  return PrayerDay(
    date: date,
    times: <PrayerSlot, DateTime>{
      PrayerSlot.fajr: DateTime(date.year, date.month, date.day, startHour),
      PrayerSlot.sunrise: DateTime(date.year, date.month, date.day, startHour + 1),
      PrayerSlot.dhuhr: DateTime(date.year, date.month, date.day, startHour + 6),
      PrayerSlot.asr: DateTime(date.year, date.month, date.day, startHour + 8),
      PrayerSlot.maghrib: DateTime(date.year, date.month, date.day, startHour + 11),
      PrayerSlot.isha: DateTime(date.year, date.month, date.day, startHour + 12),
    },
  );
}

void main() {
  final today = DateTime(2026, 12, 19);
  final tomorrow = DateTime(2026, 12, 20);

  test('الصلاة القادمة جوه النهاردة قبل العشاء', () {
    final day = _day(today, startHour: 5);
    final next = nextPrayerAfter(
      today: day,
      tomorrow: _day(tomorrow, startHour: 5),
      now: DateTime(2026, 12, 19, 12, 0),
    );
    expect(next?.slot, PrayerSlot.asr);
  });

  test('بعد العشاء الصلاة القادمة فجر بكرة مش فاضي', () {
    final next = nextPrayerAfter(
      today: _day(today, startHour: 5),
      tomorrow: _day(tomorrow, startHour: 5),
      now: DateTime(2026, 12, 19, 21, 38),
    );
    expect(next, isNotNull);
    expect(next!.slot, PrayerSlot.fajr);
    expect(next.at, DateTime(2026, 12, 20, 5));
    expect(next.remaining, const Duration(hours: 7, minutes: 22));
  });
}
