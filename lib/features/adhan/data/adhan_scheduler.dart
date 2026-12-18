import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/notifications/local_notifications.dart';
import '../../../core/system/audio_channel.dart';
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

  /// بيطلب إذن الإشعارات من خلال النسخة المشتركة.
  Future<bool> requestNotificationPermission() => askNotificationsPermission();

  /// هل الإشعارات مفتوحة من إعدادات النظام؟
  Future<bool> notificationsEnabled() => notificationsAreEnabled();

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

    final sound = await _notificationSound(settings);
    final channelId = _channelIdFor(settings);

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
        notificationDetails: _detailsFor(alert, sound, channelId),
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
      return RawResourceAndroidNotificationSound(sound.rawName ?? 'adhan');
    }
    final path = settings.customSoundPath;
    if (path == null || path.isEmpty) {
      return const RawResourceAndroidNotificationSound('adhan');
    }
    final uri = await soundContentUri(path);
    if (uri == null) {
      return const RawResourceAndroidNotificationSound('adhan');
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

  tz.TZDateTime _at(DateTime time) => nextInstanceOf(time.hour, time.minute);
}
