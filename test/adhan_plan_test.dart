import 'package:athkar_app/features/adhan/data/adhan_scheduler.dart';
import 'package:athkar_app/features/adhan/domain/adhan_plan.dart';
import 'package:athkar_app/features/adhan/domain/adhan_settings.dart';
import 'package:athkar_app/features/prayer/domain/prayer_models.dart';
import 'package:flutter_test/flutter_test.dart';

/// يوم بمواقيت محددة بنحسب عليها.
PrayerDay dayWith(DateTime base, Map<PrayerSlot, DateTime> times) =>
    PrayerDay(date: DateTime(base.year, base.month, base.day), times: times);

AdhanSettings enabled({
  AdhanMode mode = AdhanMode.sound,
  int preMinutes = 0,
}) => AdhanSettings.defaults().copyWith(
  masterEnabled: true,
  defaults: PrayerAlert(mode: mode, preMinutes: preMinutes),
);

void main() {
  final now = DateTime(2026, 12, 19, 15, 0);

  test('مفيش منبه لصلاة وقتها عدّى', () {
    final day = dayWith(now, <PrayerSlot, DateTime>{
      PrayerSlot.fajr: DateTime(2026, 12, 19, 5, 12),
      PrayerSlot.dhuhr: DateTime(2026, 12, 19, 11, 50),
      PrayerSlot.asr: DateTime(2026, 12, 19, 14, 39),
      PrayerSlot.maghrib: DateTime(2026, 12, 19, 16, 58),
      PrayerSlot.isha: DateTime(2026, 12, 19, 18, 16),
    });

    final alarms = planAdhanAlarms(
      days: <PrayerDay>[day],
      settings: enabled(),
      now: now,
    );

    // الفجر والظهر والعصر عدّوا، فمفيش منبه ليهم.
    expect(
      alarms.map((a) => a.slot),
      <PrayerSlot>[PrayerSlot.maghrib, PrayerSlot.isha],
    );
    for (final alarm in alarms) {
      expect(alarm.when.isAfter(now), isTrue);
    }
  });

  test('وقت عدّى بالظبط مش بيتحول لمنبه', () {
    final day = dayWith(now, <PrayerSlot, DateTime>{
      PrayerSlot.asr: DateTime(2026, 12, 19, 15, 0),
    });
    final alarms = planAdhanAlarms(
      days: <PrayerDay>[day],
      settings: enabled(),
      now: now,
    );
    expect(alarms, isEmpty);
  });

  test('تذكير قبل الأذان بيتسجل بس لو وقته لسه جاي', () {
    final day = dayWith(now, <PrayerSlot, DateTime>{
      PrayerSlot.maghrib: DateTime(2026, 12, 19, 16, 58),
      PrayerSlot.isha: DateTime(2026, 12, 19, 18, 16),
    });
    final alarms = planAdhanAlarms(
      days: <PrayerDay>[day],
      settings: enabled(preMinutes: 15),
      now: now,
    );

    // المغرب 16:58 → تذكيره 16:43 (جاي). العشاء 18:16 → تذكيره 18:01 (جاي).
    expect(alarms.length, 4);
    expect(alarms.where((a) => a.isPre).length, 2);
    for (final alarm in alarms) {
      expect(alarm.when.isAfter(now), isTrue);
    }
  });

  test('تذكير قبله عدّى بيتشال ويسيب الأذان نفسه', () {
    final day = dayWith(now, <PrayerSlot, DateTime>{
      PrayerSlot.maghrib: DateTime(2026, 12, 19, 15, 10),
    });
    final alarms = planAdhanAlarms(
      days: <PrayerDay>[day],
      settings: enabled(preMinutes: 15),
      now: now,
    );
    expect(alarms.length, 1);
    expect(alarms.single.isPre, isFalse);
  });

  test('الصلاة المقفولة مش بتتسجل، والمعرّفات ما بتتكررش', () {
    final settings = enabled().withOverride(
      PrayerSlot.isha,
      const PrayerAlert(mode: AdhanMode.off),
    );
    final days = <PrayerDay>[
      for (var d = 0; d < 3; d++)
        dayWith(now, <PrayerSlot, DateTime>{
          PrayerSlot.fajr: DateTime(2026, 12, 19 + d, 5, 12),
          PrayerSlot.maghrib: DateTime(2026, 12, 19 + d, 16, 58),
          PrayerSlot.isha: DateTime(2026, 12, 19 + d, 18, 16),
        }),
    ];
    final alarms = planAdhanAlarms(days: days, settings: settings, now: now);

    expect(alarms.any((a) => a.slot == PrayerSlot.isha), isFalse);
    final ids = alarms.map((a) => a.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('الأفق بيتحدد بعدد الأيام', () {
    final days = <PrayerDay>[
      for (var d = 0; d < 10; d++)
        dayWith(now, <PrayerSlot, DateTime>{
          PrayerSlot.maghrib: DateTime(2026, 12, 19 + d, 16, 58),
        }),
    ];
    final alarms = planAdhanAlarms(days: days, settings: enabled(), now: now);
    expect(alarms.length, kAdhanHorizonDays);
  });

  test('نتيجة الجدولة بتتحفظ وبتترجع زي ما هي', () {
    final result = AdhanScheduleResult(
      scheduled: 5,
      adhanCount: 4,
      preCount: 1,
      inexact: 2,
      failed: 0,
      firstWhen: DateTime(2026, 12, 19, 16, 58),
      at: DateTime(2026, 12, 19, 15, 0),
    );
    final again = AdhanScheduleResult.fromJson(result.toJson());
    expect(again.scheduled, 5);
    expect(again.adhanCount, 4);
    expect(again.preCount, 1);
    expect(again.inexact, 2);
    expect(again.failed, 0);
    expect(again.firstWhen, DateTime(2026, 12, 19, 16, 58));
    expect(again.hasProblem, isFalse);
  });

  test('أي فشل أو صفر منبهات بيتعامل كحالة مشكلة', () {
    const failed = AdhanScheduleResult(scheduled: 0, inexact: 0, failed: 1);
    const none = AdhanScheduleResult(scheduled: 0, inexact: 0, failed: 0);
    expect(failed.hasProblem, isTrue);
    expect(none.hasProblem, isTrue);
    const ok = AdhanScheduleResult(scheduled: 3, inexact: 1, failed: 0);
    expect(ok.hasProblem, isFalse);
  });
}
