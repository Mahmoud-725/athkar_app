import '../../prayer/domain/prayer_models.dart';
import 'adhan_settings.dart';

/// منبه أذان واحد جاهز للجدولة.
class AdhanAlarm {
  const AdhanAlarm({
    required this.id,
    required this.slot,
    required this.when,
    required this.mode,
    required this.vibrate,
    required this.preMinutes,
    this.isPre = false,
    this.isFriday = false,
  });

  /// معرّف الإشعار عند أندرويد.
  final int id;

  final PrayerSlot slot;

  /// وقت التنفيذ بالتوقيت المحلي للجهاز.
  final DateTime when;

  final AdhanMode mode;
  final bool vibrate;
  final int preMinutes;

  /// تذكير «قبل الأذان» مش الأذان نفسه.
  final bool isPre;

  /// الصلاة دي يوم جمعة (الظهر بيبقى جمعة).
  final bool isFriday;

  /// اسم الصلاة للعرض: يوم الجمعة الظهر اسمه «الجمعة».
  String get displayName =>
      isFriday && slot == PrayerSlot.dhuhr ? 'الجمعة' : slot.arabicName;
}

/// معرّف إشعار الأذان: لكل يوم معرّفه عشان كل صلاة تبقى منبه لوحده.
int adhanAlarmId(int day, PrayerSlot slot) => 2000 + day * 10 + slot.index;

int adhanPreAlarmId(int day, PrayerSlot slot) => 2100 + day * 10 + slot.index;

/// بيحوّل مواقيت الأيام لقائمة منبهات.
///
/// القاعدة اللي الباگ القديم كان بيخالفها: **أي وقت عدّى مش بيتحول لمنبه**.
/// أندرويد بينفّذ فورًا أي منبه وقته فات، فلو سجلنا وقت فات هيضرب أذان في
/// وقت غلط — وده اللي كان بيحصل بعد ريستارت الموبايل أو تحديث التطبيق.
List<AdhanAlarm> planAdhanAlarms({
  required List<PrayerDay> days,
  required AdhanSettings settings,
  required DateTime now,
  int horizonDays = kAdhanHorizonDays,
}) {
  final alarms = <AdhanAlarm>[];
  final limit = days.length < horizonDays ? days.length : horizonDays;
  for (var d = 0; d < limit; d++) {
    final day = days[d];
    for (final slot in AdhanSettings.prayers) {
      final alert = settings.alertFor(slot);
      if (alert.mode == AdhanMode.off) continue;
      final time = day.timeOf(slot);
      if (time == null) continue;
      final isFriday = day.date.weekday == DateTime.friday;
      // وقت عدّى؟ يتخطى بالكامل — لا أذان ولا تذكير قبله.
      if (!time.isAfter(now)) continue;

      alarms.add(
        AdhanAlarm(
          id: adhanAlarmId(d, slot),
          slot: slot,
          when: time,
          mode: alert.mode,
          vibrate: alert.vibrate,
          preMinutes: alert.preMinutes,
          isFriday: isFriday,
        ),
      );

      if (alert.preMinutes > 0) {
        final pre = time.subtract(Duration(minutes: alert.preMinutes));
        if (pre.isAfter(now)) {
          alarms.add(
            AdhanAlarm(
              id: adhanPreAlarmId(d, slot),
              slot: slot,
              when: pre,
              mode: alert.mode,
              vibrate: alert.vibrate,
              preMinutes: alert.preMinutes,
              isPre: true,
              isFriday: isFriday,
            ),
          );
        }
      }
    }
  }
  return alarms;
}
