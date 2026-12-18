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

Future<FlutterLocalNotificationsPlugin>? _sharedPlugin;

/// النسخة الواحدة المشتركة من بلجن الإشعارات لكل التطبيق.
///
/// قبل كده كان تذكير الورد والأذان بيعملوا نسختين كل واحدة بتعمل
/// `initialize()` لوحدها. النسخة الواحدة بتمنع إن التهيئة تتكرر وتصفّر
/// أي حالة مشتركة.
Future<FlutterLocalNotificationsPlugin> initLocalNotifications() {
  return _sharedPlugin ??= _createPlugin();
}

Future<FlutterLocalNotificationsPlugin> _createPlugin() async {
  await ensureTimezones();
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
  return plugin;
}

/// هل إشعارات التطبيق مفتوحة من إعدادات النظام؟
Future<bool> notificationsAreEnabled() async {
  try {
    final plugin = await initLocalNotifications();
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.areNotificationsEnabled() ?? false;
  } catch (_) {
    // لو البلجن مش متاح (اختبار مثلًا) بنفترض إنها مفتوحة، عشان ما نعرضش
    // تحذير كاذب للمستخدم.
    return true;
  }
}

/// بيطلب إذن الإشعارات. بيرجع false لو المستخدم رفض.
Future<bool> askNotificationsPermission() async {
  final plugin = await initLocalNotifications();
  final android = plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  return await android?.requestNotificationsPermission() ?? false;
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
