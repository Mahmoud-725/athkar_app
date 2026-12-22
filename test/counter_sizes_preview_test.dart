@Tags(<String>['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_palette.dart';
import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/adhkar/adhkar_page.dart';


/// معاينة مقاسات دايرة العدّاد: نفس الويدجت الحقيقي بأربع مقاسات،
/// كل واحدة بالرقم 37/100، عشان يبان إذا الرقم بيدخل ولا بيتقص.
void main() {
  testWidgets('counter sizes preview 56/48/44/40', (tester) async {
    // خط القاهرة فقط: تحميل كل الخطوط في بيئة الاختبار بيعلّق الرندر.
    await tester.runAsync(() async {
      final loader = FontLoader('Cairo')
        ..addFont(
          File('assets/fonts/Cairo-Regular.ttf').readAsBytes().then(
            (bytes) => ByteData.view(bytes.buffer),
          ),
        );
      await loader.load();
    });
    const sizes = <double>[56, 48, 44, 40];
    const previewKey = Key('preview');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        home: Builder(
          builder: (context) {
            final palette = Theme.of(context).extension<AppPalette>()!;
            final text = Theme.of(context).textTheme;
            return Scaffold(
              backgroundColor: const Color(0xFFF3EDE1),
              body: Center(
                child: RepaintBoundary(
                  key: previewKey,
                  child: Container(
                    width: 420,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: palette.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: palette.outline),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                          style: text.bodyLarge?.copyWith(fontSize: 22),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            for (final size in sizes)
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  DhikrCounterCircle(
                                    count: 37,
                                    repeat: 100,
                                    palette: palette,
                                    size: size,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${size.toInt()}',
                                    style: text.labelSmall?.copyWith(
                                      color: palette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(previewKey),
    );
    final image = await tester.runAsync(
      () => boundary.toImage(pixelRatio: 2.5),
    );
    final data = await tester.runAsync(
      () => image!.toByteData(format: ui.ImageByteFormat.png),
    );
    final file = File('test/goldens/counter_sizes_preview.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    expect(file.lengthSync(), greaterThan(1000));
  });
}
