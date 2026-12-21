import 'package:flutter_test/flutter_test.dart';

import 'package:athkar_app/features/adhan/data/adhan_scheduler.dart';
import 'package:athkar_app/features/adhan/domain/adhan_plan.dart';
import 'package:athkar_app/features/adhan/domain/adhan_settings.dart';
import 'package:athkar_app/features/prayer/domain/prayer_models.dart';

PrayerDay _day(DateTime date) => PrayerDay(
  date: date,
  times: <PrayerSlot, DateTime>{
    PrayerSlot.fajr: DateTime(date.year, date.month, date.day, 5, 14),
    PrayerSlot.sunrise: DateTime(date.year, date.month, date.day, 6, 47),
    PrayerSlot.dhuhr: DateTime(date.year, date.month, date.day, 11, 54),
    PrayerSlot.asr: DateTime(date.year, date.month, date.day, 14, 40),
    PrayerSlot.maghrib: DateTime(date.year, date.month, date.day, 16, 59),
    PrayerSlot.isha: DateTime(date.year, date.month, date.day, 18, 22),
  },
);

AdhanSettings _settings() => AdhanSettings.defaults()
    .withMaster(true)
    .withDefaults(const PrayerAlert(mode: AdhanMode.sound, preMinutes: 30));

void main() {
  // ٢٥ ديسمبر ٢٠٢٦ يوم جمعة.
  final friday = DateTime(2026, 12, 25);
  final saturday = DateTime(2026, 12, 26);

  test('الجمعة: الظهر بيبقى جمعة وبياخد ملف الجمعة', () {
    expect(friday.weekday, DateTime.friday);
    final alarms = planAdhanAlarms(
      days: <PrayerDay>[_day(friday)],
      settings: _settings(),
      now: DateTime(2026, 12, 25, 4),
    );
    final dhuhrPre = alarms.firstWhere(
      (alarm) => alarm.isPre && alarm.slot == PrayerSlot.dhuhr,
    );
    expect(dhuhrPre.isFriday, isTrue);
    expect(dhuhrPre.displayName, 'الجمعة');
    expect(
      AdhanScheduler.preRawNameFor(dhuhrPre.slot, isFriday: dhuhrPre.isFriday),
      'pre_jumua',
    );
  });

  test('باقي الأيام: الظهر بياخد ملف الظهر', () {
    final alarms = planAdhanAlarms(
      days: <PrayerDay>[_day(saturday)],
      settings: _settings(),
      now: DateTime(2026, 12, 26, 4),
    );
    final dhuhrPre = alarms.firstWhere(
      (alarm) => alarm.isPre && alarm.slot == PrayerSlot.dhuhr,
    );
    expect(dhuhrPre.isFriday, isFalse);
    expect(dhuhrPre.displayName, 'الظهر');
    expect(
      AdhanScheduler.preRawNameFor(dhuhrPre.slot, isFriday: dhuhrPre.isFriday),
      'pre_dhuhr',
    );
  });

  test('قنوات التذكير: معرّف v3 لكل صوت (صوت ومسار جديدين)', () {
    for (final raw in AdhanScheduler.preRawNames) {
      final id = AdhanScheduler.preChannelIdFor(raw);
      expect(id.endsWith('_v3'), isTrue, reason: id);
      expect(id.contains(raw.replaceFirst('pre_', '')), isTrue, reason: id);
    }
    expect(AdhanScheduler.preChannelIdFor('pre_jumua'), 'adhan_pre_jumua_v3');
  });
}
