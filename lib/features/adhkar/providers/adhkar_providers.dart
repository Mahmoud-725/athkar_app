import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/adhkar_repository.dart';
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

/// عدّاد كل ذكر: dhikrId -> عدد المرات اللي اتقالت.
class DhikrCounterNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const <String, int>{};

  void increment(String id, int max) {
    final current = state[id] ?? 0;
    if (current >= max) return;
    state = <String, int>{...state, id: current + 1};
  }

  void reset(String id) {
    final next = Map<String, int>.from(state)..remove(id);
    state = next;
  }

  void resetAll() => state = const <String, int>{};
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
