/// مجموعات الأذكار في التطبيق. المعرّفات دي هي نفسها `id` في
/// `assets/adhkar/adhkar.json` عشان الربط يبقى مباشر.
enum AdhkarPeriod { morning, evening, sleep, afterPrayer, wudu }

extension AdhkarPeriodText on AdhkarPeriod {
  String get arabicTitle {
    switch (this) {
      case AdhkarPeriod.morning:
        return 'الصباح';
      case AdhkarPeriod.evening:
        return 'المساء';
      case AdhkarPeriod.sleep:
        return 'النوم والاستيقاظ';
      case AdhkarPeriod.afterPrayer:
        return 'بعد الصلاة';
      case AdhkarPeriod.wudu:
        return 'الوضوء';
    }
  }

  String get storageKey {
    switch (this) {
      case AdhkarPeriod.morning:
        return 'morning';
      case AdhkarPeriod.evening:
        return 'evening';
      case AdhkarPeriod.sleep:
        return 'sleep';
      case AdhkarPeriod.afterPrayer:
        return 'after_prayer';
      case AdhkarPeriod.wudu:
        return 'wudu';
    }
  }

  static AdhkarPeriod? fromKey(String key) {
    for (final period in AdhkarPeriod.values) {
      if (period.storageKey == key) return period;
    }
    return null;
  }
}

/// ذكر واحد. [repeat] هو عدد المرات المطلوب، و[reference] مرجع النص
/// زي ما هو مكتوب في المصدر بالحرف.
class Dhikr {
  const Dhikr({
    required this.id,
    required this.text,
    required this.repeat,
    required this.reference,
    this.chapter,
  });

  final String id;
  final String text;
  final int repeat;
  final String reference;
  final String? chapter;
}

/// مجموعة أذكار فترة واحدة.
class AdhkarCollection {
  const AdhkarCollection({
    required this.period,
    required this.items,
    this.skipped = 0,
  });

  final AdhkarPeriod period;
  final List<Dhikr> items;

  /// عدد الأذكار اللي اتشالت لأنها ناقصة نص أو تكرار أو مرجع.
  final int skipped;

  int get total => items.length;

  int get totalRepeats =>
      items.fold<int>(0, (sum, dhikr) => sum + dhikr.repeat);
}
