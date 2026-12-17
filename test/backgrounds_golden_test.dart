import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_palette.dart';
import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/core/theme/app_typography.dart';
import 'package:athkar_app/features/adhkar/painters/dots_background_painter.dart';
import 'package:athkar_app/features/home/painters/eight_star_painter.dart';
import 'package:athkar_app/features/quran/painters/mushaf_paper_painter.dart';

Future<void> _loadFonts() async {
  const families = <String, List<String>>{
    'Cairo': <String>[
      'assets/fonts/Cairo-Regular.ttf',
      'assets/fonts/Cairo-Medium.ttf',
      'assets/fonts/Cairo-SemiBold.ttf',
      'assets/fonts/Cairo-Bold.ttf',
    ],
    'Amiri': <String>[
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ],
  };
  final iconFont = File(
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFont.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    final bytes = await iconFont.readAsBytes();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final bytes = await File(path).readAsBytes();
      loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
}

/// لوحة واحدة: خلفية + نص فوقها، عشان يبان هل النمط بياكل النص ولا لأ.
Widget _panel({
  required ThemeData theme,
  required Widget Function(AppPalette palette, TextTheme text) content,
}) {
  return Theme(
    data: theme,
    child: Builder(
      builder: (context) {
        final palette = Theme.of(context).extension<AppPalette>()!;
        final text = Theme.of(context).textTheme;
        // Material ضروري: النص من غير Material بيتحط تحته خط أصفر في الرندر.
        return Material(
          color: theme.scaffoldBackgroundColor,
          child: SizedBox(
            width: 450,
            height: 520,
            child: content(palette, text),
          ),
        );
      },
    ),
  );
}

Widget _sideBySide(Widget Function(ThemeData theme) panelBuilder) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Row(
        children: <Widget>[
          panelBuilder(AppTheme.light),
          panelBuilder(AppTheme.dark),
        ],
      ),
    ),
  );
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(WidgetTester tester, Widget app, String name) async {
    tester.view.physicalSize = const Size(1800, 1040);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('eight star header background', (tester) async {
    await shoot(
      tester,
      _sideBySide(
        (theme) => _panel(
          theme: theme,
          content: (palette, text) => EightStarBackground(
            fadeBottom: 0.25,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 8),
                  Text('الصلاة القادمة', style: text.titleMedium),
                  const SizedBox(height: 6),
                  Text('3:42 م', style: text.displaySmall),
                  const SizedBox(height: 4),
                  Text('باقي ساعة و12 دقيقة', style: text.bodySmall),
                  const Spacer(),
                  Text(
                    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                    style: AppTypography.dhikr(size: 22, color: text.bodyLarge?.color),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
      'bg_eight_star',
    );
  });

  testWidgets('adhkar dots background', (tester) async {
    await shoot(
      tester,
      _sideBySide(
        (theme) => _panel(
          theme: theme,
          content: (palette, text) => DotsBackground(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 8),
                  Text('أذكار الصباح', style: text.titleLarge),
                  const SizedBox(height: 16),
                  Text(
                    'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
                    style: AppTypography.dhikr(size: 20, color: text.bodyLarge?.color),
                  ),
                  const Spacer(),
                  Text('التقدم 3 من 12', style: text.bodySmall),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
      'bg_dots',
    );
  });

  testWidgets('mushaf paper', (tester) async {
    await shoot(
      tester,
      _sideBySide(
        (theme) => _panel(
          theme: theme,
          content: (palette, text) => Padding(
            padding: const EdgeInsets.all(18),
            child: MushafPaper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'سُورَةُ الفَاتِحَة',
                    textAlign: TextAlign.center,
                    style: AppTypography.mushaf(size: 18, color: const Color(0xFF7A6A2F)),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: AppTypography.mushaf(size: 22, color: const Color(0xFF2B2416)),
                  ),
                  const Spacer(),
                  Text(
                    'صفحة 1',
                    textAlign: TextAlign.center,
                    style: AppTypography.mushaf(size: 14, color: const Color(0xFF7A6A2F)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      'bg_mushaf',
    );
  });
}
