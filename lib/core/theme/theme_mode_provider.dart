import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// وضع المظهر: فاتح أو داكن أو تلقائي (يتبع النظام). الاختيار محفوظ.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const String _key = 'theme.mode';

  bool _userTouched = false;

  @override
  ThemeMode build() {
    _restore();
    return ThemeMode.system;
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_userTouched) return;
      final raw = prefs.getString(_key);
      final mode = switch (raw) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      if (mode != state) state = mode;
    } catch (_) {
      // التخزين مش متاح: بنكمل على وضع النظام.
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    _userTouched = true;
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      });
    } catch (_) {
      // الاختيار بيفضل شغال في الجلسة الحالية.
    }
  }

  /// الوضع الفعلي على الشاشة دلوقت (بيحل «تلقائي» حسب النظام).
  bool get isDarkNow {
    if (state == ThemeMode.dark) return true;
    if (state == ThemeMode.light) return false;
    final brightness = WidgetsBinding
        .instance
        .platformDispatcher
        .platformBrightness;
    return brightness == Brightness.dark;
  }

  /// زرار الهيدر: بيقلب بين فاتح وداكن ويثبّت الاختيار.
  Future<void> toggle() =>
      setMode(isDarkNow ? ThemeMode.light : ThemeMode.dark);
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
