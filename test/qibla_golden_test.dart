@Tags(<String>['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:athkar_app/core/theme/app_theme.dart';
import 'package:athkar_app/features/prayer/providers/prayer_providers.dart';
import 'package:athkar_app/features/qibla/domain/qibla_state.dart';
import 'package:athkar_app/features/qibla/providers/qibla_providers.dart';
import 'package:athkar_app/features/qibla/qibla_page.dart';

import 'test_fonts.dart';

class _FixedQibla extends QiblaController {
  _FixedQibla(this.fixed);

  final QiblaState fixed;

  @override
  QiblaState build() => fixed;
}

Widget _harness(ThemeData theme, QiblaState state) {
  return ProviderScope(
    overrides: [
      appLocationProvider.overrideWith(
        (ref) async => const AppLocation(
          latitude: 30.0444,
          longitude: 31.2357,
          isFallback: false,
        ),
      ),
      qiblaControllerProvider.overrideWith(() => _FixedQibla(state)),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const QiblaPage(),
    ),
  );
}

/// بعيد عن القبلة بـ 42 درجة، الهاتف مرفوع شوية.
const _farState = QiblaState(
  trueHeading: 93,
  qiblaBearing: 135,
  tiltDegrees: 8,
  fieldStrength: 44,
  hasSensors: true,
  samples: 120,
  distanceToMakkahKm: 1290,
);

/// في اتجاه القبلة بالظبط.
const _alignedState = QiblaState(
  trueHeading: 136,
  qiblaBearing: 135,
  tiltDegrees: 4,
  fieldStrength: 46,
  hasSensors: true,
  samples: 200,
  distanceToMakkahKm: 1290,
);

/// دقة ضعيفة + ميل.
const _messyState = QiblaState(
  trueHeading: 40,
  qiblaBearing: 135,
  tiltDegrees: 38,
  fieldStrength: 12,
  hasSensors: true,
  samples: 60,
  distanceToMakkahKm: 1290,
);

void main() {
  setUpAll(loadTestFonts);

  Future<void> shoot(
    WidgetTester tester,
    ThemeData theme,
    QiblaState state,
    String name, {
    bool mapMode = false,
  }) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(theme, state));
    await tester.pumpAndSettle();
    if (mapMode) {
      await tester.tap(find.byIcon(Icons.map_outlined));
      await tester.pumpAndSettle();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('qibla light far', (tester) async {
    await shoot(tester, AppTheme.light, _farState, 'qibla_light_far');
  });

  testWidgets('qibla dark aligned', (tester) async {
    await shoot(tester, AppTheme.dark, _alignedState, 'qibla_dark_aligned');
  });

  testWidgets('qibla light hints', (tester) async {
    await shoot(tester, AppTheme.light, _messyState, 'qibla_light_hints');
  });

  compassVerificationTests();

  testWidgets('qibla map mode', (tester) async {
    await shoot(
      tester,
      AppTheme.light,
      _alignedState,
      'qibla_map_mode',
      mapMode: true,
    );
  });
}

/// تحقق من اتجاه الوردة: heading=0 يعني الهاتف متجه شمال حقيقي، فشمال لازم
/// يبقى فوق والكعبة على 136.137° (اتجاه القاهرة).
void compassVerificationTests() {
  const cairo = QiblaState(
    trueHeading: 0,
    qiblaBearing: 136.137,
    tiltDegrees: 0,
    fieldStrength: 45,
    hasSensors: true,
    samples: 150,
    distanceToMakkahKm: 1290,
  );

  testWidgets('qibla cairo heading 0', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_harness(AppTheme.light, cairo));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/qibla_cairo_heading0.png'),
    );
  });

  testWidgets('qibla cairo heading 90', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _harness(
        AppTheme.light,
        const QiblaState(
          trueHeading: 90,
          qiblaBearing: 136.137,
          tiltDegrees: 0,
          fieldStrength: 45,
          hasSensors: true,
          samples: 150,
          distanceToMakkahKm: 1290,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/qibla_cairo_heading90.png'),
    );
  });
}
