import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/memorization_models.dart';

/// تخزين خطة الحفظ وسجل الأيام محليًا.
class MemorizationStore {
  const MemorizationStore();

  static const String _planKey = 'memorization.plan';
  static const String _logKey = 'memorization.log';

  Future<MemorizationState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final planRaw = prefs.getString(_planKey);
    final logRaw = prefs.getString(_logKey);

    var plan = const MemorizationPlan();
    if (planRaw != null) {
      try {
        plan = MemorizationPlan.fromJson(
          jsonDecode(planRaw) as Map<String, dynamic>,
        );
      } catch (_) {
        plan = const MemorizationPlan();
      }
    }

    final log = <String, int>{};
    if (logRaw != null) {
      try {
        final decoded = jsonDecode(logRaw) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          if (value is int) log[key] = value;
        });
      } catch (_) {
        // سجل تالف بيتبدأ من جديد بدل ما الشاشة تقع.
      }
    }
    return MemorizationState(plan: plan, log: log);
  }

  Future<void> save(MemorizationState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_planKey, jsonEncode(state.plan.toJson()));
    await prefs.setString(_logKey, jsonEncode(state.log));
  }
}
