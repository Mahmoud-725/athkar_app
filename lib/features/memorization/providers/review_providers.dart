import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'memorization_providers.dart';

/// الصفحات اللي اتراجعت (بتتشال من قائمة المراجعة).
class ReviewedPagesNotifier extends Notifier<Set<int>> {
  static const String _key = 'memorization.reviewed';

  @override
  Set<int> build() {
    _restore();
    return <int>{};
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = (jsonDecode(raw) as List<dynamic>).cast<int>();
      state = list.toSet();
    } catch (_) {
      state = <int>{};
    }
  }

  Future<void> markReviewed(int page) async {
    state = <int>{...state, page};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.toList()));
  }

  Future<void> clear() async {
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
  final recent = state.recentPages(7);
  final due = recent.where((page) => !reviewed.contains(page)).toList()..sort();
  return due;
});
