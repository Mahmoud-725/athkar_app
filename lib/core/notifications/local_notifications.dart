import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

bool _timezonesReady = false;

/// تهيئة المناطق الزمنية مرة واحدة لكل عملية تشغيل.
Future<void> ensureTimezones() async {
  if (_timezonesReady) return;
  tzdata.initializeTimeZones();
  try {
    final name = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(name));
  } catch (_) {
    // لو اسم المنطقة مش معروف بنكمل بـ UTC.
  }
  _timezonesReady = true;
}

/// بينشئ نسخة مهيّأة من البلجن. آمن يتنادى أكتر من مرة.
Future<FlutterLocalNotificationsPlugin> initLocalNotifications() async {
  await ensureTimezones();
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
  return plugin;
}

/// وقت اليوم التالي (أو النهاردة لو لسه مجاش) لساعة ودقيقة محددة.
tz.TZDateTime nextInstanceOf(int hour, int minute) {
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
