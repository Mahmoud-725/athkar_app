import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// تذكير الورد اليومي: إشعار محلي واحد في وقت يختاره المستخدم.
///
/// الإذن بيطلب وقت ما المستخدم يفعّل التذكير مش عند فتح التطبيق.
class ReminderService {
  ReminderService();

  static const int _notificationId = 1201;
  static const String _channelId = 'memorization_daily';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      // لو اسم المنطقة مش معروف بنكمل بـ UTC؛ الإشعار لسه بيوصل بس
      // التوقيت ممكن يزحف لو الجهاز مش على UTC.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
  }

  /// بيطلب إذن الإشعارات. بيرجع false لو المستخدم رفض.
  Future<bool> requestPermission() async {
    await _ensureInitialized();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }

  /// بيجدول إشعار يومي في [hour]:[minute]. بيرجع false لو الإذن مرفوض.
  Future<bool> scheduleDaily({required int hour, required int minute}) async {
    await _ensureInitialized();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final enabled = await android?.areNotificationsEnabled() ?? false;
    if (!enabled) {
      final granted = await requestPermission();
      if (!granted) return false;
    }

    await _plugin.zonedSchedule(
      id: _notificationId,
      title: 'ورد الحفظ',
      body: 'وقت ورد النهاردة. صفحة واحدة كفاية تبدأ بيها.',
      scheduledDate: _nextInstanceOf(hour, minute),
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
    await _ensureInitialized();
    await _plugin.cancel(id: _notificationId);
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
