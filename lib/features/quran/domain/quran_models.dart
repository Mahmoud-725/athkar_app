/// سورة في فهرس المصحف.
class SurahInfo {
  const SurahInfo({
    required this.number,
    required this.name,
    required this.ayahCount,
  });

  final int number;
  final String name;
  final int ayahCount;
}

/// آية واحدة جوه صفحة.
class QuranVerse {
  const QuranVerse({
    required this.surah,
    required this.ayah,
    required this.text,
    required this.hasSajda,
  });

  final int surah;
  final int ayah;
  final String text;

  /// فيها سجدة تلاوة.
  final bool hasSajda;

  String get key => '$surah:$ayah';
}

/// صفحة من صفحات المصحف الـ604.
class QuranPageData {
  const QuranPageData({
    required this.number,
    required this.verses,
    required this.juz,
  });

  final int number;
  final List<QuranVerse> verses;

  /// رقم الجزء اللي الصفحة دي فيه (1..30).
  final int juz;

  /// السور اللي بتبدأ في الصفحة دي.
  Set<int> get startingSurahs => <int>{
    for (final verse in verses)
      if (verse.ayah == 1) verse.surah,
  };
}

/// بيانات المصحف كلها: السور، بدايات الأجزاء، والصفحات.
class QuranData {
  const QuranData({
    required this.surahs,
    required this.juzStarts,
    required this.pages,
    required this.sourceNote,
  });

  final List<SurahInfo> surahs;

  /// مفتاح (سورة:آية) لأول آية في كل جزء.
  final List<String> juzStarts;

  final List<QuranPageData> pages;

  /// وصف المصدر اللي بيتعرض في «عن التطبيق».
  final String sourceNote;

  SurahInfo surah(int number) => surahs[number - 1];

  int get totalPages => pages.length;

  /// الجزء اللي فيه آية معيّنة.
  int juzOfPage(int pageNumber) {
    if (pages.isEmpty) return 1;
    final clamped = pageNumber.clamp(1, pages.length);
    return pages[clamped - 1].juz;
  }
}
