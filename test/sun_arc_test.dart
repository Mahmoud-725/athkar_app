import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/features/home/painters/sun_arc_painter.dart';

void main() {
  final dhuhr = DateTime(2026, 12, 17, 11, 52);
  final maghrib = DateTime(2026, 12, 17, 16, 58);

  double progressAt(DateTime now) => SunArcPainter.progressFor(
    now: now,
    dhuhr: dhuhr,
    maghrib: maghrib,
  );

  group('sun arc progress', () {
    test('0% عند الظهر', () {
      expect(progressAt(dhuhr), 0.0);
    });

    test('50% في نص الفترة', () {
      final mid = dhuhr.add(maghrib.difference(dhuhr) ~/ 2);
      expect(progressAt(mid), closeTo(0.5, 0.01));
    });

    test('100% عند المغرب', () {
      expect(progressAt(maghrib), 1.0);
    });

    test('قبل الظهر = 0 وبعد المغرب = 1', () {
      expect(progressAt(dhuhr.subtract(const Duration(hours: 2))), 0.0);
      expect(progressAt(maghrib.add(const Duration(hours: 1))), 1.0);
    });

    test('الحالة اللي في الرندر: 15:30 = 71%', () {
      // 11:52 → 16:58 = 306 دقيقة، والمنقضي 218 دقيقة = 71.2%.
      expect(progressAt(DateTime(2026, 12, 17, 15, 30)), closeTo(0.712, 0.005));
    });
  });

  group('sun arc geometry', () {
    const size = Size(300, 62);

    test('t=0 عند الظهر على اليمين', () {
      final p = SunArcPainter.pointOnArc(0, size);
      expect(p.dx, greaterThan(size.width / 2));
      expect(p.dx, closeTo(size.width, 6));
    });

    test('t=1 عند المغرب على الشمال', () {
      final p = SunArcPainter.pointOnArc(1, size);
      expect(p.dx, lessThan(size.width / 2));
      expect(p.dx, closeTo(0, 6));
    });

    test('t=0.5 في القمة فوق الأفق', () {
      final p = SunArcPainter.pointOnArc(0.5, size);
      expect(p.dx, closeTo(size.width / 2, 1));
      expect(p.dy, lessThan(size.height / 2));
    });

    test('الحركة من اليمين لليسار: x بيقل مع زيادة t', () {
      var previous = SunArcPainter.pointOnArc(0, size).dx;
      for (var i = 1; i <= 10; i++) {
        final x = SunArcPainter.pointOnArc(i / 10, size).dx;
        expect(x, lessThan(previous));
        previous = x;
      }
    });
  });
}
