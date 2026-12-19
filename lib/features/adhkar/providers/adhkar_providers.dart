import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/clock_providers.dart';
import '../data/adhkar_repository.dart';
import '../data/adhkar_store.dart';
import '../domain/adhkar_text_settings.dart';
import '../domain/dhikr.dart';

final adhkarRepositoryProvider = Provider<AdhkarRepository>(
  (ref) => const AdhkarRepository(),
);

/// كل المجموعات محمّلة من الأصل مرة واحدة.
final adhkarDataProvider = FutureProvider<List<AdhkarCollection>>((ref) {
  return ref.watch(adhkarRepositoryProvider).load();
});

final adhkarCollectionProvider =
    FutureProvider.family<AdhkarCollection, AdhkarPeriod>((ref, period) async {
      final all = await ref.watch(adhkarDataProvider.future);
      for (final collection in all) {
        if (collection.period == period) return collection;
      }
      return AdhkarCollection(period: period, items: const <Dhikr>[]);
    });

class AdhkarPeriodNotifier extends Notifier<AdhkarPeriod> {
  @override
  AdhkarPeriod build() => AdhkarPeriod.morning;

  void select(AdhkarPeriod period) => state = period;
}

final adhkarPeriodProvider =
    NotifierProvider<AdhkarPeriodNotifier, AdhkarPeriod>(
      AdhkarPeriodNotifier.new,
    );

final adhkarStoreProvider = Provider<AdhkarStore>((ref) => const AdhkarStore());

/// حجم وسُمك خط نص الذكر. بيتحفظ على الجهاز وبيتطبق على كل الذكر.
class AdhkarTextSettingsNotifier extends Notifier<AdhkarTextSettings> {
  static const String _key = AdhkarTextSettings.prefsKey;

  @override
  AdhkarTextSettings build() {
    _restore();
    return const AdhkarTextSettings();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      state = AdhkarTextSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      // التخزين مش متاح أو المحفوظ تالف: بنكمل بالافتراضي.
    }
  }

  Future<void> setSize(AdhkarTextSize size) async {
    state = state.copyWith(size: size);
    await _persist();
  }

  Future<void> setBold(bool bold) async {
    state = state.copyWith(bold: bold);
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(state.toJson()));
    } catch (_) {
      // مش مشكلة: الإعداد بيفضل شغّال في الجلسة دي.
    }
  }
}

final adhkarTextSettingsProvider =
    NotifierProvider<AdhkarTextSettingsNotifier, AdhkarTextSettings>(
      AdhkarTextSettingsNotifier.new,
    );

/// عدّاد كل ذكر: dhikrId -> عدد المرات اللي اتقالت.
///
/// التقدم بيتحفظ على الجهاز مع تاريخ اليوم، فبيرجع زي ما هو بعد قفل التطبيق،
/// وبيتصفّر لما اليوم يتغيّر.
class DhikrCounterNotifier extends Notifier<Map<String, int>> {
  String _date = '';

  @override
  Map<String, int> build() {
    _restore();
    return const <String, int>{};
  }

  AdhkarStore get _store => ref.read(adhkarStoreProvider);

  /// تاريخ اليوم بصيغة yyyy-mm-dd.
  String get _today {
    final now = ref.read(todayProvider).value ?? DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  Future<void> _restore() async {
    final today = _today;
    _date = today;
    final saved = await _store.load();
    if (saved.date != today) {
      // يوم جديد: العدّادات بتتصفّر، والتاريخ الجديد بيتكتب مكان القديم.
      if (saved.date != null) await _store.save(today, const <String, int>{});
      return;
    }
    if (state.isEmpty) {
      state = saved.counts;
      return;
    }
    // حصل عدّ قبل ما التحميل يخلص: بناخد الأكبر من الاتنين.
    final merged = <String, int>{...saved.counts};
    state.forEach((id, value) {
      final previous = merged[id] ?? 0;
      if (value > previous) merged[id] = value;
    });
    state = merged;
  }

  Future<void> _persist(Map<String, int> next) async {
    state = next;
    await _store.save(_date.isEmpty ? _today : _date, next);
  }

  void increment(String id, int max) {
    final current = state[id] ?? 0;
    if (current >= max) return;
    _persist(<String, int>{...state, id: current + 1});
  }

  void reset(String id) {
    final next = Map<String, int>.from(state)..remove(id);
    _persist(next);
  }

  void resetAll() => _persist(const <String, int>{});
}

final dhikrCountsProvider =
    NotifierProvider<DhikrCounterNotifier, Map<String, int>>(
      DhikrCounterNotifier.new,
    );

/// تقدم الفترة: كام ذكر خلص من الإجمالي.
class AdhkarProgress {
  const AdhkarProgress({required this.done, required this.total});

  final int done;
  final int total;

  double get ratio => total == 0 ? 0 : done / total;
}

final adhkarProgressProvider =
    Provider.family<AdhkarProgress, AdhkarPeriod>((ref, period) {
      final collection = ref.watch(adhkarCollectionProvider(period)).value;
      final counts = ref.watch(dhikrCountsProvider);
      if (collection == null) {
        return const AdhkarProgress(done: 0, total: 0);
      }
      final done = collection.items
          .where((dhikr) => (counts[dhikr.id] ?? 0) >= dhikr.repeat)
          .length;
      return AdhkarProgress(done: done, total: collection.total);
    });
