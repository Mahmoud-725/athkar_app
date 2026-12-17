import 'dart:math' as math;

/// حالة شاشة القبلة في لحظة معينة.
///
/// كل الزوايا بالدرجات، والاتجاه 0 = الشمال الحقيقي وبيزيد في اتجاه عقارب الساعة.
class QiblaState {
  const QiblaState({
    this.trueHeading,
    this.qiblaBearing,
    this.tiltDegrees = 0,
    this.fieldStrength = 0,
    this.hasSensors = false,
    this.samples = 0,
    this.distanceToMakkahKm,
  });

  /// اتجاه الهاتف بعد تصحيح الانحراف المغناطيسي (شمال حقيقي).
  final double? trueHeading;

  /// اتجاه الكعبة من مكان المستخدم (شمال حقيقي).
  final double? qiblaBearing;

  /// زاوية ميل الهاتف عن الوضع الأفقي.
  final double tiltDegrees;

  /// شدة المجال المغناطيسي المقاسة بالميكروتسلا.
  final double fieldStrength;

  final bool hasSensors;
  final int samples;
  final double? distanceToMakkahKm;

  /// فرق الزاوية بين اتجاه الهاتف واتجاه القبلة، من -180 لـ 180.
  double? get delta {
    final heading = trueHeading;
    final bearing = qiblaBearing;
    if (heading == null || bearing == null) return null;
    var diff = (bearing - heading) % 360;
    if (diff > 180) diff -= 360;
    if (diff < -180) diff += 360;
    return diff;
  }

  /// هامش القبول: 3 درجات زي ما في المواصفات.
  static const double tolerance = 3;

  bool get aligned {
    final d = delta;
    return d != null && d.abs() <= tolerance;
  }

  /// المجال المغناطيسي للأرض بين 25 و65 ميكروتسلا تقريبًا. الخروج عن المدى
  /// ده معناه إن فيه معدن أو مغناطيس قريب بيلخبط الحساس.
  bool get magneticInterference {
    if (!hasSensors || samples < 10) return false;
    return fieldStrength < 20 || fieldStrength > 75;
  }

  /// دقة منخفضة: إما تشويش مغناطيسي أو اهتزاز عالي في القراءات.
  bool get lowAccuracy => magneticInterference;

  /// الهاتف مايل أكتر من 20 درجة، والقبلة أدق وهو مسطح.
  bool get shouldLayFlat => tiltDegrees > 20;

  QiblaState copyWith({
    double? trueHeading,
    double? qiblaBearing,
    double? tiltDegrees,
    double? fieldStrength,
    bool? hasSensors,
    int? samples,
    double? distanceToMakkahKm,
  }) {
    return QiblaState(
      trueHeading: trueHeading ?? this.trueHeading,
      qiblaBearing: qiblaBearing ?? this.qiblaBearing,
      tiltDegrees: tiltDegrees ?? this.tiltDegrees,
      fieldStrength: fieldStrength ?? this.fieldStrength,
      hasSensors: hasSensors ?? this.hasSensors,
      samples: samples ?? this.samples,
      distanceToMakkahKm: distanceToMakkahKm ?? this.distanceToMakkahKm,
    );
  }
}

/// مسافات واتجاهات مساعدة.
abstract final class GeoMath {
  /// المسافة بالكيلومتر بين نقطتين (haversine).
  static double distanceKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadius = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _rad(double degrees) => degrees * math.pi / 180;
}
