import 'package:timezone/timezone.dart' as tz;

/// من فين جت إحداثيات الحساب.
enum LocationSource {
  /// من حساسات الجهاز.
  device,

  /// آخر موقع معروف محفوظ من الجهاز.
  lastKnown,

  /// مدينة اختارها المستخدم يدويًا.
  manual,

  /// احتياطي أخير (القاهرة) لما مفيش أي حاجة تانية.
  fallback,
}

/// مكان الحساب: إحداثيات + اسم للعرض + المنطقة الزمنية.
class AppLocation {
  const AppLocation({
    required this.latitude,
    required this.longitude,
    required this.source,
    this.label,
    this.tzName,
  });

  final double latitude;
  final double longitude;
  final LocationSource source;

  /// اسم المنطقة اللي بيتعرض في الهيدر.
  final String? label;

  /// المنطقة الزمنية للمدينة المختارة يدويًا (null = توقيت الجهاز).
  final String? tzName;

  /// المواقيت مش محسوبة على موقع الجهاز الحقيقي.
  bool get isFallback =>
      source == LocationSource.fallback ||
      source == LocationSource.lastKnown ||
      source == LocationSource.manual;

  static const AppLocation cairoFallback = AppLocation(
    latitude: 30.0444,
    longitude: 31.2357,
    source: LocationSource.fallback,
    label: 'القاهرة',
    tzName: 'Africa/Cairo',
  );

  /// بيحوّل وقت محسوب (UTC) لتوقيت المكان: توقيت المدينة لو محددة،
  /// وإلا توقيت الجهاز.
  DateTime toLocalTime(DateTime utc) {
    final name = tzName;
    if (name == null) return utc.toLocal();
    try {
      return tz.TZDateTime.from(utc, tz.getLocation(name));
    } catch (_) {
      return utc.toLocal();
    }
  }

  AppLocation copyWith({
    double? latitude,
    double? longitude,
    LocationSource? source,
    String? label,
    String? tzName,
    bool clearTz = false,
  }) {
    return AppLocation(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      source: source ?? this.source,
      label: label ?? this.label,
      tzName: clearTz ? null : (tzName ?? this.tzName),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'lat': latitude,
    'lon': longitude,
    'source': source.name,
    'label': label,
    'tz': tzName,
  };

  static AppLocation? fromJson(Map<String, dynamic> json) {
    final lat = json['lat'];
    final lon = json['lon'];
    if (lat is! num || lon is! num) return null;
    final sourceName = json['source'] as String?;
    return AppLocation(
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      source: LocationSource.values.firstWhere(
        (s) => s.name == sourceName,
        orElse: () => LocationSource.lastKnown,
      ),
      label: json['label'] as String?,
      tzName: json['tz'] as String?,
    );
  }
}

/// مدينة من القائمة المدمجة.
class CityOption {
  const CityOption({
    required this.name,
    required this.tzName,
    required this.latitude,
    required this.longitude,
    this.nameEn = '',
  });

  final String name;
  final String nameEn;
  final String tzName;
  final double latitude;
  final double longitude;

  static CityOption fromJson(Map<String, dynamic> json) => CityOption(
    name: json['name'] as String,
    nameEn: (json['nameEn'] as String?) ?? '',
    tzName: json['tz'] as String,
    latitude: (json['lat'] as num).toDouble(),
    longitude: (json['lon'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'nameEn': nameEn,
    'tz': tzName,
    'lat': latitude,
    'lon': longitude,
  };

  AppLocation toLocation() => AppLocation(
    latitude: latitude,
    longitude: longitude,
    source: LocationSource.manual,
    label: name,
    tzName: tzName,
  );
}
