import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/notifications/local_notifications.dart';
import '../../../core/system/audio_channel.dart';
import '../../prayer/domain/prayer_models.dart';
import '../domain/adhan_plan.dart';
import '../domain/adhan_settings.dart';
import '../domain/adhan_sound.dart';
import 'adhan_debug_log.dart';

/// نتيجة آخر محاولة جدولة. بتتحفظ وبتتعرض في شاشة الأذان عشان الفشل ما
/// يبقاش صامت زي ما كان.
class AdhanScheduleResult {
  const AdhanScheduleResult({
    required this.scheduled,
    required this.inexact,
    required this.failed,
    this.adhanCount = 0,
    this.preCount = 0,
    this.firstWhen,
    this.firstSlot,
    this.firstIsPre = false,
    this.error,
    this.at,
  });

  /// عدد المنبهات اللي اتسجلت فعلًا (أذان + تذكيرات).
  final int scheduled;

  /// منها أذان.
  final int adhanCount;

  /// منها تذكير قبل الأذان.
  final int preCount;

  /// منها اللي اتسجل بوقت تقريبي (إذن المنبهات الدقيقة مش ممنوح).
  final int inexact;

  /// عدد اللي فشل تسجيله.
  final int failed;

  /// أقرب وقت مجدول.
  final DateTime? firstWhen;

  /// صلاة أقرب تنبيه.
  final PrayerSlot? firstSlot;

  /// هل أقرب تنبيه تذكير قبل الأذان (مش الأذان نفسه)؟
  final bool firstIsPre;

  /// كود آخر خطأ، لو فيه.
  final String? error;

  /// وقت المحاولة.
  final DateTime? at;

  bool get hasProblem => failed > 0 || scheduled == 0;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'scheduled': scheduled,
    'adhanCount': adhanCount,
    'preCount': preCount,
    'inexact': inexact,
    'failed': failed,
    'firstWhen': firstWhen?.toIso8601String(),
    'firstSlot': firstSlot?.name,
    'firstIsPre': firstIsPre,
    'error': error,
    'at': at?.toIso8601String(),
  };

  factory AdhanScheduleResult.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? value) =>
        value is String ? DateTime.tryParse(value) : null;
    return AdhanScheduleResult(
      scheduled: (json['scheduled'] as num?)?.toInt() ?? 0,
      adhanCount: (json['adhanCount'] as num?)?.toInt() ?? 0,
      preCount: (json['preCount'] as num?)?.toInt() ?? 0,
      inexact: (json['inexact'] as num?)?.toInt() ?? 0,
      failed: (json['failed'] as num?)?.toInt() ?? 0,
      firstWhen: parse(json['firstWhen']),
      firstSlot: PrayerSlot.values
          .where((slot) => slot.name == json['firstSlot'])
          .firstOrNull,
      firstIsPre: (json['firstIsPre'] as bool?) ?? false,
      error: json['error'] as String?,
      at: parse(json['at']),
    );
  }

  static const AdhanScheduleResult empty = AdhanScheduleResult(
    scheduled: 0,
    inexact: 0,
    failed: 0,
  );
}

/// جدولة إشعارات الأذان لكل صلاة على مواقيتها الحقيقية.
///
/// بنجدول أفق من الأيام (كل صلاة منبه لوحده بوقتها)، وبنعيد الجدولة عند فتح
/// التطبيق وعند تغيّر اليوم أو الإعدادات.
class AdhanScheduler {
  AdhanScheduler();

  /// مفتاح آخر نتيجة جدولة.
  static const String statusKey = 'adhan.scheduleStatus';

  /// أسماء ملفات التذكير المدمجة: صلاة لكل ملف، وملف خاص بالجمعة بدل الظهر.
  static const List<String> preRawNames = <String>[
    'pre_fajr',
    'pre_dhuhr',
    'pre_asr',
    'pre_maghrib',
    'pre_isha',
    'pre_jumua',
  ];

  /// ملف التذكير المناسب للصلاة. يوم الجمعة الظهر بياخد ملف الجمعة.
  static String preRawNameFor(PrayerSlot slot, {bool isFriday = false}) {
    if (isFriday && slot == PrayerSlot.dhuhr) return 'pre_jumua';
    return 'pre_${slot.name}';
  }

  /// قناة تذكير كل صوت. معرّف جديد لكل صوت لأن أندرويد مش بيسمح بتغيير
  /// صوت قناة اتعملت خلاص. v3: الصوت بقى على مسار المنبه (USAGE_ALARM)
  /// بأهمية قصوى، وده مش ممكن تغييره على قناة موجودة، فمحتاج قناة جديدة.
  static String preChannelIdFor(String rawName) =>
      'adhan_pre_${rawName.replaceFirst('pre_', '')}_v3';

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
  /// القائمة بتتخطى أي وقت عدّى ([planAdhanAlarms])، ولو إذن المنبهات الدقيقة
  /// مش ممنوح بنسجل بوقت تقريبي بدل ما نسيبه يضيع، وبنرجّع نتيجة بتتعرض في
  /// الشاشة.
  Future<AdhanScheduleResult> reschedule({
    required AdhanSettings settings,
    required List<PrayerDay> days,
  }) async {
    final plugin = await _ensure();
    await cancelAll();

    await AdhanDebugLog.add('reschedule start');
    final alarms = planAdhanAlarms(
      days: days,
      settings: settings,
      now: DateTime.now(),
    );
    if (alarms.isEmpty) {
      await AdhanDebugLog.add('reschedule done: no alarms planned');
      final result = AdhanScheduleResult(
        scheduled: 0,
        inexact: 0,
        failed: 0,
        at: DateTime.now(),
      );
      await _persist(result);
      return result;
    }

    final sound = await _notificationSound(settings);
    final channelId = _channelIdFor(settings);
    // صوت تذكير كل صلاة: ملفها المدمج (والجمعة ملفها).
    final preSounds = <String, AndroidNotificationSound?>{
      for (final name in preRawNames)
        name: RawResourceAndroidNotificationSound(name),
    };
    // القنوات بتتعمل قبل أي جدولة: لو مش موجودة الإشعار مش هيظهر.
    await _ensureChannels(plugin, channelId, sound, preSounds);

    var scheduled = 0;
    var adhanCount = 0;
    var preCount = 0;
    var inexact = 0;
    var failed = 0;
    String? firstError;
    DateTime? firstWhen;
    PrayerSlot? firstSlot;
    var firstIsPre = false;

    for (final alarm in alarms) {
      final when = tz.TZDateTime.from(alarm.when, tz.local);
      // حماية تانية قبل التسجيل: لو الوقت عدّى في نفس اللحظة، منسجلهوش.
      if (!when.isAfter(tz.TZDateTime.now(tz.local))) continue;

      final preRawName = preRawNameFor(
        alarm.slot,
        isFriday: alarm.isFriday,
      );
      final details = alarm.isPre
          ? _preDetails(
              settings.alertFor(alarm.slot),
              preRawName,
              alarm.displayName,
              preSounds[preRawName],
            )
          : _detailsFor(settings.alertFor(alarm.slot), sound, channelId);
      final title = alarm.isPre
          ? 'باقي ${alarm.preMinutes} دقيقة على ${alarm.displayName}'
          : 'حان الآن وقت صلاة ${alarm.displayName}';
      final body = alarm.isPre ? 'استعد للصلاة' : 'الله أكبر';
      final payload = alarm.isPre
          ? 'adhan-pre:${alarm.slot.name}'
          : 'adhan:${alarm.slot.name}';

      var usedInexact = false;
      try {
        await plugin.zonedSchedule(
          id: alarm.id,
          title: title,
          body: body,
          scheduledDate: when,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: payload,
        );
      } on PlatformException {
        // إذن المنبهات الدقيقة مش ممنوح (أو اتسحب): بنسجل غير دقيق بدل ما
        // الإشعار يضيع خالص.
        try {
          await plugin.zonedSchedule(
            id: alarm.id,
            title: title,
            body: body,
            scheduledDate: when,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: payload,
          );
          usedInexact = true;
        } catch (retryError) {
          failed++;
          firstError ??= retryError is PlatformException
              ? retryError.code
              : retryError.toString();
          continue;
        }
      } catch (error) {
        failed++;
        firstError ??= error.toString();
        continue;
      }

      scheduled++;
      if (alarm.isPre) {
        preCount++;
      } else {
        adhanCount++;
      }
      if (usedInexact) inexact++;
      // «أقرب تنبيه» = الأقرب فعلًا بالوقت، مش أول واحد في الترتيب
      // (التذكير بييجي بعد الأذان في القائمة وهو قبل منه في الوقت).
      if (firstWhen == null || alarm.when.isBefore(firstWhen)) {
        firstWhen = alarm.when;
        firstSlot = alarm.slot;
        firstIsPre = alarm.isPre;
      }
    }

    await AdhanDebugLog.add(
      'reschedule done: scheduled=$scheduled adhan=$adhanCount pre=$preCount '
      'inexact=$inexact failed=$failed',
    );
    final result = AdhanScheduleResult(
      scheduled: scheduled,
      adhanCount: adhanCount,
      preCount: preCount,
      inexact: inexact,
      failed: failed,
      firstWhen: firstWhen,
      firstSlot: firstSlot,
      firstIsPre: firstIsPre,
      error: firstError,
      at: DateTime.now(),
    );
    await _persist(result);
    return result;
  }

  Future<void> _persist(AdhanScheduleResult result) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(statusKey, jsonEncode(result.toJson()));
    } catch (_) {
      // التخزين مش متاح: النتيجة بتفضل في الذاكرة.
    }
  }

  /// آخر نتيجة جدولة محفوظة.
  static Future<AdhanScheduleResult?> readStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(statusKey);
      if (raw == null) return null;
      return AdhanScheduleResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// بتتأكد إن قنوات الإشعارات موجودة قبل الجدولة.
  Future<void> _ensureChannels(
    FlutterLocalNotificationsPlugin plugin,
    String channelId,
    AndroidNotificationSound? sound,
    Map<String, AndroidNotificationSound?> preSounds,
  ) async {
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    try {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          channelId,
          'الأذان (بصوت)',
          description: 'إشعار وقت كل صلاة',
          importance: Importance.max,
          playSound: true,
          sound: sound,
        ),
      );
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          'adhan_silent',
          'الأذان (صامت)',
          description: 'إشعار وقت كل صلاة من غير صوت',
          importance: Importance.max,
          playSound: false,
        ),
      );
      for (final name in preRawNames) {
        final label = name.replaceFirst('pre_', '');
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            preChannelIdFor(name),
            'تذكير قبل الصلاة ($label)',
            description: 'تنبيه قبل وقت الصلاة بدقايق',
            // أهمية قصوى + الصوت على مسار المنبه: بيفضل مسموع حتى لو
            // الجهاز على صامت أو اهتزاز، وبيتظبط بفوليوم المنبه.
            importance: Importance.max,
            playSound: true,
            sound: preSounds[name],
            enableVibration: true,
            bypassDnd: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
      }
    } catch (_) {
      // لو القناة موجودة أصلًا أو الإنشاء فشل، الجدولة نفسها هتوضح.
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

  /// صوت تذكير الصلاة: الملف المدمج بتاعها لو موجود، وإلا null (يعني
  /// الصوت الافتراضي للنظام) — عمره ما يبقى صامت من غير ما المستخدم يطلب.
  /// تذكير ما قبل الأذان: صوت قصير «اقتربت صلاة …» بتاع الصلاة نفسها،
  /// بأهمية عالية وباهتزاز لو المستخدم مفعّله.
  NotificationDetails _preDetails(
    PrayerAlert alert,
    String rawName,
    String label,
    AndroidNotificationSound? sound,
  ) => NotificationDetails(
    android: AndroidNotificationDetails(
      preChannelIdFor(rawName),
      'تذكير قبل الصلاة ($label)',
      channelDescription: 'تنبيه قبل وقت الصلاة بدقايق',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: sound,
      enableVibration: alert.vibrate,
      // مسار المنبه (مش مسار الإشعارات): أعلى صوت، ومسموع في الصامت.
      audioAttributesUsage: AudioAttributesUsage.alarm,
      category: AndroidNotificationCategory.alarm,
    ),
  );
}
