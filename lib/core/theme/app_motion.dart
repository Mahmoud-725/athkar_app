import 'package:material_ui/material_ui.dart';

/// مدد الحركة والمنحنى. بتحترم إعداد «تقليل الحركة» في النظام.
abstract final class AppMotion {
  /// تفاعل صغير (ضغط، تبديل حالة).
  static const Duration fast = Duration(milliseconds: 150);

  /// انتقال بين حالات/عناصر متوسطة.
  static const Duration medium = Duration(milliseconds: 250);

  /// عناصر كبيرة (كارت الهيرو، فتح الشاشات).
  static const Duration slow = Duration(milliseconds: 400);

  /// تحول الثيم.
  static const Duration theme = Duration(milliseconds: 300);

  static const Curve curve = Curves.easeOutCubic;

  /// لو النظام طالب تقليل الحركة، بنرجّع صفر.
  static Duration resolve(BuildContext context, Duration duration) {
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return disable ? Duration.zero : duration;
  }

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
