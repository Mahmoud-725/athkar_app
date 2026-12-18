import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/clock_providers.dart';
import 'memorization_providers.dart';

/// الصفحات اللي اتراجعت (بتتشال من قائمة المراجعة).
class ReviewedPagesNotifier extends Notifier<Set<int>> {
  static const String _key = 'memorization.reviewed';

  Future<void>? _loading;
  bool _userTouched = false;

  @override
  Set<int> build() {
    _userTouched = false;
    _loading = _restore();
    return <int>{};
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || _userTouched) return;
      try {
        final list = (jsonDecode(raw) as List<dynamic>).cast<int>();
        state = list.toSet();
      } catch (_) {
        state = <int>{};
      }
      ref.notifyListeners();
    } catch (_) {
      // التخزين مش متاح: بنكمل بقائمة فاضية.
    }
  }

  Future<void> markReviewed(int page) async {
    await _loading;
    _userTouched = true;
    state = <int>{...state, page};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.toList()));
  }

  Future<void> clear() async {
    await _loading;
    _userTouched = true;
    state = <int>{};
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

final reviewedPagesProvider =
    NotifierProvider<ReviewedPagesNotifier, Set<int>>(
      ReviewedPagesNotifier.new,
    );

/// الصفحات اللي اتحفظت في آخر ٧ أيام ومحتاجة مراجعة (اللي اتراجعت بتتشال).
final pagesDueForReviewProvider = Provider<List<int>>((ref) {
  final state = ref.watch(memorizationProvider);
  final reviewed = ref.watch(reviewedPagesProvider);
  final today = ref.watch(todayProvider).value ?? DateTime.now();
  final recent = state.recentPagesAt(7, today);
  final due = recent.where((page) => !reviewed.contains(page)).toList()..sort();
  return due;
});
