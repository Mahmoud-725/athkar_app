import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('athkar/location');

/// اسم المكان من الإحداثيات (reverse geocode) عن طريق Geocoder الأصلي
/// في أندرويد — من غير أي حزمة إضافية.
class GeocodedPlace {
  const GeocodedPlace({
    this.label,
    this.locality,
    this.subAdminArea,
    this.adminArea,
    this.country,
  });

  /// الاسم اللي بيتعرض في الهيدر (الحي أو المدينة).
  final String? label;
  final String? locality;
  final String? subAdminArea;
  final String? adminArea;
  final String? country;

  static GeocodedPlace? fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return null;
    return GeocodedPlace(
      label: map['label'] as String?,
      locality: map['locality'] as String?,
      subAdminArea: map['subAdminArea'] as String?,
      adminArea: map['adminArea'] as String?,
      country: map['country'] as String?,
    );
  }
}

/// بيرجع null لو مفيش نت أو الجهاز مش قادر يحدد المكان.
Future<GeocodedPlace?> reverseGeocode({
  required double latitude,
  required double longitude,
}) async {
  try {
    final result = await _channel.invokeMapMethod<dynamic, dynamic>(
      'reverseGeocode',
      <String, Object>{
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return GeocodedPlace.fromMap(result);
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
