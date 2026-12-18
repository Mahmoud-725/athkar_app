import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// المصحف المستخدم في حساب الصفحات.
enum MushafEdition {
  /// مصحف المدينة: 604 صفحة.
  madinah,

  /// مصحف الشمرلي: 522 صفحة.
  shamerli;

  /// مفتاح التخزين زي رفيق ('m' للمدينة و's' للشمرلي).
  static MushafEdition fromKey(String? key) =>
      key == 's' ? MushafEdition.shamerli : MushafEdition.madinah;
}

extension MushafEditionText on MushafEdition {
  String get arabicTitle =>
      this == MushafEdition.madinah ? 'مصحف المدينة' : 'مصحف الشمرلي';

  /// مفتاح التخزين زي رفيق ('m' للمدينة و's' للشمرلي).
  String get storageKey => this == MushafEdition.madinah ? 'm' : 's';

  /// الاسم جوه قايمة الاختيار في شاشة الإعداد.
  String get optionTitle => this == MushafEdition.madinah
      ? 'المدينة، ٦٠٤ صفحة'
      : 'الشمرلي، ٥٢٢ صفحة';

  int get pageCount => this == MushafEdition.madinah ? 604 : 522;

  int get firstPage => this == MushafEdition.madinah ? 1 : 2;
}

/// فهرس القرآن: حدود الآيات والسور والصفحات والأرباع وأعداد الكلمات.
///
/// البيانات في `assets/quran/qd.json` ومصدرها نفس حساب محرك رفيق
/// (6,236 آية، 114 سورة، 604 صفحة مدينة، 522 صفحة شمرلي، 240 ربع).
class QuranIndex {
  QuranIndex._({
    required this.suraCounts,
    required this.verseOffsets,
    required this.madinahPages,
    required this.shamerliPages,
    required this.quarters,
    required this.wordPrefix,
    required this.contPages,
    required this.halfPageWordsMadinah,
    required this.halfPageWordsShamerli,
    required this.suraNames,
  });

  /// عدد آيات كل سورة (114).
  final List<int> suraCounts;

  /// أول آية في كل سورة + نهاية (115 عنصر، آخرها 6236).
  final List<int> verseOffsets;

  /// أول آية في كل صفحة مدينة (606 عنصر: الفهرس = رقم الصفحة).
  final List<int> madinahPages;

  /// أول آية في كل صفحة شمرلي (524 عنصر: الفهرس = رقم الصفحة).
  final List<int> shamerliPages;

  /// أول آية في كل ربع (241 عنصر، آخرها 6236).
  final List<int> quarters;

  /// مجموع الكلمات التراكمي لكل آية (6237 عنصر).
  final List<int> wordPrefix;

  /// صفحات الشمرلي اللي بتفتح في نص آية.
  final Set<int> contPages;

  final int halfPageWordsMadinah;
  final int halfPageWordsShamerli;

  final List<String> suraNames;

  static const int verseCount = 6236;

  static QuranIndex? _cached;

  /// تحميل الفهرس مرة واحدة من الأصل.
  static Future<QuranIndex> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/quran/qd.json');
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final sc = (map['sc'] as List<dynamic>).cast<int>();
    final offsets = <int>[0];
    for (final count in sc) {
      offsets.add(offsets.last + count);
    }
    final q = (map['q'] as List<dynamic>).cast<int>();
    final wc = (map['wc'] as List<dynamic>).cast<int>();
    final prefix = <int>[0];
    for (final w in wc) {
      prefix.add(prefix.last + w);
    }
    final index = QuranIndex._(
      suraCounts: sc,
      verseOffsets: offsets,
      madinahPages: (map['pm'] as List<dynamic>).cast<int>(),
      shamerliPages: (map['ps'] as List<dynamic>).cast<int>(),
      quarters: q,
      wordPrefix: prefix,
      contPages: (map['cf'] as List<dynamic>).cast<int>().toSet(),
      halfPageWordsMadinah: (map['hp'] as Map<String, dynamic>)['m'] as int,
      halfPageWordsShamerli: (map['hp'] as Map<String, dynamic>)['s'] as int,
      suraNames: (map['sn'] as List<dynamic>? ?? <dynamic>[]).cast<String>(),
    );
    _cached = index;
    return index;
  }

  /// للأغراض الاختبارية: حقن فهرس جاهز.
  static void debugSet(QuranIndex index) => _cached = index;

  static int _upperBound(List<int> arr, int value, int lo, int hi) {
    var a = lo;
    var b = hi;
    while (a < b) {
      final mid = (a + b + 1) >> 1;
      if (arr[mid] <= value) {
        a = mid;
      } else {
        b = mid - 1;
      }
    }
    return a;
  }

  /// رقم السورة (0-based) اللي فيها الآية.
  int suraOf(int verse) => _upperBound(verseOffsets, verse, 0, 113);

  /// رقم الآية داخل سورتها (1-based).
  int ayahOf(int verse) => verse - verseOffsets[suraOf(verse)] + 1;

  /// أول آية في السورة (0-based).
  int suraFirst(int sura0) => verseOffsets[sura0];

  /// آخر آية في السورة (0-based).
  int suraLast(int sura0) => verseOffsets[sura0 + 1] - 1;

  /// فهرس الآية من (سورة 1-based، آية 1-based).
  int verseIndexOf(int sura, int ayah) => verseOffsets[sura - 1] + ayah - 1;

  int get totalWords => wordPrefix.last;

  int wordsBetween(int from, int to) => wordPrefix[to + 1] - wordPrefix[from];

  List<int> _pagesOf(MushafEdition edition) =>
      edition == MushafEdition.madinah ? madinahPages : shamerliPages;

  /// رقم صفحة الآية في المصحف المختار.
  int pageOf(MushafEdition edition, int verse) {
    final arr = _pagesOf(edition);
    final lo = edition.firstPage;
    final hi = edition.pageCount;
    final idx = _upperBound(arr, verse, lo, hi);
    return idx < lo ? lo : idx;
  }

  /// رقم الربع (0-based) اللي فيه الآية.
  int rubOf(int verse) => _upperBound(quarters, verse, 0, 239);

  /// آخر آية في الربع رقم [rub].
  int rubEnd(int rub) => rub < 239 ? quarters[rub + 1] - 1 : verseCount - 1;

  /// آخر آية في الربع اللي فيه [verse].
  int rubEndOf(int verse) => rubEnd(rubOf(verse));

  /// نص الربع (1 أو 2) اللي فيه [verse] حسب صفحة المصحف.
  int halfOf(MushafEdition edition, int verse) {
    final rub = rubOf(verse);
    final a = pageOf(edition, quarters[rub]);
    final b = pageOf(edition, rubEnd(rub));
    final v = pageOf(edition, verse);
    return v * 2 > a + b ? 2 : 1;
  }

  /// رقم الجزء (1-based).
  int juzOf(int verse) => rubOf(verse) ~/ 8 + 1;

  /// أسماء السور من الأصل، أو أرقام لو مش موجودة.
  String suraName(int sura0) {
    if (sura0 >= 0 && sura0 < suraNames.length) return suraNames[sura0];
    return 'سورة ${sura0 + 1}';
  }
}
