import 'dart:convert';

import 'package:athkar_app/core/providers/clock_providers.dart';
import 'package:athkar_app/features/adhkar/data/adhkar_store.dart';
import 'package:athkar_app/features/adhkar/providers/adhkar_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kToday = '2026-12-19';
const String kYesterday = '2026-12-18';

/// بيعمل الحاوية وبيستنى «تاريخ اليوم» يوصل من الـ stream قبل أي قراءة،
/// عشان الاختبار ما يقعش على تاريخ الجهاز الحقيقي.
Future<ProviderContainer> _container() async {
  final container = ProviderContainer(
    overrides: [
      todayProvider.overrideWith(
        (ref) => Stream<DateTime>.value(DateTime(2026, 12, 19, 9)),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.listen(todayProvider, (_, _) {});
  await _settle();
  return container;
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('التقدم بيرجع بعد ما التطبيق يتقفل ويفتح في نفس اليوم', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AdhkarStore.key: jsonEncode(<String, dynamic>{
        'd': kToday,
        'c': <String, int>{'a': 2, 'b': 1},
      }),
    });
    final container = await _container();
    container.read(dhikrCountsProvider);
    await _settle();
    expect(container.read(dhikrCountsProvider), <String, int>{'a': 2, 'b': 1});
  });

  test('العدّاد بيتحفظ أول ما يتزوّد', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final container = await _container();
    container.read(dhikrCountsProvider);
    await _settle();

    container.read(dhikrCountsProvider.notifier).increment('a', 3);
    await _settle();

    final prefs = await SharedPreferences.getInstance();
    final raw = jsonDecode(prefs.getString(AdhkarStore.key)!) as Map<String, dynamic>;
    expect(raw['d'], kToday);
    expect((raw['c'] as Map<String, dynamic>)['a'], 1);
  });

  test('يوم جديد: العدّاد بيبدأ من صفر', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AdhkarStore.key: jsonEncode(<String, dynamic>{
        'd': kYesterday,
        'c': <String, int>{'a': 5},
      }),
    });
    final container = await _container();
    container.read(dhikrCountsProvider);
    await _settle();

    expect(container.read(dhikrCountsProvider), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonDecode(prefs.getString(AdhkarStore.key)!) as Map<String, dynamic>;
    expect(raw['d'], kToday);
  });

  test('العدّاد بيقف عند عدد الذكر', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final container = await _container();
    container.read(dhikrCountsProvider);
    await _settle();

    final notifier = container.read(dhikrCountsProvider.notifier);
    for (var i = 0; i < 5; i++) {
      notifier.increment('a', 3);
    }
    await _settle();
    expect(container.read(dhikrCountsProvider)['a'], 3);
  });
}
