import 'dart:math' as math;

import '../../../core/utils/arabic_digits.dart';
import 'plan_engine.dart';
import 'plan_models.dart';
import 'quran_index.dart';

/// نصوص القسم بالعربي، بنفس صياغة رفيق (rng / pgsS / cntN / fdate …).
class PlanText {
  const PlanText(this.index);

  final QuranIndex index;

  static const List<String> _months = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _weekdays = <String>[
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
  ];

  static String ad(String text) => ArabicDigits.format(text);

  /// نطاق آيات: «البقرة آية ١ – ٢٥» أو «الفاتحة آية ١ – البقرة آية ٢٥».
  String range(int vs, int ve) {
    final suraA = index.suraOf(vs);
    final suraB = index.suraOf(ve);
    final ayahA = ad('${index.ayahOf(vs)}');
    final ayahB = ad('${index.ayahOf(ve)}');
    final nameA = index.suraName(suraA);
    if (suraA == suraB) {
      return '$nameA آية $ayahA${vs == ve ? '' : ' – $ayahB'}';
    }
    // الاتجاه بيتقال في شيبة «الاتجاه»؛ الفاصل هنا مدى عادي لأن سهم «←»
    // مش موجود في خط القاهرة وبيطلع مربع فاضي.
    const sep = ' – ';
    return '$nameA آية $ayahA$sep${index.suraName(suraB)} آية $ayahB';
  }

  /// نطاق اليوم: أقل آية لأكتر آية، والاتجاه بيتحدد من ترتيب المقاطع (spanOf).
  ({int lo, int hi, bool desc}) spanOf(List<VerseRange> segs) {
    var lo = 1 << 30;
    var hi = -1;
    for (final seg in segs) {
      lo = math.min(lo, math.min(seg.start, seg.end));
      hi = math.max(hi, math.max(seg.start, seg.end));
    }
    final desc = segs.length > 1 && segs.first.start > segs.last.start;
    return (lo: lo, hi: hi, desc: desc);
  }

  /// نطاق مقاطع اليوم (rngS في ٧.٨): سورة واحدة «البقرة آية ٨٨ – ١٤٤»،
  /// وأكتر من سورة «من سورة X آية N إلى سورة Y آية M».
  ///
  /// البداية من أول آية في أول مقطع والنهاية بآخر آية في آخر مقطع — مش أقل
  /// وأكبر آية في اليوم. اليوم اللي بيعدّي حدود سورة (ص ٥٢–٨٨ ثم الصافات
  /// ١–٨٢) كان بيتعرض «من سورة ص آية ٨٨ إلى سورة الصافات آية ١»، فتختفي
  /// بدايته الحقيقية ويبان كأن بينه وبين اليوم اللي قبله فجوة.
  String segments(List<VerseRange> segs, {bool descending = false}) {
    if (segs.isEmpty) return '';
    // المقاطع اللي بتتقرأ تنازلي (مراجعة باتجاه تنازلي) بتتقرأ من آخر المقطع
    // لبدايته، فأول آية في اليوم هي آخر أول مقطع وآخر آية هي أول آخر مقطع.
    final from = descending ? segs.first.end : segs.first.start;
    final to = descending ? segs.last.start : segs.last.end;
    final fromSura = index.suraOf(from);
    final toSura = index.suraOf(to);
    if (fromSura == toSura) return range(from, to);
    return 'من سورة ${index.suraName(fromSura)} آية ${ad('${index.ayahOf(from)}')} '
        'إلى سورة ${index.suraName(toSura)} آية ${ad('${index.ayahOf(to)}')}';
  }

  /// الشكل المختصر لكارت الرئيسية (rngH): «الناس آية ٦ – الشرح آية ١».
  String homeSegments(List<VerseRange> segs, {bool descending = false}) {
    if (segs.isEmpty) return '';
    final from = descending ? segs.first.end : segs.first.start;
    final to = descending ? segs.last.start : segs.last.end;
    final fromSura = index.suraOf(from);
    final toSura = index.suraOf(to);
    if (fromSura == toSura) return range(from, to);
    return '${index.suraName(fromSura)}\u00A0آية ${ad('${index.ayahOf(from)}')}'
        '\u00A0–\u00A0'
        '${index.suraName(toSura)}\u00A0آية ${ad('${index.ayahOf(to)}')}';
  }

  /// نطاق بترتيب معيّن (rngD).
  String rangeByDirection(PlanDirection dir, int a, int b) {
    final low = a < b ? a : b;
    final high = a < b ? b : a;
    final suraA = index.suraOf(low);
    final suraB = index.suraOf(high);
    if (suraA == suraB) {
      final name = index.suraName(suraA);
      final from = ad('${index.ayahOf(low)}');
      final to = ad('${index.ayahOf(high)}');
      return '$name آية $from${low == high ? '' : ' – $to'}';
    }
    return dir == PlanDirection.desc ? range(high, low) : range(low, high);
  }

  /// أرقام الصفحات (pgsS في ٧.٨): بتدمج الصفحات المتلاصقة في مدى واحد.
  String pages(MushafEdition edition, List<VerseRange> segs) {
    if (segs.isEmpty) return '';
    final ranges = <List<int>>[];
    for (final seg in segs) {
      final a = index.pageOf(edition, seg.start);
      final b = index.pageOf(edition, seg.end);
      ranges.add(<int>[math.min(a, b), math.max(a, b)]);
    }
    final desc = segs.length > 1 && segs.first.start > segs.last.start;
    final sorted = <List<int>>[...ranges]
      ..sort((x, y) => x[0].compareTo(y[0]));
    final merged = <List<int>>[];
    for (final range in sorted) {
      final last = merged.isEmpty ? null : merged.last;
      if (last != null && range[0] <= last[1] + 1) {
        last[1] = math.max(last[1], range[1]);
      } else {
        merged.add(<int>[range[0], range[1]]);
      }
    }
    if (desc) {
      final reversed = merged.reversed.toList();
      merged
        ..clear()
        ..addAll(reversed);
    }
    return merged
        .map((range) => 'صفحة\u00A0${ad('${range[0]}')}'
            '${range[0] == range[1] ? '' : '\u00A0–\u00A0${ad('${range[1]}')}'}')
        .join('، ');
  }

  /// عدد آيات المقاطع (cntS).
  String count(List<VerseRange> segs) {
    var total = 0;
    for (final seg in segs) {
      total += seg.length;
    }
    return verseCountText(total);
  }

  /// صياغة العدد (cntN): «آية» / «آيتين» / «٣ آيات» / «٤٠ آية».
  String verseCountText(int n) {
    if (n == 1) return 'آية';
    if (n == 2) return 'آيتين';
    return ad('$n') + (n <= 10 ? ' آيات' : ' آية');
  }

  /// آية واحدة بالسورة: «البقرة آية ٢٥٥».
  String suraAyah(int verse) =>
      '${index.suraName(index.suraOf(verse))} آية ${ad('${index.ayahOf(verse)}')}';

  /// تاريخ: «١٨ ديسمبر ٢٠٢٦».
  String date(String iso) {
    final parts = iso.split('-');
    final month = int.parse(parts[1]);
    return '${ad(parts[2])} ${_months[month - 1]} ${ad(parts[0])}';
  }

  /// اسم اليوم: «الجمعة».
  String weekday(String iso) {
    final parts = iso.split('-');
    final day = DateTime.utc(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    return _weekdays[day.weekday % 7];
  }

  /// عدد الأيام (dayCnt): «يوم واحد» / «يومين» / «٥ أيام» / «٣٠ يومًا».
  String days(int n) {
    if (n == 1) return 'يوم واحد';
    if (n == 2) return 'يومين';
    return ad('$n') + (n <= 10 ? ' أيام' : ' يومًا');
  }

  /// «تصاعدي» / «تنازلي».
  String direction(PlanDirection dir) =>
      dir == PlanDirection.desc ? 'تنازلي' : 'تصاعدي';

  /// وقت التذكير: «٠٦:٠٠ ص».
  String time(int hour, int minute) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final hh = h12.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    return '${ad(hh)}:${ad(mm)} ${hour < 12 ? 'ص' : 'م'}';
  }

  /// رقم الجزء.
  String juz(int verse) => ad('${index.juzOf(verse)}');

  /// تنبيه تتمة الشمرلي.
  String continueNote(MushafEdition edition, int verse) {
    if (edition != MushafEdition.shamerli) return '';
    final page = index.pageOf(edition, verse);
    return index.contPages.contains(page + 1)
        ? 'تتمة آخر آية في الصفحة التالية'
        : '';
  }

  /// «ربع كل يوم، تصاعدي» أو «مخصص، تنازلي».
  String paceLabel(PlanUnit unit, PlanDirection dir) => unit == PlanUnit.cst
      ? 'مخصص، ${direction(dir)}'
      : '${unit.title} كل يوم، ${direction(dir)}';
}
