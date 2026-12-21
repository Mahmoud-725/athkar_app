import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_palette.dart';
import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/adhkar/adhkar_page.dart';

/// عدّاد الذكر لازم يفضل جوه الدايرة حتى لما الرقم يوصل ٣ خانات (37/100).
/// ده كان بيطلع رقمين على سطرين ومقصوصين برّه الدايرة في 2.0.13.
void main() {
  Future<void> pumpCircle(
    WidgetTester tester, {
    required int count,
    required int repeat,
    double size = 56,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) {
            final palette = Theme.of(context).extension<AppPalette>()!;
            return Material(
              child: Center(
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: Center(
                    child: DhikrCounterCircle(
                      count: count,
                      repeat: repeat,
                      palette: palette,
                      size: size,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('العدّاد 37/100 بيتعرض في سطر واحد من غير أي overflow', (
    tester,
  ) async {
    await pumpCircle(tester, count: 37, repeat: 100);
    expect(tester.takeException(), isNull);

    final textFinder = find.text('37/100');
    expect(textFinder, findsOneWidget);

    final text = tester.widget<Text>(textFinder);
    expect(text.maxLines, 1);
    expect(text.softWrap, isFalse);

    // النص جوه حدود الدايرة.
    final circle = tester.getRect(find.byType(DhikrCounterCircle));
    final rendered = tester.getRect(textFinder);
    expect(rendered.left, greaterThanOrEqualTo(circle.left - 0.5));
    expect(rendered.right, lessThanOrEqualTo(circle.right + 0.5));
  });

  testWidgets('العدّاد بيكمل ✓ لما يوصل للعدد', (tester) async {
    await pumpCircle(tester, count: 100, repeat: 100);
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('100/100'), findsNothing);
  });
}
