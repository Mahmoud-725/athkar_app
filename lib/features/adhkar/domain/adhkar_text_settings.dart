import 'package:material_ui/material_ui.dart';

/// حجم خط نص الذكر.
enum AdhkarTextSize {
  small,
  medium,
  large;

  /// مقاس النص بالنقاط. الوسطاني هو اللي التطبيق كان عليه.
  double get fontSize {
    switch (this) {
      case AdhkarTextSize.small:
        return 14;
      case AdhkarTextSize.medium:
        return 16;
      case AdhkarTextSize.large:
        return 21;
    }
  }

  String get arabicTitle {
    switch (this) {
      case AdhkarTextSize.small:
        return 'صغير';
      case AdhkarTextSize.medium:
        return 'متوسط';
      case AdhkarTextSize.large:
        return 'كبير';
    }
  }
}

/// إعداد نص الذكر: الحجم والسُمك. خط الأذكار (Amiri) فيه وزن عادي وعريض بس،
/// فالسُمك اختيارين مش سلايدر.
class AdhkarTextSettings {
  const AdhkarTextSettings({
    this.size = AdhkarTextSize.medium,
    this.bold = false,
  });

  /// مفتاح التخزين في SharedPreferences.
  static const String prefsKey = 'adhkar.textStyle';

  final AdhkarTextSize size;
  final bool bold;

  double get fontSize => size.fontSize;

  FontWeight get fontWeight => bold ? FontWeight.w700 : FontWeight.w400;

  AdhkarTextSettings copyWith({AdhkarTextSize? size, bool? bold}) {
    return AdhkarTextSettings(
      size: size ?? this.size,
      bold: bold ?? this.bold,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'size': size.name,
    'bold': bold,
  };

  factory AdhkarTextSettings.fromJson(Map<String, dynamic> json) {
    final name = json['size'] as String?;
    return AdhkarTextSettings(
      size: AdhkarTextSize.values.firstWhere(
        (value) => value.name == name,
        orElse: () => AdhkarTextSize.medium,
      ),
      bold: (json['bold'] as bool?) ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdhkarTextSettings && other.size == size && other.bold == bold;

  @override
  int get hashCode => Object.hash(size, bold);
}
