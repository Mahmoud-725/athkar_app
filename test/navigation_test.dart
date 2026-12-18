import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/features/home/providers/home_providers.dart';
import 'package:athkar_app/features/prayer/providers/prayer_providers.dart';
import 'package:athkar_app/features/adhkar/domain/dhikr.dart';
import 'package:athkar_app/features/adhkar/providers/adhkar_providers.dart';
import 'package:athkar_app/main.dart';

import 'test_fonts.dart';

/// وقت ثابت للاختبار.
final DateTime _fixedNow = DateTime(2026, 12, 17, 15, 30);

class _FixedDhikr extends DhikrProgressNotifier {
  _FixedDhikr({required this.done, required super.total});

  final int done;

  @override
  DhikrProgress build() => DhikrProgress(done: done, total: total);
}

final _overrides = [
  adhkarDataProvider.overrideWith(
    (ref) async => <AdhkarCollection>[
      const AdhkarCollection(
        period: AdhkarPeriod.morning,
        items: <Dhikr>[
          Dhikr(
            id: 'nav-1',
            text: 'سبحان الله.',
            repeat: 1,
            reference: 'مرجع تجريبي',
          ),
        ],
      ),
    ],
  ),
  clockProvider.overrideWith((ref) => Stream<DateTime>.value(_fixedNow)),
  appLocationProvider.overrideWith(
    (ref) async => const AppLocation(
      latitude: 30.0444,
      longitude: 31.2357,
      isFallback: false,
    ),
  ),
  lastReadProvider.overrideWith(
    (ref) => const LastRead(surahName: 'البقرة', page: 25),
  ),
  morningAdhkarProgressProvider.overrideWith(() => _FixedDhikr(done: 3, total: 12)),
  eveningAdhkarProgressProvider.overrideWith(() => _FixedDhikr(done: 7, total: 12)),
];

void main() {
  setUpAll(loadTestFonts);

  testWidgets('bottom navigation switches tabs and keeps state', (tester) async {
    setPhoneSurface(tester);

    await tester.pumpWidget(
      ProviderScope(overrides: _overrides, child: const AthkarApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('الصلاة القادمة'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.auto_stories_outlined));
    await tester.pumpAndSettle();
    expect(find.text('الصباح'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    expect(find.text('الصلاة القادمة'), findsOneWidget);
  });
}
