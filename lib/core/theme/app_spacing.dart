import 'package:material_ui/material_ui.dart';

/// شبكة 4px، الحواف، وأهداف اللمس. كل الشاشات بتاخد من هنا بدل أرقام سايبة.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 14;
  static const double lg = 16;
  static const double xl = 24;

  /// أقل هدف لمس مسموح.
  static const double minTouch = 48;
}

abstract final class AppRadius {
  static const double heroCard = 26;
  static const double listCard = 20;
  static const double iconBox = 12;
  static const double navBar = 24;
  static const double mushafPage = 22;
  static const double mushafFrame = 16;
  static const double mushafInner = 12;
  static const double button = 14;
  static const double chip = 999;

  /// مربع الأيقونة 34×34.
  static const double iconBoxSize = 34;
}

abstract final class AppStroke {
  /// خط شعري للفواصل.
  static const double hairline = 0.5;

  /// إطار نحاسي رفيع لصفحة المصحف.
  static const double brassFrame = 1;
}

/// قياسات التخطيط المرتبطة بالشريط العائم والمساحات الآمنة.
abstract final class AppLayout {
  /// ارتفاع محتوى الشريط العائم (هدف لمس 48 + حشوة 8 فوق وتحت).
  static const double navBarHeight = 64;

  /// الهامش اللي الشريط بيطفو بيه عن حافة الشاشة.
  static const double navBarMargin = 12;

  /// inset النظام الحقيقي (شريط الرجوع/الهوم).
  ///
  /// بناخده من الـ View مباشرة مش من MediaQuery، لأن Scaffold بيصفّر
  /// padding.bottom جوه الـ body، فالشاشات كانت بتحسب مسافة أقل من الشريط
  /// العائم الحقيقي وزر آخر الصفحة كان بيتخبى تحته.
  static double bottomInset(BuildContext context) {
    final view = View.of(context);
    return view.viewPadding.bottom / view.devicePixelRatio;
  }

  static double navBarSpace(BuildContext context) =>
      navBarHeight + navBarMargin + bottomInset(context);

  /// حشوة أسفل السكرول عشان آخر عنصر يطلع فوق الشريط العائم بالكامل.
  static double contentBottomPadding(BuildContext context) =>
      navBarSpace(context) + AppSpacing.xl;
}
