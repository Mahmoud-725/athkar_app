import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_colors.dart';
import 'package:athkar_app/core/theme/app_palette.dart';
import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/core/theme/app_typography.dart';

/// تحميل الخطوط من الملفات، لأن flutter_test مايحمّلش خطوط pubspec تلقائياً.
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
  // أيقونات Material: خط الـ SDK مش جزء من أصول المشروع، فلازم يتحمّل هنا.
  final iconFont = File(
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFont.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons');
    final bytes = await iconFont.readAsBytes();
    iconLoader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await iconLoader.load();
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

Widget _preview(ThemeData theme) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme,
    locale: const Locale('ar'),
    supportedLocales: const <Locale>[Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Builder(
      builder: (context) {
        final palette = Theme.of(context).extension<AppPalette>()!;
        final text = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(title: const Text('الرئيسية')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text('الصلاة القادمة', style: text.titleMedium),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.goldCapsule,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('العصر', style: text.labelSmall),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text('3:42 م', style: text.displaySmall),
                      const SizedBox(height: 4),
                      Text(
                        'باقي ساعة و12 دقيقة',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('أذكار المساء', style: text.titleMedium),
                      const SizedBox(height: 10),
                      Text(
                        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
                        style: AppTypography.dhikr(
                          size: 26,
                          color: text.bodyLarge?.color,
                        ),
                        textDirection: TextDirection.rtl,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  _swatch('أساسي', AppColors.green),
                  const SizedBox(width: 8),
                  _swatch('ذهبي', AppColors.gold),
                  const SizedBox(width: 8),
                  _swatch('ورق', palette.mushafPaper),
                  const SizedBox(width: 8),
                  _swatch('قبلة', palette.qiblaAligned),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: () {}, child: const Text('ابدأ الأذكار')),
            ],
          ),
          bottomNavigationBar: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
            child: NavigationBar(
              selectedIndex: 0,
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'الرئيسية',
                ),
                NavigationDestination(
                  icon: Icon(Icons.mosque_outlined),
                  selectedIcon: Icon(Icons.mosque),
                  label: 'الصلاة',
                ),
                NavigationDestination(
                  icon: Icon(Icons.auto_stories_outlined),
                  selectedIcon: Icon(Icons.auto_stories),
                  label: 'الأذكار',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book),
                  label: 'المصحف',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmark_outline),
                  selectedIcon: Icon(Icons.bookmark),
                  label: 'حفظي',
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Widget _swatch(String label, Color color) {
  return Expanded(
    child: Column(
      children: <Widget>[
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black12),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    ),
  );
}

void main() {
  setUpAll(_loadFonts);

  for (final mode in <String>['light', 'dark']) {
    testWidgets('theme preview $mode', (tester) async {
      tester.view.physicalSize = const Size(880, 1640);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _preview(mode == 'light' ? AppTheme.light : AppTheme.dark),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/theme_$mode.png'),
      );
    });
  }
}
