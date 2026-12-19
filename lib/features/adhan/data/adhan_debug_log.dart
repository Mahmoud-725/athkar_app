import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// سجل قصير لأحداث الجدولة، عشان نتأكد إن مسار إعادة الجدولة بيتنادى
/// فعلًا (بعد البوت، بعد تغيير الوقت، ومن التطبيق) من غير ما نحتاج نوصّل
/// الموبايل بالكمبيوتر.
abstract final class AdhanDebugLog {
  static const String fileName = 'adhan_debug.log';

  static Future<File?> _file() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File(p.join(dir.path, fileName));
    } catch (_) {
      return null;
    }
  }

  static Future<void> add(String line) async {
    try {
      final file = await _file();
      if (file == null) return;
      final stamp = DateTime.now().toIso8601String();
      await file.writeAsString('$stamp $line\n', mode: FileMode.append);
    } catch (_) {
      // السجل مش جزء من وظيفة التطبيق؛ فشله مش مشكلة.
    }
  }

  /// آخر [count] سطور من السجل (الأحدث في الآخر).
  static Future<List<String>> tail({int count = 6}) async {
    try {
      final file = await _file();
      if (file == null || !await file.exists()) return const <String>[];
      final lines = await file.readAsLines();
      if (lines.length <= count) return lines;
      return lines.sublist(lines.length - count);
    } catch (_) {
      return const <String>[];
    }
  }
}
