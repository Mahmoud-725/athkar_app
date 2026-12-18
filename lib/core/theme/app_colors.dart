import 'package:material_ui/material_ui.dart';

/// ألوان الهوية البصرية الجديدة (Editorial): أخضر عميق، نحاسي هادئ، وورق دافي.
///
/// القاعدة: مفيش أسود أو أبيض نقي للنص، والنحاسي للتمييز بس مش كخلفية كبيرة.
/// كل لون هنا خام؛ الشاشات بتاخده من [AppTokens] أو [AppPalette] مش من هنا.
abstract final class AppColors {
  // ===== فاتح =====
  static const Color lightBg = Color(0xFFF7F3EA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightInk = Color(0xFF14231D);
  // كان #6C7771 وده كان 4.20:1 على الخلفية الفاتحة (تحت 4.5) و4.02:1
  // فوق خط النقش. غامقناه لـ 5.08:1 على الخلفية و4.86:1 فوق النقش.
  static const Color lightTextVariant = Color(0xFF5F6A64);
  static const Color lightPrimary = Color(0xFF0E3B2E);
  static const Color lightBrass = Color(0xFFB08D3C);
  static const Color lightHairline = Color(0x1414231D); // 8% ink
  static const Color lightHeroStart = Color(0xFF0E3B2E);
  static const Color lightHeroEnd = Color(0xFF23705A);
  static const Color lightHeroText = Color(0xFFF4EFE2);
  static const Color lightMushafPaper = Color(0xFFFBF8F0);

  // ===== داكن =====
  static const Color darkBg = Color(0xFF0A1310);
  static const Color darkSurface = Color(0xFF121D18);
  static const Color darkInk = Color(0xFFECE7DA);
  static const Color darkTextVariant = Color(0xFF8E9B93);
  static const Color darkPrimary = Color(0xFF6FC3A0);
  static const Color darkBrass = Color(0xFFC9A55A);
  static const Color darkHairline = Color(0x17ECE7DA); // 9% ink
  static const Color darkHeroStart = Color(0xFF0D3A2C);
  static const Color darkHeroEnd = Color(0xFF176049);
  static const Color darkHeroText = Color(0xFFF1ECDD);
  static const Color darkMushafPaper = Color(0xFF0F1914);

  // ===== وضع القراءة =====
  static const Color readerBg = Color(0xFFF4EEDB);
  static const Color readerInk = Color(0xFF2A2118);
  static const Color readerSurface = Color(0xFFEDE5CC);
  static const Color readerFrame = Color(0xFFC9A227);

  // ===== مشتركة =====
  static const Color gold = Color(0xFFC9A227);
  static const Color qiblaAligned = Color(0xFF2FA36B);
  static const Color sunArcGold = Color(0xFFD6B05C);
  static const Color sunDot = Color(0xFFE8C873);
  static const Color errorLight = Color(0xFFB3261E);
  static const Color errorDark = Color(0xFFF2B8B5);
}
