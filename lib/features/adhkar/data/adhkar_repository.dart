import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../domain/dhikr.dart';

/// تحميل الأذكار من `assets/adhkar/adhkar.json`.
///
/// الملف مصدره حصن المسلم بترخيص MIT (التفاصيل في docs/ADHKAR_SOURCE.md).
/// أي ذكر ناقص نص أو تكرار بيتشال، وعدد اللي اتشال بيتحسب في
/// [AdhkarCollection.skipped]. المرجع اختياري (الذكور اللي جاية من رفيق
/// مالهاش مرجع)، والفضل اختياري كمان.
class AdhkarRepository {
  const AdhkarRepository({this.assetPath = 'assets/adhkar/adhkar.json'});

  final String assetPath;

  Future<List<AdhkarCollection>> load() async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final groups = (decoded['groups'] as List<dynamic>? ?? <dynamic>[]);

    final result = <AdhkarCollection>[];
    for (final group in groups) {
      final map = group as Map<String, dynamic>;
      final period = AdhkarPeriodText.fromKey(map['id'] as String? ?? '');
      if (period == null) continue;

      final items = <Dhikr>[];
      var skipped = 0;
      for (final entry in (map['items'] as List<dynamic>? ?? <dynamic>[])) {
        final item = entry as Map<String, dynamic>;
        // النصوص فيها \r\n من المصدر، بنوحّدها على \n عشان تتعرض فقرات
        // منفصلة في الكارت مش سطر واحد ملزوق.
        final text = (item['text'] as String? ?? '')
            .replaceAll('\r\n', '\n')
            .replaceAll('\r', '\n')
            .trim();
        final reference = (item['reference'] as String? ?? '')
            .replaceAll('\r\n', ' ')
            .replaceAll('\r', ' ')
            .replaceAll('\n', ' ')
            .trim();
        final count = item['count'];
        if (text.isEmpty || count is! int || count <= 0) {
          skipped++;
          continue;
        }
        items.add(
          Dhikr(
            id: item['id'] as String? ?? '${period.storageKey}-${items.length}',
            text: text,
            repeat: count,
            reference: reference,
            fadl: (item['fadl'] as String? ?? '').replaceAll('\r\n', ' ').trim(),
            chapter: item['chapter'] as String?,
          ),
        );
      }
      result.add(
        AdhkarCollection(period: period, items: items, skipped: skipped),
      );
    }
    return result;
  }
}
