/// تحويل الأرقام الغربية لأرقام عربية-هندية (٠١٢٣) للعرض.
abstract final class ArabicDigits {
  static const List<String> _digits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  /// بيحوّل الأرقام العربية-الهندية (٠١٢) لاتينية (012) وبيشيل أي حاجة تانية.
  static String parse(String text) {
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + (rune - 0x0660));
      } else if (rune >= 0x30 && rune <= 0x39) {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  /// بيحوّل كل رقم في النص. الحاجات التانية زي النقطتين و«ص/م» بتفضل زي ما هي.
  static String format(String text) {
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      if (rune >= 0x30 && rune <= 0x39) {
        buffer.write(_digits[rune - 0x30]);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }
}
