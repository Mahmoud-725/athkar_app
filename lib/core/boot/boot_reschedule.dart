import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/adhan/data/adhan_scheduler.dart';
import '../../features/adhan/data/adhan_debug_log.dart';
import '../../features/adhan/domain/adhan_settings.dart';
import '../../features/prayer/domain/prayer_models.dart';
import '../../features/prayer/providers/prayer_providers.dart';
import '../notifications/local_notifications.dart';

/// مرجع حقيقي للـ entrypoint. الـ AOT بيشيل أي دالة مش مستخدمة، والكود
/// الأصلي بينده [adhanBootReschedule] بالاسم من Kotlin فمش شايفه — المرجع ده
/// في main.dart بيمنع شيله.
final List<Function> bootEntrypoints = <Function>[adhanBootReschedule];

/// بيتشغّل من AdhanBootReceiver بعد إعادة تشغيل الموبايل أو تحديث التطبيق.
///
/// الفكرة: بدل ما أندرويد يرجّع المنبهات القديمة زي ما هي (وكان بيرجّع كمان
/// اللي وقتها عدّى فيضرب على طول)، التطبيق بيحسب المواقيت من جديد من آخر
/// مكان وإعدادات محفوظة، ويسجّل الأيام الجاية بس.
@pragma('vm:entry-point')
Future<void> adhanBootReschedule() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AdhanDebugLog.add('boot/time reschedule entrypoint called');
  try {
    await ensureTimezones();
    final prefs = await SharedPreferences.getInstance();

    // المكان: المدينة اليدوية أولًا، وإلا آخر موقع معروف من الجهاز.
    AppLocation? location;
    final manualRaw = prefs.getString('location.manualCity');
    if (manualRaw != null) {
      final city = CityOption.fromJson(
        jsonDecode(manualRaw) as Map<String, dynamic>,
      );
      location = city.toLocation();
    } else {
      final lastRaw = prefs.getString('location.lastKnown');
      if (lastRaw != null) {
        location = AppLocation.fromJson(
          jsonDecode(lastRaw) as Map<String, dynamic>,
        );
      }
    }
    // مفيش مكان محفوظ خالص: بنكمل بالقاهرة (نفس الاحتياطي اللي الشاشة
    // بتعرضه) بدل ما نرجع من غير ما نسجّل أي منبه — ده كان بيخلي التطبيق
    // ما يذّنش خالص بعد التحديث لو الموقع ما اتحفظش.
    location ??= AppLocation.cairoFallback;

    final calcRaw = prefs.getString('prayer.calculation');
    final calc = calcRaw == null
        ? const CalculationSettings()
        : CalculationSettings.fromJson(
            jsonDecode(calcRaw) as Map<String, dynamic>,
          );

    final adhanRaw = prefs.getString(AdhanSettings.prefsKey);
    if (adhanRaw == null) return;
    final adhan = AdhanSettings.fromJson(
      jsonDecode(adhanRaw) as Map<String, dynamic>,
    );

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = <PrayerDay>[
      for (var d = 0; d < kAdhanHorizonDays; d++)
        computePrayerDay(
          day: DateTime(today.year, today.month, today.day + d),
          location: location,
          settings: calc,
        ),
    ];

    final scheduler = AdhanScheduler();
    if (!adhan.anyEnabled) {
      await scheduler.cancelAll();
      return;
    }
    await scheduler.reschedule(settings: adhan, days: days);
  } catch (_) {
    // البوت مش مكان يعطّل حاجة: التطبيق بيعيد الجدولة أول ما يتفتح.
  }
}
