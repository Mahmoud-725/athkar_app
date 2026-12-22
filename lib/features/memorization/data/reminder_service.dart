import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/notifications/local_notifications.dart';
import '../domain/plan_engine.dart';
import '../domain/plan_models.dart';
import '../domain/plan_text.dart';

/// تذكيرات الورد: نفس التلاتة اللي في رفيق (Rcv.planFire).
///
/// رفيق بيبني النص وقت الإشعار من بايلود `pj`، وهنا بنجدول ١٤ يوم قدام بنص
/// كل يوم جاهز وبنعيد الجدولة مع أي تغيير، فالنص والشرط بيطلعوا نفس النتيجة:
/// - أول اليوم: «خطة الحفظ، ورد اليوم» / «ورد جديد: …» + «مراجعة: …».
/// - نص اليوم: «بقي من ورد اليوم» (بس لو فيه حاجة ناقصة).
/// - ميعاد الورد: «موعد الورد» (بس لو فيه حاجة ناقصة).
/// اليوم اللي اتعلّم ورده ومراجعته مش بيوصله غير إشعار أول اليوم.
class ReminderService {
  ReminderService();

  static const int baseId = 1201;
  static const int slots = 3;
  static const int horizonDays = 14;

  /// نفس قناة رفيق: azkar_plan / «خطة الحفظ».
  static const String channelId = 'azkar_plan';
  static const String channelName = 'خطة الحفظ';
  static const String channelDescription = 'تذكير ورد الحفظ والمراجعة';

  static const String titleStart = 'خطة الحفظ، ورد اليوم';
  static const String titleMid = 'بقي من ورد اليوم';
  static const String titlePortion = 'موعد الورد';
  static const String labelNew = 'ورد جديد: ';
  static const String labelReview = 'مراجعة: ';

  Future<FlutterLocalNotificationsPlugin> get _plugin =>
      initLocalNotifications();

  Future<bool> requestPermission() => askNotificationsPermission();

  /// بيجدول تذكيرات الأيام الجاية. بيرجع عدد الإشعارات اللي اتجدولت.
  Future<int> sync({
    required MemorizationPlan plan,
    required Map<String, DayLog> log,
    required String todayIso,
    required PlanEngine engine,
    required PlanText text,
    bool requestPermissionIfNeeded = false,
  }) async {
    final plugin = await _plugin;
    for (var i = 0; i < slots * horizonDays; i++) {
      await plugin.cancel(id: baseId + i);
    }
    if (!plan.active) return 0;

    var allowed = await notificationsAreEnabled();
    if (!allowed && requestPermissionIfNeeded) {
      allowed = await askNotificationsPermission();
    }
    if (!allowed) return 0;

    final pieces = engine.pieces(plan);
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = 0;
    for (var d = 0; d < horizonDays; d++) {
      final iso = PlanEngine.addDays(todayIso, d);
      final index = engine.idxFor(plan, log, iso);
      if (index < 0 || index >= pieces.length) continue;
      final segs = pieces[index];
      final review = engine.reviewFor(plan, plan.dayOff + index);
      final entry = log[iso];
      final needNew = segs.isNotEmpty && !(entry?.memorizedDone ?? false);
      final needReview = review != null && !(entry?.reviewDone ?? false);

      final newText =
          '${text.segments(segs)}، ${text.pages(plan.edition, segs)}'
          '${_note(text, plan, segs)}';
      final reviewText = review == null
          ? ''
          : text.segments(
              review,
              descending: plan.reviewDirection == PlanDirection.desc,
            );

      for (var s = 0; s < slots; s++) {
        final reminder = plan.reminders[s];
        if (!reminder.enabled) continue;
        // أول اليوم بيتبعت دايمًا زي رفيق؛ التانيين بس لو فيه حاجة ناقصة.
        if (s > 0 && !needNew && !needReview) continue;
        final when = _at(iso, reminder.hour, reminder.minute);
        if (!when.isAfter(now)) continue;
        final body = _body(
          slot: s,
          needNew: needNew,
          needReview: needReview,
          newText: newText,
          reviewText: reviewText,
        );
        if (body.isEmpty) continue;
        await plugin.zonedSchedule(
          id: baseId + d * slots + s,
          title: _titles[s],
          body: body,
          scheduledDate: when,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              channelName,
              channelDescription: channelDescription,
              importance: Importance.high,
              priority: Priority.high,
              enableVibration: true,
              styleInformation: BigTextStyleInformation(''),
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'memorization',
        );
        scheduled++;
      }
    }
    return scheduled;
  }

  Future<void> cancelAll() async {
    final plugin = await _plugin;
    for (var i = 0; i < slots * horizonDays; i++) {
      await plugin.cancel(id: baseId + i);
    }
  }

  static const List<String> _titles = <String>[
    titleStart,
    titleMid,
    titlePortion,
  ];

  String _note(PlanText text, MemorizationPlan plan, List<VerseRange> segs) {
    if (segs.isEmpty) return '';
    final note = text.continueNote(plan.edition, segs.last.end);
    return note.isEmpty ? '' : '، $note';
  }

  String _body({
    required int slot,
    required bool needNew,
    required bool needReview,
    required String newText,
    required String reviewText,
  }) {
    if (slot == 0) {
      final buffer = StringBuffer()
        ..write(labelNew)
        ..write(newText);
      if (reviewText.isNotEmpty) {
        buffer
          ..write('\n')
          ..write(labelReview)
          ..write(reviewText);
      }
      return buffer.toString();
    }
    final parts = <String>[];
    if (needNew) parts.add('$labelNew$newText');
    if (needReview) parts.add('$labelReview$reviewText');
    return parts.join('\n');
  }

  tz.TZDateTime _at(String iso, int hour, int minute) {
    final parts = iso.split('-');
    return tz.TZDateTime(
      tz.local,
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
      hour,
      minute,
    );
  }
}
