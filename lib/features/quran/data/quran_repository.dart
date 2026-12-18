import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/quran_models.dart';

/// بيقرا نص المصحف وحدود الصفحات من أصل مدمج في التطبيق.
///
/// الأصل (`assets/data/quran_pages.json`) متولّد من نص Tanzil العثماني
/// (حرفيًا، من غير أي تعديل) + حدود صفحات متحقق منها بمصدرين مستقلين.
class QuranRepository {
  const QuranRepository();

  /// ملف البيانات متحفظ في docs/quran لحد ما شاشة المصحف ترجع؛ وقتها
  /// بيتنقل لـ assets/data ويتربط في pubspec.
  static const String assetPath = 'docs/quran/quran_pages.json';

  Future<QuranData> load() async {
    final raw = await rootBundle.loadString(assetPath);
    return parse(raw);
  }

  QuranData parse(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;

    final surahs = <SurahInfo>[
      for (final item in json['surahs'] as List<dynamic>)
        SurahInfo(
          number: (item as Map<String, dynamic>)['n'] as int,
          name: item['name'] as String,
          ayahCount: item['ayat'] as int,
        ),
    ];

    final juzStarts = <String>[
      for (final item in json['juz'] as List<dynamic>) item as String,
    ];

    // الجزء بتاع كل صفحة: آخر جزء بدايته قبل أو عند أول آية في الصفحة.
    final juzIndexByKey = <String, int>{
      for (var i = 0; i < juzStarts.length; i++) juzStarts[i]: i + 1,
    };

    final pages = <QuranPageData>[];
    var currentJuz = 1;
    for (final page in json['pages'] as List<dynamic>) {
      final map = page as Map<String, dynamic>;
      final verses = <QuranVerse>[];
      for (final entry in map['v'] as List<dynamic>) {
        final triple = entry as List<dynamic>;
        final key = triple[0] as String;
        final parts = key.split(':');
        final juz = juzIndexByKey[key];
        if (juz != null) currentJuz = juz;
        verses.add(
          QuranVerse(
            surah: int.parse(parts[0]),
            ayah: int.parse(parts[1]),
            text: triple[1] as String,
            hasSajda: (triple[2] as int) == 1,
          ),
        );
      }
      pages.add(
        QuranPageData(
          number: map['p'] as int,
          verses: verses,
          juz: currentJuz,
        ),
      );
    }

    return QuranData(
      surahs: surahs,
      juzStarts: juzStarts,
      pages: pages,
      sourceNote: json['source'] as String? ?? '',
    );
  }
}
