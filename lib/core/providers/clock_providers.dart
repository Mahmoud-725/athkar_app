import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// ساعة بتدق كل ثانية. اللي بيعرض عد تنازلي بيقرا منها، ومش بتستخدم
/// في أي حساب تقيل.
final clockProvider = StreamProvider<DateTime>((ref) {
  return Stream<DateTime>.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  );
});

/// تاريخ اليوم (سنة/شهر/يوم) وبس، وبينتقل لليوم الجديد لما الوقت يعدّي
/// نص الليل. الحاجات اللي بتتغير مع اليوم بتسمع منه، مش بتقرا now() في getter.
///
/// المؤقّت بيتلغي وقت ما الـ provider يتقفل، عشان ما يفضلش مؤقّت شغّال
/// بعد ما الشاشة/الاختبار يخلص.
final todayProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  Timer? timer;

  DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  void scheduleNextMidnight() {
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    timer = Timer(nextMidnight.difference(now), () {
      controller.add(dateOnly(DateTime.now()));
      scheduleNextMidnight();
    });
  }

  controller.add(dateOnly(DateTime.now()));
  scheduleNextMidnight();

  ref.onDispose(() {
    timer?.cancel();
    timer = null;
    controller.close();
  });

  return controller.stream;
});
