import 'package:material_ui/material_ui.dart';

/// الألوان الخام من مواصفات محمود.
///
/// كل لون جديد يبدأ هنا، وبعدها يتستهلك عبر [AppPalette] حتى تفضل الشاشات
/// بعيدة عن قيم الهيكس المباشرة.
abstract final class AppColors {
  /// الأخضر الأساسي (نفسه في الفاتح والداكن).
  static const Color green = Color(0xFF1B6B50);

  /// الذهبي. ثابت في الوضعين حسب المواصفات.
  static const Color gold = Color(0xFFC9A227);

  // فاتح
  static const Color lightBackground = Color(0xFFFAF6EC);
  static const Color lightCard = Color(0xFFFFFCF3);
  static const Color lightCardHigh = Color(0xFFF2ECDC);
  static const Color lightText = Color(0xFF1F2A25);
  static const Color lightTextMuted = Color(0xFF5C6B63);
  static const Color lightOutline = Color(0xFFE3DCC9);
  static const Color lightInactive = Color(0xFF8A9490);

  // داكن
  static const Color darkBackground = Color(0xFF0F1A16);
  static const Color darkCard = Color(0xFF18271F);
  static const Color darkCardHigh = Color(0xFF1F3229);
  static const Color darkText = Color(0xFFE8E4D8);
  static const Color darkTextMuted = Color(0xFF9AA8A0);
  static const Color darkOutline = Color(0xFF2A3A32);
  static const Color darkInactive = Color(0xFF7C8A84);

  // مشتركة
  static const Color onGreen = Color(0xFFFFFFFF);
  static const Color onGold = Color(0xFF2A2205);
  static const Color mushafPaper = Color(0xFFF4EEDB);
  static const Color qiblaAligned = Color(0xFF2FA36B);
}
