import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:athkar_app/features/memorization/data/plan_store.dart';
import 'package:athkar_app/features/memorization/domain/plan_engine.dart';
import 'package:athkar_app/features/memorization/domain/plan_models.dart';
import 'package:athkar_app/features/memorization/domain/plan_text.dart';
import 'package:athkar_app/features/memorization/domain/quran_index.dart';
import 'package:flutter_test/flutter_test.dart';

const String today = '2026-12-18';

/// نفس اشتقاق pzSave: البداية من المستخدم والنهاية من البداية + المدة.
MemorizationPlan derive(PlanEngine engine, MemorizationPlan plan) {
  if (plan.unit == PlanUnit.cst) {
    return plan.copyWith(
      startVerse: math.min(plan.startVerse, plan.endVerse),
      endVerse: math.max(plan.startVerse, plan.endVerse),
    );
  }
  final seed = plan.copyWith(
    startVerse: plan.startVerse,
    endVerse: plan.startVerse,
  );
  final range = engine.planRange(seed);
  return plan.direction == PlanDirection.desc
      ? seed.copyWith(endVerse: plan.startVerse, startVerse: range.start)
      : seed.copyWith(startVerse: plan.startVerse, endVerse: range.end);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late QuranIndex index;
  late PlanEngine engine;
  late PlanText text;

  setUpAll(() async {
    index = await QuranIndex.load();
    engine = PlanEngine(index);
    text = PlanText(index);
  });

  // ملاحظة مقصودة (2.0.16): الأرقام كلها (عدد الأيام، حدود الآيات، الصفحات،
  // النطاق، بداية/نهاية الخطة، حدود المراجعة) زي ما هي من رفيق 7.8 بالحرف.
  // اللي اتغير بالقصد هو الصياغة بس: كلمة «آية» بقت في كل النصوص، واليوم اللي
  // بيعدي حدود سورة بيتكتب من أول آية في أول مقطع لآخر آية في آخر مقطع.
  test('تطابق كامل مع رفيق 7.8 على 15 حالة + المراجعة', () {
    final doc =
        jsonDecode(
              File('test/fixtures/rafiq78_reference.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final cases = doc['cases'] as List<dynamic>;
    expect(cases.length, greaterThanOrEqualTo(15));
    for (final raw in cases) {
      final item = raw as Map<String, dynamic>;
      final input = item['input'] as Map<String, dynamic>;
      final startVerse = input['nv0'] as int;
      final plan = derive(
        engine,
        MemorizationPlan(
          active: true,
          edition: MushafEdition.fromKey(input['mush'] as String? ?? 'm'),
          unit: PlanUnit.fromKey(input['unit'] as String?),
          direction: PlanDirection.fromKey(input['dir'] as String?),
          reviewDirection: PlanDirection.fromKey(input['rdir'] as String?),
          startVerse: startVerse,
          endVerse: (input['nv1'] as int?) ?? startVerse,
          days: input['days'] as int,
          startDate: today,
          reviewEnabled: input['rv'] == 1,
          reviewStartVerse: (input['rv0'] as int?) ?? 0,
          reviewEndVerse: (input['rv1'] as int?) ?? 0,
        ),
      );
      final pieces = engine.pieces(plan);
      final name = item['name'] as String;
      expect(pieces.length, item['total'], reason: '$name: عدد الأيام');
      expect(plan.startVerse, item['nv0'], reason: '$name: nv0');
      expect(plan.endVerse, item['nv1'], reason: '$name: nv1');
      expect(text.segments(pieces.first), item['first'], reason: '$name: أول ورد');
      expect(
        text.pages(plan.edition, pieces.first),
        item['firstPages'],
        reason: '$name: صفحات أول ورد',
      );
      expect(
        text.homeSegments(pieces.first),
        item['firstHome'],
        reason: '$name: صيغة كارت الرئيسية',
      );
      expect(text.segments(pieces.last), item['last'], reason: '$name: آخر ورد');
      expect(
        text.pages(plan.edition, pieces.last),
        item['lastPages'],
        reason: '$name: صفحات آخر ورد',
      );
      expect(
        text.homeSegments(pieces.last),
        item['lastHome'],
        reason: '$name: صيغة الكارت لآخر ورد',
      );
      final range = engine.planRange(plan);
      expect(<int>[range.start, range.end], item['range'], reason: '$name: النطاق');
      expect(engine.readStart(plan), item['readStart'], reason: '$name: البداية');
      expect(engine.readEnd(plan), item['readEnd'], reason: '$name: النهاية');
      final review = item['review'];
      if (review is Map<String, dynamic>) {
        final piecesReview = engine.reviewPieces(plan);
        expect(
          piecesReview.length,
          review['total'],
          reason: '$name: عدد أيام المراجعة (بالأرباع)',
        );
        final all = (review['all'] as List<dynamic>).cast<String>();
        for (var i = 0; i < all.length; i++) {
          expect(
            text.segments(
              piecesReview[i],
              descending: plan.reviewDirection == PlanDirection.desc,
            ),
            all[i],
            reason: '$name: مراجعة يوم ${i + 1}',
          );
        }
      }
    }
    final completed = doc['completed'] as Map<String, dynamic>;
    final post = doc['post'] as Map<String, dynamic>;
    expect(completed['total'], 8);
    expect(completed['done'], 8);
    expect(post['idx'], 3);
    expect(post['done'], 2);
  });

  test('الوحدة اسم للعرض: ربع/نص حزب/حزب/جزء/صفحة نفس التقسيم', () {
    final base = MemorizationPlan(
      active: true,
      startVerse: 0,
      endVerse: 0,
      days: 30,
      startDate: today,
    );
    final reference = engine.pieces(derive(engine, base));
    for (final unit in <PlanUnit>[
      PlanUnit.q2,
      PlanUnit.q4,
      PlanUnit.q8,
      PlanUnit.pg,
    ]) {
      final other = engine.pieces(derive(engine, base.copyWith(unit: unit)));
      expect(other.length, reference.length, reason: unit.name);
      for (var i = 0; i < reference.length; i++) {
        expect(other[i].length, reference[i].length, reason: '${unit.name} يوم $i');
        for (var s = 0; s < reference[i].length; s++) {
          expect(other[i][s].start, reference[i][s].start);
          expect(other[i][s].end, reference[i][s].end);
        }
      }
    }
  });

  test('مثال 30 يوم من الفاتحة 1', () {
    final plan = derive(
      engine,
      const MemorizationPlan(
        active: true,
        startVerse: 0,
        endVerse: 0,
        days: 30,
        startDate: today,
      ),
    );
    final pieces = engine.pieces(plan);
    expect(pieces.length, 30);
    expect(
      text.segments(pieces.first),
      'من سورة الفاتحة آية 1 إلى سورة البقرة آية 25',
    );
    expect(
      text.pages(plan.edition, pieces.first),
      'صفحة\u00A01\u00A0–\u00A05',
    );
    expect(text.segments(pieces.last), 'آل عمران آية 186 – 200');
    expect(text.suraAyah(engine.readEnd(plan)), 'آل عمران آية 200');
    expect(engine.index.pageOf(plan.edition, engine.readEnd(plan)), 76);
    expect(engine.isoForJ(plan, const <String, DayLog>{}, 0, today), '2026-12-18');
    expect(engine.isoForJ(plan, const <String, DayLog>{}, 29, today), '2027-01-16');
    expect(text.date('2027-01-16'), '16 يناير 2027');
    expect(text.weekday('2026-12-18'), 'الجمعة');
  });

  test('يوم فايت: تستمر و يتأجل', () {
    final base = derive(
      engine,
      const MemorizationPlan(
        active: true,
        startVerse: 0,
        endVerse: 0,
        days: 30,
        startDate: '2026-12-15',
      ),
    );
    final log = <String, DayLog>{
      '2026-12-15': const DayLog(bits: 3, reviewRequired: true),
      '2026-12-16': const DayLog(bits: 3, reviewRequired: true),
      '2026-12-17': const DayLog(bits: 1, reviewRequired: true),
    };
    // «تستمر»: الترقيم بفرق التواريخ.
    expect(engine.idxFor(base, log, today), 3);
    expect(engine.cntDone(base, log), 2);
    // «يتأجل»: الترقيم بعدد الأيام المعلّمة.
    final post = base.copyWith(missedPolicy: MissedPolicy.post);
    expect(engine.idxFor(post, log, today), 3);
    expect(engine.isoForJ(post, log, 0, today), '2026-12-15');
    expect(engine.isoForJ(post, log, 2, today), '2026-12-17');
    expect(engine.isoForJ(post, log, 3, today), today);
    expect(engine.isoForJ(post, log, 4, today), '2026-12-19');
  });

  test('بتات السجل: 1 ورد و2 مراجعة، واليوم بلا مراجعة يتحسب بالورد لوحده', () {
    var entry = const DayLog(reviewRequired: true);
    expect(entry.complete, isFalse);
    entry = entry.toggle(DayLog.memorizedBit);
    expect(entry.memorizedDone, isTrue);
    expect(entry.complete, isFalse);
    entry = entry.toggle(DayLog.reviewedBit);
    expect(entry.complete, isTrue);
    entry = entry.toggle(DayLog.memorizedBit).toggle(DayLog.reviewedBit);
    expect(entry.bits, 0);
    expect(const DayLog(bits: 1).complete, isTrue);
  });

  test('المراجعة: نطاق مستقل مقسوم على المدة', () {
    final plan = derive(
      engine,
      MemorizationPlan(
        active: true,
        startVerse: 0,
        endVerse: 0,
        days: 30,
        startDate: today,
        reviewEnabled: true,
        reviewStartVerse: 0,
        reviewEndVerse: index.verseIndexOf(2, 141),
      ),
    );
    final review = engine.reviewPieces(plan);
    // الجزء الأول فيه 8 أرباع، فمدة المراجعة بتتقفل على 8 أيام زي رفيق 7.8.
    expect(review.length, 8);
    expect(
      text.segments(review.first),
      'من سورة الفاتحة آية 1 إلى سورة البقرة آية 25',
    );
    expect(text.segments(review.last), 'البقرة آية 124 – 141');
    expect(engine.reviewFor(plan, 8), isNull);
  });

  test('التخزين: نفس مفاتيح رفيق ونفس شكل JSON', () {
    expect(PlanStore.planKey, 'azplan2');
    expect(PlanStore.archiveKey, 'azplans1');
    final plan = MemorizationPlan(
      active: true,
      edition: MushafEdition.shamerli,
      unit: PlanUnit.q4,
      direction: PlanDirection.desc,
      startVerse: 12,
      endVerse: 34,
      days: 12,
      startDate: today,
      missedPolicy: MissedPolicy.post,
      reviewEnabled: true,
      reviewStartVerse: 1,
      reviewEndVerse: 9,
    );
    final json = plan.toJson(
      log: <String, DayLog>{
        today: const DayLog(bits: 3, verseStart: 1, verseEnd: 5, reviewRequired: true),
      },
    );
    expect(json['mush'], 's');
    expect(json['unit'], 'q4');
    expect(json['dir'], 'desc');
    expect(json['miss'], 'post');
    expect((json['rem'] as Map<String, dynamic>).keys, <String>['a', 'b', 'c']);
    final restored = MemorizationPlan.fromJson(json);
    expect(restored.edition, MushafEdition.shamerli);
    expect(restored.unit, PlanUnit.q4);
    expect(restored.direction, PlanDirection.desc);
    expect(restored.missedPolicy, MissedPolicy.post);
    expect(restored.reminders[0].hour, 6);
    final log = MemorizationPlan.logFromJson(json);
    expect(log[today]!.bits, 3);
    expect(log[today]!.reviewRequired, isTrue);
  });
  test('2.0.16: حدود الأيام متصلة والنص بيبدأ من أول مقطع وينتهي بآخر مقطع', () {
    final start = index.verseIndexOf(38, 1);
    final plan = derive(
      engine,
      MemorizationPlan(
        active: true,
        edition: MushafEdition.shamerli,
        unit: PlanUnit.q1,
        direction: PlanDirection.desc,
        startVerse: start,
        endVerse: start,
        days: 7,
        startDate: today,
      ),
    );
    final pieces = engine.pieces(plan);
    expect(pieces.length, 7);
    for (var i = 0; i < pieces.length - 1; i++) {
      expect(
        pieces[i + 1].first.start,
        pieces[i].last.end + 1,
        reason: 'يوم ${i + 1} لازم يبدأ من حيث انتهى اللي قبله',
      );
    }
    // يوم ٣ بيعدي حدود ص → الصافات: النص لازم يبدأ من ص ٥٢ مش من ٨٨.
    expect(text.segments(pieces[2]), 'من سورة ص آية 52 إلى سورة الصافات آية 82');
    // آخر يوم بينتهي بفاطر ١٤، مش بفاطر ١.
    expect(text.segments(pieces[6]), 'من سورة يس آية 60 إلى سورة فاطر آية 14');
    // سورة واحدة: كلمة «آية» موجودة.
    expect(text.segments(pieces[0]), 'ص آية 1 – 20');
    expect(text.suraAyah(engine.readEnd(plan)), 'فاطر آية 14');
  });

  test('2.0.17: نصوص أيام المراجعة التنازلية تبدأ من أول آية مقروءة', () {
    final start = index.verseIndexOf(38, 1);
    final plan = derive(
      engine,
      MemorizationPlan(
        active: true,
        edition: MushafEdition.shamerli,
        unit: PlanUnit.q1,
        direction: PlanDirection.desc,
        startVerse: start,
        endVerse: start,
        days: 7,
        startDate: today,
        reviewEnabled: true,
        reviewDirection: PlanDirection.desc,
        reviewStartVerse: index.verseIndexOf(114, 6),
        reviewEndVerse: index.verseIndexOf(39, 75),
      ),
    );
    final reviews = engine.reviewPieces(plan);
    expect(reviews.length, 7);
    for (var j = 1; j < reviews.length; j++) {
      expect(
        reviews[j].first.end,
        reviews[j - 1].last.start - 1,
        reason: 'مراجعة يوم ${j + 1} لازم تبدأ من حيث انتهى اللي قبله',
      );
    }
    expect(
      text.segments(reviews[0], descending: true),
      'من سورة الناس آية 6 إلى سورة عبس آية 1',
    );
    expect(
      text.segments(reviews[2], descending: true),
      'من سورة القلم آية 52 إلى سورة الممتحنة آية 7',
    );
    expect(
      text.segments(reviews[3], descending: true),
      'من سورة الممتحنة آية 6 إلى سورة الرحمن آية 1',
    );
    expect(
      text.segments(reviews[6], descending: true),
      'من سورة الدخان آية 16 إلى سورة الزمر آية 75',
    );
    final pieces = engine.pieces(plan);
    expect(text.segments(pieces[2]), 'من سورة ص آية 52 إلى سورة الصافات آية 82');
    expect(text.segments(pieces[6]), 'من سورة يس آية 60 إلى سورة فاطر آية 14');
  });

}
