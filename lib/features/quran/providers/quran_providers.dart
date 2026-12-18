import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran_repository.dart';
import '../domain/quran_models.dart';

final quranRepositoryProvider = Provider<QuranRepository>(
  (ref) => const QuranRepository(),
);

/// نص المصحف وبياناته. بيتحمّل مرة واحدة من الأصل المدمج.
final quranDataProvider = FutureProvider<QuranData>(
  (ref) => ref.read(quranRepositoryProvider).load(),
);

/// صفحة معيّنة (1..604).
final quranPageProvider = Provider.family<QuranPageData?, int>((ref, page) {
  final data = ref.watch(quranDataProvider).value;
  if (data == null) return null;
  if (page < 1 || page > data.totalPages) return null;
  return data.pages[page - 1];
});

/// حجم خط المصحف. بيتحفظ عشان يفضل زي ما المستخدم ظبطه.
class QuranFontSizeNotifier extends Notifier<double> {
  static const String _key = 'quran.fontSize';
  static const double minSize = 16;
  static const double maxSize = 34;

  Future<void>? _loading;
  bool _userTouched = false;

  @override
  double build() {
    _userTouched = false;
    _loading = _restore();
    return 20;
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getDouble(_key);
      if (value != null && !_userTouched) {
        state = value.clamp(minSize, maxSize).toDouble();
        ref.notifyListeners();
      }
    } catch (_) {
      // التخزين مش متاح: بنكمل بالحجم الافتراضي.
    }
  }

  Future<void> set(double value) async {
    await _loading;
    _userTouched = true;
    state = value.clamp(minSize, maxSize).toDouble();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_key, state);
    } catch (_) {
      // مش مشكلة: الحجم هيفضل في الذاكرة للجلسة دي.
    }
  }
}

final quranFontSizeProvider = NotifierProvider<QuranFontSizeNotifier, double>(
  QuranFontSizeNotifier.new,
);

/// آخر موضع قراءة محفوظ في المصحف.
class QuranLastRead {
  const QuranLastRead({
    required this.page,
    required this.surahName,
    this.totalPages = 604,
  });

  final int page;
  final String surahName;
  final int totalPages;

  double get fraction => (page / totalPages).clamp(0, 1).toDouble();

  Map<String, dynamic> toJson() => <String, dynamic>{
    'page': page,
    'surahName': surahName,
  };

  static QuranLastRead? fromJson(Map<String, dynamic> json) {
    final page = json['page'];
    final name = json['surahName'];
    if (page is! int || name is! String) return null;
    return QuranLastRead(page: page, surahName: name);
  }
}

class QuranLastReadNotifier extends Notifier<QuranLastRead?> {
  static const String _key = 'quran.lastRead';

  Future<void>? _loading;
  bool _userTouched = false;

  @override
  QuranLastRead? build() {
    _userTouched = false;
    _loading = _restore();
    return null;
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && !_userTouched) {
        final parsed = QuranLastRead.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        if (parsed != null) {
          state = parsed;
          ref.notifyListeners();
        }
      }
    } catch (_) {
      // التخزين مش متاح أو البيانات تالفة: بنبدأ من غير موضع محفوظ.
    }
  }

  Future<void> save({required int page, required String surahName}) async {
    await _loading;
    _userTouched = true;
    state = QuranLastRead(page: page, surahName: surahName);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(state!.toJson()));
    } catch (_) {
      // مش مشكلة: الموضع هيفضل في الذاكرة.
    }
  }
}

final quranLastReadProvider =
    NotifierProvider<QuranLastReadNotifier, QuranLastRead?>(
      QuranLastReadNotifier.new,
    );
