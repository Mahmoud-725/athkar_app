import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// تخزين عدّادات الأذكار: بيتحفظ مع اليوم اللي اتقال فيه.
///
/// لو اليوم اتغيّر، العدّادات بتبدأ من صفر من غير ما نمسح حاجة قبل ما نتأكد
/// إن اليوم فعلاً جديد، عشان قفل التطبيق وفتحه تاني في نفس اليوم ما يضيّعش
/// التقدم.
class AdhkarStore {
  const AdhkarStore();

  static const String key = 'azdhikr';

  /// بيرجع (تاريخ آخر حفظ، العدّادات).
  Future<AdhkarCounts> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return const AdhkarCounts();
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final counts = <String, int>{};
      final saved = json['c'];
      if (saved is Map) {
        saved.forEach((key, value) {
          if (key is String && value is num) counts[key] = value.toInt();
        });
      }
      return AdhkarCounts(
        date: json['d'] as String?,
        counts: counts,
      );
    } catch (_) {
      // تخزين تالف: نبدأ من صفر بدل ما الشاشة تقع.
      return const AdhkarCounts();
    }
  }

  Future<void> save(String date, Map<String, int> counts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode(<String, dynamic>{'d': date, 'c': counts}),
      );
    } catch (_) {
      // مفيش تخزين متاح: العدّاد بيفضل شغال في الذاكرة.
    }
  }
}

class AdhkarCounts {
  const AdhkarCounts({this.date, this.counts = const <String, int>{}});

  final String? date;
  final Map<String, int> counts;
}
