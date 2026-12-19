import 'package:hijri/hijri_calendar.dart';

import 'arabic_digits.dart';

/// تنسيق التواريخ والأوقات بالعربي من غير أي اعتماد على بيانات لغة خارجية،
/// عشان التطبيق يفضل شغال أوفلاين.
abstract final class DateText {
  /// الأرقام بتتحوّل حسب [ArabicDigits.useArabicIndic] — لاتينية دلوقتي.
  static String _d(String text) => ArabicDigits.format(text);

  static const List<String> _gregorianMonths = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _weekDays = <String>[
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  /// "الخميس 17 ديسمبر 2026"
  static String gregorian(DateTime date) {
    final day = _weekDays[date.weekday - 1];
    final month = _gregorianMonths[date.month - 1];
    return _d('$day ${date.day} $month ${date.year}');
  }

  /// "3 رجب 1448 هـ"
  static String hijri(DateTime date) {
    HijriCalendar.language = 'ar';
    final h = HijriCalendar.fromDate(date);
    // بناخد اسم الشهر بس من الباكدج، والأرقام بنكتبها غربية زي باقي التطبيق.
    final month = h.format(h.hYear, h.hMonth, h.hDay, 'MMMM');
    return _d('${h.hDay} $month ${h.hYear} هـ');
  }

  /// "3:42 م"
  static String time(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour < 12 ? 'ص' : 'م';
    return _d('$hour:$minute $period');
  }

  /// "باقي ساعة و12 دقيقة" أو "باقي 4 دقايق".
  static String remaining(Duration duration) {
    if (duration.isNegative) return 'الوقت فات';
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours == 0 && minutes == 0) return 'باقي أقل من دقيقة';
    if (hours == 0) return _d('باقي $minutes دقيقة');
    if (minutes == 0) {
      return hours == 1 ? 'باقي ساعة' : _d('باقي $hours ساعات');
    }
    final hourText = hours == 1 ? 'ساعة' : '$hours ساعات';
    return _d('باقي $hourText و$minutes دقيقة');
  }
}
