import 'dart:async';
import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../prayer/providers/prayer_providers.dart';
import '../data/declination_service.dart';
import '../domain/qibla_state.dart';

final declinationServiceProvider = Provider<DeclinationService>(
  (ref) => const DeclinationService(),
);

/// اتجاه الكعبة من مكان المستخدم (شمال حقيقي).
final qiblaBearingProvider = Provider<double?>((ref) {
  final location = ref.watch(appLocationProvider).value;
  if (location == null) return null;
  return Qibla(Coordinates(location.latitude, location.longitude)).direction;
});

/// المسافة للكعبة بالكيلومتر.
final distanceToMakkahProvider = Provider<double?>((ref) {
  final location = ref.watch(appLocationProvider).value;
  if (location == null) return null;
  return GeoMath.distanceKm(
    location.latitude,
    location.longitude,
    Qibla.MAKKAH.latitude,
    Qibla.MAKKAH.longitude,
  );
});

/// محرك القبلة: بيجمع التسارع والمغناطيسية، بيحسب الاتجاه مع تصحيح الميل
/// والانحراف المغناطيسي، وبيعمل فلتر low-pass على المتجهات عشان المؤشر
/// يتحرك ناعم من غير رعشة.
class QiblaController extends Notifier<QiblaState> {
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<MagnetometerEvent>? _magSub;

  // آخر قراءة من الحساسين.
  List<double>? _accel;
  List<double>? _mag;

  // متوسط متجهي (sin/cos) للفلتر.
  double _sinSum = 0;
  double _cosSum = 0;
  int _filtered = 0;

  /// معامل الفلتر: كل ما يصغر، الحركة تبقى أنعم وأبطأ.
  static const double _alpha = 0.15;

  double _declination = 0;
  int _samples = 0;

  @override
  QiblaState build() {
    final location = ref.watch(appLocationProvider).value;
    final bearing = ref.watch(qiblaBearingProvider);
    final distance = ref.watch(distanceToMakkahProvider);

    _start(location?.latitude, location?.longitude);

    ref.onDispose(() {
      _accelSub?.cancel();
      _magSub?.cancel();
    });

    return QiblaState(
      qiblaBearing: bearing,
      distanceToMakkahKm: distance,
    );
  }

  void _start(double? latitude, double? longitude) {
    _accelSub?.cancel();
    _magSub?.cancel();
    _sinSum = 0;
    _cosSum = 0;
    _filtered = 0;
    _samples = 0;

    if (latitude == null || longitude == null) return;

    // الانحراف المغناطيسي مرة واحدة لكل مكان (بيتغير ببطء شديد).
    unawaited(
      ref
          .read(declinationServiceProvider)
          .declination(latitude: latitude, longitude: longitude)
          .then((value) {
            _declination = value;
            _recompute();
          }),
    );

    _accelSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.uiInterval,
    ).listen((event) {
      _accel = <double>[event.x, event.y, event.z];
      _recompute();
    });

    _magSub = magnetometerEventStream(
      samplingPeriod: SensorInterval.uiInterval,
    ).listen((event) {
      _mag = <double>[event.x, event.y, event.z];
      _recompute();
    });
  }

  void _recompute() {
    final accel = _accel;
    final mag = _mag;
    if (accel == null || mag == null) return;

    final ax = accel[0], ay = accel[1], az = accel[2];
    final mx = mag[0], my = mag[1], mz = mag[2];

    final gravity = math.sqrt(ax * ax + ay * ay + az * az);
    if (gravity == 0) return;

    final fieldStrength = math.sqrt(mx * mx + my * my + mz * mz);
    final tiltDegrees =
        180 / math.pi * math.acos((az / gravity).clamp(-1.0, 1.0));

    // زوايا الميل (roll / pitch) من التسارع.
    final roll = math.atan2(ay, az);
    final pitch = math.atan2(-ax, math.sqrt(ay * ay + az * az));

    // تدوير قراءة المغناطيسية على المستوى الأفقي.
    final xh = mx * math.cos(pitch) + mz * math.sin(pitch);
    final yh =
        mx * math.sin(roll) * math.sin(pitch) +
        my * math.cos(roll) -
        mz * math.sin(roll) * math.cos(pitch);

    if (xh == 0 && yh == 0) return;

    var magneticHeading = math.atan2(-yh, xh) * 180 / math.pi;
    if (magneticHeading < 0) magneticHeading += 360;

    // الشمال الحقيقي = المغناطيسي + الانحراف.
    var trueHeading = (magneticHeading + _declination) % 360;
    if (trueHeading < 0) trueHeading += 360;

    _samples++;

    // فلتر low-pass على المتجه: بنجمع sin/cos ونطلع المتوسط.
    final rad = trueHeading * math.pi / 180;
    if (_filtered == 0) {
      _sinSum = math.sin(rad);
      _cosSum = math.cos(rad);
    } else {
      _sinSum = _sinSum * (1 - _alpha) + math.sin(rad) * _alpha;
      _cosSum = _cosSum * (1 - _alpha) + math.cos(rad) * _alpha;
    }
    _filtered++;

    var smoothed = math.atan2(_sinSum, _cosSum) * 180 / math.pi;
    if (smoothed < 0) smoothed += 360;

    state = QiblaState(
      trueHeading: smoothed,
      qiblaBearing: state.qiblaBearing,
      tiltDegrees: tiltDegrees,
      fieldStrength: fieldStrength,
      hasSensors: true,
      samples: _samples,
      distanceToMakkahKm: state.distanceToMakkahKm,
    );
  }
}

final qiblaControllerProvider = NotifierProvider<QiblaController, QiblaState>(
  QiblaController.new,
);
