import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/notifications/local_notifications.dart';

/// تذكير الورد اليومي: إشعار محلي واحد في وقت يختاره المستخدم.
///
/// الإذن بيطلب وقت ما المستخدم يفعّل التذكير مش عند فتح التطبيق.
class ReminderService {
  ReminderService();

  static const int _notificationId = 1201;
  static const String _channelId = 'memorization_daily';

  Future<FlutterLocalNotificationsPlugin> get _plugin => initLocalNotifications();

  /// بيطلب إذن الإشعارات. بيرجع false لو المستخدم رفض.
  Future<bool> requestPermission() => askNotificationsPermission();

  /// بيجدول إشعار يومي في [hour]:[minute]. بيرجع false لو الإذن مرفوض.
  Future<bool> scheduleDaily({required int hour, required int minute}) async {
    final plugin = await _plugin;
    final enabled = await notificationsAreEnabled();
    if (!enabled) {
      final granted = await requestPermission();
      if (!granted) return false;
    }

    await plugin.zonedSchedule(
      id: _notificationId,
      title: 'ورد الحفظ',
      body: 'وقت ورد النهاردة. صفحة واحدة كفاية تبدأ بيها.',
      scheduledDate: nextInstanceOf(hour, minute),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'تذكير الورد اليومي',
          channelDescription: 'إشعار واحد في اليوم بوقت ورد الحفظ',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'memorization',
    );
    return true;
  }

  Future<void> cancel() async {
    final plugin = await _plugin;
    await plugin.cancel(id: _notificationId);
  }
}
