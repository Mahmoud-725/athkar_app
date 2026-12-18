import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/plan_models.dart';

/// تخزين الخطة والأرشيف بنفس مفاتيح رفيق: azplan2 وazplans1.
class PlanStore {
  const PlanStore();

  static const String planKey = 'azplan2';
  static const String archiveKey = 'azplans1';

  Future<MemorizationState> load() async {
    final prefs = await SharedPreferences.getInstance();
    var plan = const MemorizationPlan();
    var log = <String, DayLog>{};

    final planRaw = prefs.getString(planKey);
    if (planRaw != null) {
      try {
        final json = jsonDecode(planRaw) as Map<String, dynamic>;
        plan = MemorizationPlan.fromJson(json);
        log = MemorizationPlan.logFromJson(json);
      } catch (_) {
        // خطة تالفة بتبدأ من جديد بدل ما الشاشة تقع.
        plan = const MemorizationPlan();
        log = <String, DayLog>{};
      }
    }

    final archive = <ArchivedPlan>[];
    final archiveRaw = prefs.getString(archiveKey);
    if (archiveRaw != null) {
      try {
        for (final item in jsonDecode(archiveRaw) as List<dynamic>) {
          archive.add(ArchivedPlan.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        // أرشيف تالف بيتشال.
      }
    }

    return MemorizationState(plan: plan, log: log, archive: archive);
  }

  Future<void> save(MemorizationState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      planKey,
      jsonEncode(state.plan.toJson(log: state.log)),
    );
    await prefs.setString(
      archiveKey,
      jsonEncode(<dynamic>[for (final item in state.archive) item.toJson()]),
    );
  }

  /// مسح الخطة الحالية (إنهاء الخطة) مع الاحتفاظ بالأرشيف.
  Future<void> clearPlan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(planKey);
  }
}
