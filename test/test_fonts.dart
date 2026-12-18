import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// تحميل الخطوط في الاختبارات. مسار خط أيقونات Material بيتغير حسب مكان
/// تثبيت Flutter، فبندوّر عليه في FLUTTER_ROOT الأول وبعدها في المسار المحلي.
Future<void> loadTestFonts() async {
  const families = <String, List<String>>{
    'Cairo': <String>[
      'assets/fonts/Cairo-Regular.ttf',
      'assets/fonts/Cairo-Medium.ttf',
      'assets/fonts/Cairo-SemiBold.ttf',
      'assets/fonts/Cairo-Bold.ttf',
    ],
    'Amiri': <String>['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'AmiriQuran': <String>['assets/fonts/AmiriQuran-Regular.ttf'],
  };

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final iconCandidates = <String>[
    if (flutterRoot != null && flutterRoot.isNotEmpty)
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];

  for (final candidate in iconCandidates) {
    final file = File(candidate);
    if (!file.existsSync()) continue;
    final loader = FontLoader('MaterialIcons');
    final bytes = await file.readAsBytes();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await loader.load();
    break;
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

/// إعداد شاشة الاختبار بمقاس تليفون.
void setPhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1179, 2556);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
