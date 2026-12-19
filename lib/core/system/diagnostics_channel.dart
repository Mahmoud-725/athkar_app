import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('athkar/diagnostics');

/// حالة الجدولة كما يراها النظام نفسه، مش كما يتذكرها التطبيق.
class DiagnosticsStatus {
  const DiagnosticsStatus({
    required this.exactAlarmsAllowed,
    required this.ignoringBatteryOptimizations,
    required this.notificationsEnabled,
    required this.scheduledAlarms,
    required this.testScheduledAt,
    required this.testFiredAt,
    required this.deviceNow,
    required this.timeZoneId,
    required this.tzOffsetMinutes,
    required this.lastSettingsAction,
  });

  /// إذن المنبهات الدقيقة (canScheduleExactAlarms).
  final bool exactAlarmsAllowed;

  /// التطبيق مستثنى من تحسين البطارية.
  final bool ignoringBatteryOptimizations;

  /// إشعارات التطبيق مفتوحة من النظام.
  final bool notificationsEnabled;

  /// عدد المنبهات الموجودة فعلًا في AlarmManager (-1 لو مش معروف).
  final int scheduledAlarms;

  /// آخر مرة اتضبط فيها منبه اختبار.
  final DateTime? testScheduledAt;

  /// آخر مرة وصل فيها منبه اختبار فعلًا.
  final DateTime? testFiredAt;

  /// الوقت الحالي كما يراه الجهاز.
  final DateTime? deviceNow;

  /// المنطقة الزمنية للجهاز (مثال: Africa/Cairo).
  final String timeZoneId;

  /// فرق التوقيت الحالي عن UTC بالدقايق.
  final int tzOffsetMinutes;

  /// نتيجة آخر محاولة تفتيح شاشة إعدادات: request / settings / app / failed.
  final String lastSettingsAction;

  /// هل آخر اختبار وصل بعد ما اتضبط؟
  bool get testArrived {
    final scheduled = testScheduledAt;
    final fired = testFiredAt;
    if (scheduled == null || fired == null) return false;
    return fired.isAfter(scheduled.subtract(const Duration(seconds: 5)));
  }

  factory DiagnosticsStatus.fromMap(Map<Object?, Object?> map) {
    DateTime? time(Object? value) {
      if (value is int && value > 0) {
        return DateTime.fromMillisecondsSinceEpoch(value);
      }
      return null;
    }

    return DiagnosticsStatus(
      exactAlarmsAllowed: (map['exactAlarmsAllowed'] as bool?) ?? false,
      ignoringBatteryOptimizations:
          (map['ignoringBatteryOptimizations'] as bool?) ?? false,
      notificationsEnabled: (map['notificationsEnabled'] as bool?) ?? false,
      scheduledAlarms: (map['scheduledAlarms'] as int?) ?? -1,
      testScheduledAt: time(map['testScheduledAt']),
      testFiredAt: time(map['testFiredAt']),
      deviceNow: time(map['nowMillis']),
      timeZoneId: (map['timeZoneId'] as String?) ?? '',
      tzOffsetMinutes: (map['tzOffsetMinutes'] as int?) ?? 0,
      lastSettingsAction: (map['lastSettingsAction'] as String?) ?? '',
    );
  }
}

/// بيقرا الحالة من النظام. بيرجع null لو القناة مش متاحة (اختبار مثلًا).
Future<DiagnosticsStatus?> readDiagnostics() async {
  try {
    final map = await _channel.invokeMapMethod<Object?, Object?>('status');
    if (map == null) return null;
    return DiagnosticsStatus.fromMap(map);
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

/// بيضبط منبه اختبار بعد [seconds] ثانية بنفس آلية المنبهات الدقيقة.
Future<bool> scheduleTestAlarm({int seconds = 120}) async {
  try {
    final ok = await _channel.invokeMethod<bool>(
      'scheduleTestAlarm',
      <String, Object>{'seconds': seconds},
    );
    return ok ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

Future<void> openExactAlarmSettings() async {
  try {
    await _channel.invokeMethod<bool>('openExactAlarmSettings');
  } on PlatformException {
    // مفيش شاشة للإذن ده على النسخة دي من أندرويد.
  } on MissingPluginException {
    // مفيش قناة (اختبار).
  }
}

/// بيرجع المسار اللي اتفتح: request / settings / app / failed.
Future<String> openBatterySettings() async {
  try {
    final result = await _channel.invokeMethod<String>('openBatterySettings');
    return result ?? 'failed';
  } on PlatformException {
    return 'failed';
  } on MissingPluginException {
    return 'failed';
  }
}
