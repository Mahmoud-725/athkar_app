import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/notifications/local_notifications.dart';
import '../../prayer/domain/prayer_models.dart';
import '../domain/adhan_settings.dart';

/// جدولة إشعارات الأذان لكل صلاة.
///
/// الإشعارات بتتجدول بنفس وقت الصلاة المحلي كل يوم
/// (matchDateTimeComponents: time) فمش محتاج إعادة جدولة يومية.
class AdhanScheduler {
  AdhanScheduler();

  static const int _baseId = 2000;
  static const int _preBaseId = 2100;

  FlutterLocalNotificationsPlugin? _plugin;

  Future<FlutterLocalNotificationsPlugin> _ensure() async {
    _plugin ??= await initLocalNotifications();
    return _plugin!;
  }

  /// إذن المنبهات الدقيقة (أندرويد 12+). بيرجع false لو المستخدم رفض.
  Future<bool> requestExactAlarmPermission() async {
    final plugin = await _ensure();
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestExactAlarmsPermission();
    return granted ?? false;
  }

  Future<bool> requestNotificationPermission() async {
    final plugin = await _ensure();
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }

  /// بيمسح كل إشعارات الأذان المجدولة.
  Future<void> cancelAll() async {
    final plugin = await _ensure();
    for (final slot in AdhanSettings.prayers) {
      await plugin.cancel(id: _baseId + slot.index);
      await plugin.cancel(id: _preBaseId + slot.index);
    }
  }

  /// بيعيد جدولة كل الصلوات المفعّلة على مواقيت [day].
  Future<void> reschedule({
    required AdhanSettings settings,
    required PrayerDay day,
    bool exact = true,
  }) async {
    final plugin = await _ensure();
    await cancelAll();

    for (final slot in AdhanSettings.prayers) {
      final alert = settings.alertFor(slot);
      if (alert.mode == AdhanMode.off) continue;
      final time = day.timeOf(slot);
      if (time == null) continue;

      await plugin.zonedSchedule(
        id: _baseId + slot.index,
        title: 'حان الآن وقت صلاة ${slot.arabicName}',
        body: 'الله أكبر',
        scheduledDate: _at(time),
        notificationDetails: _detailsFor(alert),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'adhan:${slot.name}',
      );

      if (alert.preMinutes > 0) {
        final pre = time.subtract(Duration(minutes: alert.preMinutes));
        await plugin.zonedSchedule(
          id: _preBaseId + slot.index,
          title: 'باقي ${alert.preMinutes} دقيقة على ${slot.arabicName}',
          body: 'استعد للصلاة',
          scheduledDate: _at(pre),
          notificationDetails: _silentDetails(),
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'adhan-pre:${slot.name}',
        );
      }
    }
  }

  NotificationDetails _detailsFor(PrayerAlert alert) {
    final withSound = alert.mode == AdhanMode.sound;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        withSound ? 'adhan_sound' : 'adhan_silent',
        withSound ? 'الأذان (بصوت)' : 'الأذان (صامت)',
        channelDescription: 'إشعار وقت كل صلاة',
        importance: Importance.max,
        priority: Priority.high,
        playSound: withSound,
        sound: withSound
            ? const RawResourceAndroidNotificationSound('adhan')
            : null,
        enableVibration: alert.vibrate,
        category: AndroidNotificationCategory.alarm,
      ),
    );
  }

  NotificationDetails _silentDetails() => const NotificationDetails(
    android: AndroidNotificationDetails(
      'adhan_pre',
      'تذكير قبل الأذان',
      channelDescription: 'تنبيه قبل وقت الصلاة بدقايق',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      playSound: false,
    ),
  );

  tz.TZDateTime _at(DateTime time) => nextInstanceOf(time.hour, time.minute);
}
