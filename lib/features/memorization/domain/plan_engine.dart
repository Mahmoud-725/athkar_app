import 'dart:math' as math;

import 'plan_models.dart';
import 'quran_index.dart';

/// مقطع من نطاق الحفظ: من آية لآية (شامل الطرفين).
class VerseRange {
  const VerseRange(this.start, this.end);

  final int start;
  final int end;

  int get length => end - start + 1;

  bool get single => start == end;

  @override
  String toString() => '[$start..$end]';
}

/// حالة اليوم الحالية زي stateToday في رفيق.
class TodayState {
  const TodayState({
    required this.iso,
    required this.idx,
    required this.total,
    this.wait = false,
    this.fin = false,
    this.piece,
    this.segs = const <VerseRange>[],
    this.review,
    this.bits = 0,
  });

  final String iso;
  final int idx;
  final int total;

  /// الخطة لسه ما بدأتش.
  final bool wait;

  /// بلغت آخر يوم.
  final bool fin;

  /// مقطع اليوم.
  final List<VerseRange>? piece;

  /// مقاطع اليوم (زي segsOf).
  final List<VerseRange> segs;

  /// مراجعة اليوم لو فيه.
  final List<VerseRange>? review;

  /// بتات اليوم (1 ورد، 2 مراجعة).
  final int bits;

  bool get hasPiece => piece != null;

  bool get memorizedDone => bits & DayLog.memorizedBit != 0;

  bool get reviewDone => bits & DayLog.reviewedBit != 0;

  bool get full =>
      hasPiece && memorizedDone && (review == null || reviewDone);
}

/// محرك الحفظ: نقل حرفي لحساب رفيق (pz/plan.js).
///
/// الوتيرة دايمًا ربع في اليوم، ولو الربع اتقطع بحد سورة اليوم يكمّل نص حزب
/// (halfOf). الوحدة اسم للعرض بس، ما عدا «مخصص» اللي بيقسّم النطاق على المدة.
class PlanEngine {
  PlanEngine(this.index);

  final QuranIndex index;

  final Map<String, List<List<VerseRange>>> _piecesCache =
      <String, List<List<VerseRange>>>{};
  final Map<String, List<List<VerseRange>>> _reviewCache =
      <String, List<List<VerseRange>>>{};

  // ===== التقسيم =====

  /// أجزاء الخطة: كل يوم قائمة مقاطع (piecesOf).
  List<List<VerseRange>> pieces(MemorizationPlan plan) {
    final key = '${plan.edition.storageKey}|${plan.unit.storageKey}|'
        '${plan.direction.storageKey}|${plan.startVerse}|${plan.endVerse}|'
        '${plan.days}';
    final cached = _piecesCache[key];
    if (cached != null) return cached;
    final result = plan.unit == PlanUnit.cst
        ? splitReading(
            plan.startVerse,
            plan.endVerse,
            math.max(1, plan.days),
            plan.direction == PlanDirection.desc,
          )
        : walkPieces(plan);
    _piecesCache[key] = result;
    return result;
  }

  /// مشي الأيام ربع بربع مع قطع السورة (walkPieces، سطر 150-178).
  List<List<VerseRange>> walkPieces(MemorizationPlan plan) {
    final days = math.max(1, plan.days);
    final desc = plan.direction == PlanDirection.desc;
    final start = desc ? plan.endVerse : plan.startVerse;
    final firstSura = index.suraOf(start);
    final blocks = <VerseRange>[];
    if (desc) {
      for (var s = firstSura; s >= 0; s--) {
        final st = s == firstSura ? start : index.verseOffsets[s];
        final en = index.verseOffsets[s + 1] - 1;
        if (en >= st) blocks.add(VerseRange(st, en));
      }
    } else {
      for (var s = firstSura; s <= 113; s++) {
        final st = s == firstSura ? start : index.verseOffsets[s];
        final en = index.verseOffsets[s + 1] - 1;
        if (en >= st) blocks.add(VerseRange(st, en));
      }
    }
    if (blocks.isEmpty) return <List<VerseRange>>[];

    final out = <List<VerseRange>>[];
    var bi = 0;
    var cursor = blocks[0].start;
    for (var d = 0; d < days && bi < blocks.length; d++) {
      final segs = <VerseRange>[];
      var ended = false;
      var entered = false;
      var guard = 0;
      while (!ended && guard++ < 80) {
        final block = blocks[bi];
        final int target;
        if (!entered) {
          target = index.rubEndOf(cursor);
        } else {
          final rub = index.rubOf(cursor);
          target = index.halfOf(plan.edition, cursor) == 2
              ? index.rubEnd(rub + 1)
              : index.rubEnd(rub);
        }
        if (target <= block.end) {
          segs.add(VerseRange(cursor, target));
          cursor = target + 1;
          if (cursor > block.end) {
            bi++;
            if (bi < blocks.length) cursor = blocks[bi].start;
          }
          ended = true;
        } else {
          segs.add(VerseRange(cursor, block.end));
          bi++;
          if (bi >= blocks.length) {
            cursor = block.end + 1;
            ended = true;
          } else {
            cursor = blocks[bi].start;
            entered = true;
          }
        }
      }
      if (segs.isNotEmpty) out.add(segs);
    }
    return out;
  }

  /// تقسيم نطاق على [days] يوم بالعدل (splitReading، للمخصص والمراجعة).
  List<List<VerseRange>> splitReading(int a, int b, int days, bool desc) {
    final from = math.min(a, b);
    final to = math.max(a, b);
    final length = to - from + 1;
    final d = math.max(1, math.min(days, length));
    final base = length ~/ d;
    final rem = length - base * d;

    final runs = <VerseRange>[];
    if (!desc) {
      runs.add(VerseRange(from, to));
    } else {
      final firstSura = index.suraOf(from);
      final lastSura = index.suraOf(to);
      for (var s = lastSura; s >= firstSura; s--) {
        final start = math.max(from, index.verseOffsets[s]);
        final end = math.min(to, index.verseOffsets[s + 1] - 1);
        if (end >= start) runs.add(VerseRange(start, end));
      }
    }
    if (runs.isEmpty) return <List<VerseRange>>[];

    final out = <List<VerseRange>>[];
    var runIndex = 0;
    var cursor = runs[0].start;
    for (var i = 0; i < d; i++) {
      var size = base + ((rem > 0 && i == d - 1) ? rem : 0);
      final segments = <VerseRange>[];
      while (size > 0 && runIndex < runs.length) {
        final run = runs[runIndex];
        final take = math.min(size, run.end - cursor + 1);
        segments.add(VerseRange(cursor, cursor + take - 1));
        cursor += take;
        size -= take;
        if (cursor > run.end) {
          runIndex++;
          if (runIndex < runs.length) cursor = runs[runIndex].start;
        }
      }
      if (segments.isNotEmpty) out.add(segments);
    }
    return out;
  }

  /// نطاق الخطة كله (planRange).
  VerseRange planRange(MemorizationPlan plan) {
    final all = pieces(plan);
    if (all.isEmpty) return VerseRange(plan.startVerse, plan.startVerse);
    var min = 1 << 30;
    var max = -1;
    for (final piece in all) {
      for (final seg in piece) {
        if (seg.start < min) min = seg.start;
        if (seg.end > max) max = seg.end;
      }
    }
    return VerseRange(min, max);
  }

  /// أول آية في الخطة (readStart).
  int readStart(MemorizationPlan plan) {
    final all = pieces(plan);
    return all.isEmpty ? plan.startVerse : all.first.first.start;
  }

  /// آخر آية في الخطة (readEnd).
  int readEnd(MemorizationPlan plan) {
    final all = pieces(plan);
    return all.isEmpty ? plan.startVerse : all.last.last.end;
  }

  // ===== المراجعة =====

  /// تقسيم نطاق على [days] يوم بعدد الأرباع (splitQuarters في ٧.٨).
  ///
  /// عدد الأيام بيتحدد بعدد أرباع النطاق، فممكن يطلع أقل من مدة الخطة،
  /// ولو اليوم فيه أكتر من ربع والاتجاه تصاعدي بيتدمجوا في مقطع واحد.
  List<List<VerseRange>> splitQuarters(int a, int b, int days, bool desc) {
    final low = math.min(a, b);
    final high = math.max(a, b);
    final firstRub = index.rubOf(low);
    final lastRub = index.rubOf(high);
    final count = lastRub - firstRub + 1;
    final d = math.max(1, math.min(days, count));
    final base = count ~/ d;
    final rem = count - base * d;
    var rubs = <int>[for (var i = firstRub; i <= lastRub; i++) i];
    if (desc) rubs = rubs.reversed.toList();
    final out = <List<VerseRange>>[];
    var cursor = 0;
    for (var day = 0; day < d; day++) {
      final take = base + (day == d - 1 ? rem : 0);
      final part = rubs.sublist(cursor, cursor + take);
      cursor += take;
      final segs = <VerseRange>[
        for (final rub in part)
          VerseRange(
            math.max(low, index.quarters[rub]),
            math.min(high, index.rubEnd(rub)),
          ),
      ];
      if (!desc && segs.length > 1) {
        out.add(<VerseRange>[VerseRange(segs.first.start, segs.last.end)]);
      } else {
        out.add(segs);
      }
    }
    return out;
  }

  /// أجزاء المراجعة (revPieces): بتتقسم على الأرباع مش على عدد الآيات.
  List<List<VerseRange>> reviewPieces(MemorizationPlan plan) {
    if (!plan.reviewEnabled) return <List<VerseRange>>[];
    final key = 'q|${plan.edition.storageKey}|${plan.reviewDirection.storageKey}|'
        '${plan.reviewStartVerse}|${plan.reviewEndVerse}|${plan.days}';
    final cached = _reviewCache[key];
    if (cached != null) return cached;
    final result = splitQuarters(
      plan.reviewStartVerse,
      plan.reviewEndVerse,
      math.max(1, plan.days),
      plan.reviewDirection == PlanDirection.desc,
    );
    _reviewCache[key] = result;
    return result;
  }

  /// مراجعة اليوم رقم [j] (reviewForIdx).
  List<VerseRange>? reviewFor(MemorizationPlan plan, int j) {
    final all = reviewPieces(plan);
    if (all.isEmpty) return null;
    if (j < 0 || j >= all.length) return null;
    return all[j];
  }

  // ===== اليوم والعداد =====

  /// ترتيب اليوم لتاريخ معيّن (idxFor).
  int idxFor(MemorizationPlan plan, Map<String, DayLog> log, String iso) {
    final start = plan.startDate;
    if (plan.missedPolicy == MissedPolicy.post) {
      var count = 0;
      log.forEach((date, entry) {
        if (start != null && date.compareTo(start) < 0) return;
        if (date.compareTo(iso) < 0 && entry.memorizedDone) count++;
      });
      return count;
    }
    if (start == null) return 0;
    return daysBetween(start, iso);
  }

  /// تاريخ اليوم رقم [j] (isoForJ).
  String isoForJ(
    MemorizationPlan plan,
    Map<String, DayLog> log,
    int j,
    String todayIso,
  ) {
    final start = plan.startDate ?? todayIso;
    if (plan.missedPolicy != MissedPolicy.post) return addDays(start, j);
    final byIndex = <int, String>{};
    log.forEach((date, entry) {
      if (!entry.memorizedDone) return;
      if (date.compareTo(start) < 0) return;
      final k = idxFor(plan, log, date);
      if (k >= 0) byIndex.putIfAbsent(k, () => date);
    });
    final known = byIndex[j];
    if (known != null) return known;
    final todayIdx = math.max(0, idxFor(plan, log, todayIso));
    if (j == todayIdx) return todayIso;
    return j > todayIdx ? addDays(todayIso, j - todayIdx) : addDays(start, j);
  }

  /// عدد الأيام المكتملة (cntDone).
  int cntDone(MemorizationPlan plan, Map<String, DayLog> log) {
    if (!plan.active) return 0;
    final total = pieces(plan).length;
    var done = 0;
    log.forEach((date, entry) {
      if (!entry.complete) return;
      final start = plan.startDate;
      if (start != null && date.compareTo(start) < 0) return;
      final j = idxFor(plan, log, date);
      if (j >= 0 && j < total) done++;
    });
    return done;
  }

  /// الخطة اتتمت كلها (allDone).
  bool allDone(MemorizationPlan plan, Map<String, DayLog> log) {
    if (!plan.active) return false;
    final total = pieces(plan).length;
    return total > 0 && cntDone(plan, log) >= total;
  }

  /// حالة اليوم (stateToday).
  TodayState today(
    MemorizationPlan plan,
    Map<String, DayLog> log,
    String todayIso,
  ) {
    if (!plan.active) {
      return TodayState(iso: todayIso, idx: 0, total: 0);
    }
    final all = pieces(plan);
    final total = all.length;
    final idx = idxFor(plan, log, todayIso);
    if (idx < 0) {
      return TodayState(iso: todayIso, idx: idx, total: total, wait: true);
    }
    if (idx >= total) {
      return TodayState(iso: todayIso, idx: idx, total: total, fin: true);
    }
    final piece = all[idx];
    final review = reviewFor(plan, plan.dayOff + idx);
    final entry = log[todayIso];
    return TodayState(
      iso: todayIso,
      idx: idx,
      total: total,
      piece: piece,
      segs: piece,
      review: review,
      bits: entry?.bits ?? 0,
    );
  }

  /// هل يوم معيّن مكتمل؟
  bool dayComplete(Map<String, DayLog> log, String iso) =>
      log[iso]?.complete ?? false;

  // ===== تواريخ =====

  static String ymd(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String addDays(String iso, int days) {
    final parts = iso.split('-');
    final base = DateTime.utc(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    return ymd(base.add(Duration(days: days)));
  }

  static int daysBetween(String from, String to) {
    List<int> split(String iso) => iso.split('-').map(int.parse).toList();
    final a = split(from);
    final b = split(to);
    return DateTime.utc(b[0], b[1], b[2])
        .difference(DateTime.utc(a[0], a[1], a[2]))
        .inDays;
  }

  static String isoDate(DateTime date) => ymd(date);
}
