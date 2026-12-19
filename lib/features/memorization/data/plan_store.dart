import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/plan_models.dart';

/// تخزين الخطة والأرشيف بنفس مفاتيح رفيق: azplan2 وazplans1.
class PlanStore {
  const PlanStore();

  static const String planKey = 'azplan2';
  static const String archiveKey = 'azplans1';

  /// نسخة خام من الأرشيف قبل أي تنضيف، عشان أي حاجة تتحفظ ترجع.
  static const String archiveBackupKey = 'azplans1_bak';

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

    return MemorizationState(
      plan: plan,
      log: log,
      archive: await _dedupe(prefs, archive, archiveRaw),
    );
  }

  /// بيشيل بس النسخ اللي هي نسخة طبق الأصل من نفس الخطة وفي نفس يوم الأرشفة.
  ///
  /// الضغط المتكرر على «ابدأ الخطة» كان بيضيف نسخة مطابقة كل مرة، ودي اللي
  /// بتتشال هنا. أي خطة مختلفة في حاجة، أو نفس الخطة متأرشفة في يوم تاني
  /// (يعني تجربة منفصلة)، بتفضل زي ما هي.
  Future<List<ArchivedPlan>> _dedupe(
    SharedPreferences prefs,
    List<ArchivedPlan> archive,
    String? raw,
  ) async {
    if (archive.length < 2) return archive;
    final kept = <ArchivedPlan>[];
    final seen = <String>{};
    for (final item in archive) {
      final key = '${jsonEncode(item.plan.toJson())}|${item.date}';
      if (seen.add(key)) kept.add(item);
    }
    if (kept.length == archive.length) return archive;

    // نسخة خام مرة واحدة قبل أول تنضيف، وما تتكتبش تاني فوق نفسها.
    if (raw != null && prefs.getString(archiveBackupKey) == null) {
      await prefs.setString(archiveBackupKey, raw);
    }
    // بنكتب الأرشيف النضيف بس، من غير ما نلمس azplan2 (الخطة والسجل).
    await prefs.setString(
      archiveKey,
      jsonEncode(<dynamic>[for (final item in kept) item.toJson()]),
    );
    return kept;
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
