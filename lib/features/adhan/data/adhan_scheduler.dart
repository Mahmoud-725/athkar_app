import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/notifications/local_notifications.dart';
import '../../../core/system/audio_channel.dart';
import '../../prayer/domain/prayer_models.dart';
import '../domain/adhan_settings.dart';
import '../domain/adhan_plan.dart';
import '../domain/adhan_sound.dart';

/// جدولة إشعارات الأذان لكل صلاة على مواقيتها الحقيقية.
///
/// بنجدول أفق من الأيام (كل صلاة منبه لوحده بوقتها)، وبنعيد الجدولة عند فتح
/// التطبيق وعند تغيّر اليوم أو الإعدادات.
class AdhanScheduler {
  AdhanScheduler();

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

  /// بيطلب إذن الإشعارات من خلال النسخة المشتركة.
  Future<bool> requestNotificationPermission() => askNotificationsPermission();

  /// هل الإشعارات مفتوحة من إعدادات النظام؟
  Future<bool> notificationsEnabled() => notificationsAreEnabled();

  /// بيمسح كل إشعارات الأذان المجدولة (كل أيام الأفق).
  Future<void> cancelAll() async {
    final plugin = await _ensure();
    for (var d = 0; d < kAdhanHorizonDays; d++) {
      for (final slot in AdhanSettings.prayers) {
        await plugin.cancel(id: adhanAlarmId(d, slot));
        await plugin.cancel(id: adhanPreAlarmId(d, slot));
      }
    }
  }

  /// بيجدول الأذان على مواقيت الأيام [days] الحقيقية.
  ///
  /// كل صلاة إشعار لوحده بوقتها بالظبط — مش منبه متكرر على نفس الساعة كل
  /// يوم — لأن المواقيت بتتغير يوم بيوم. والقائمة نفسها بتتخطى أي وقت عدّى
  /// (شوف [planAdhanAlarms])، فمستحيل يتسجل منبه وقته فات.
  Future<void> reschedule({
    required AdhanSettings settings,
    required List<PrayerDay> days,
    bool exact = true,
  }) async {
    final plugin = await _ensure();
    await cancelAll();

    final alarms = planAdhanAlarms(
      days: days,
      settings: settings,
      now: DateTime.now(),
    );
    if (alarms.isEmpty) return;

    final sound = await _notificationSound(settings);
    final channelId = _channelIdFor(settings);

    for (final alarm in alarms) {
      final when = tz.TZDateTime.from(alarm.when, tz.local);
      // حماية تانية قبل التسجيل: لو الوقت عدّى في نفس اللحظة، منسجلهوش.
      if (!when.isAfter(tz.TZDateTime.now(tz.local))) continue;

      await plugin.zonedSchedule(
        id: alarm.id,
        title: alarm.isPre
            ? 'باقي ${alarm.preMinutes} دقيقة على ${alarm.slot.arabicName}'
            : 'حان الآن وقت صلاة ${alarm.slot.arabicName}',
        body: alarm.isPre ? 'استعد للصلاة' : 'الله أكبر',
        scheduledDate: when,
        notificationDetails: alarm.isPre
            ? _silentDetails()
            : _detailsFor(
                settings.alertFor(alarm.slot),
                sound,
                channelId,
              ),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: alarm.isPre
            ? 'adhan-pre:${alarm.slot.name}'
            : 'adhan:${alarm.slot.name}',
      );
    }
  }

  /// قناة الإشعارات بتحمل الصوت المختار في معرّفها، لأن أندرويد 8+ مش
  /// بيسمح بتغيير صوت قناة موجودة — قناة جديدة بتعمل صوت جديد.
  String _channelIdFor(AdhanSettings settings) {
    final sound = settings.sound;
    if (sound.isCustom) {
      final key = settings.customSoundPath?.hashCode.toRadixString(16) ?? 'none';
      return 'adhan_sound_custom_$key';
    }
    return 'adhan_sound_${sound.id}';
  }

  /// صوت الإشعار: مورد مدمج، أو الملف اللي المستخدم اختاره، وإلا الأذان
  /// الافتراضي لو الملف المخصص مش متاح.
  Future<AndroidNotificationSound?> _notificationSound(
    AdhanSettings settings,
  ) async {
    final sound = settings.sound;
    if (!sound.isCustom) {
      return RawResourceAndroidNotificationSound(
        sound.rawName ?? AdhanSound.defaultSound.rawName ?? '',
      );
    }
    final path = settings.customSoundPath;
    if (path == null || path.isEmpty) {
      return RawResourceAndroidNotificationSound(
        AdhanSound.defaultSound.rawName ?? '',
      );
    }
    final uri = await soundContentUri(path);
    if (uri == null) {
      return RawResourceAndroidNotificationSound(
        AdhanSound.defaultSound.rawName ?? '',
      );
    }
    return UriAndroidNotificationSound(uri);
  }

  NotificationDetails _detailsFor(
    PrayerAlert alert,
    AndroidNotificationSound? sound,
    String channelId,
  ) {
    final withSound = alert.mode == AdhanMode.sound;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        withSound ? channelId : 'adhan_silent',
        withSound ? 'الأذان (بصوت)' : 'الأذان (صامت)',
        channelDescription: 'إشعار وقت كل صلاة',
        importance: Importance.max,
        priority: Priority.high,
        playSound: withSound,
        sound: withSound ? sound : null,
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
}
