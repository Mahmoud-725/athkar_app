import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:athkar_app/features/prayer/domain/location_models.dart';
import 'package:athkar_app/features/prayer/providers/location_providers.dart';

/// نسخة ثابتة من مزوّد الموقع للاختبارات: بترجّع مكان جاهز فورًا
/// بدون لمس SharedPreferences أو Geolocator.
class FakeAppLocationNotifier extends AppLocationNotifier {
  FakeAppLocationNotifier({
    this.label = 'القاهرة',
    this.latitude = 30.0444,
    this.longitude = 31.2357,
    this.fallback = false,
    this.permissionState = LocationPermissionState.granted,
  });

  final String? label;
  final double latitude;
  final double longitude;
  final bool fallback;
  final LocationPermissionState permissionState;

  @override
  AsyncValue<AppLocation> build() {
    // الحقل ده من الأب (بيتقرأ في شاشة الإعدادات).
    permission = permissionState;
    return AsyncValue<AppLocation>.data(
      AppLocation(
        latitude: latitude,
        longitude: longitude,
        source: fallback ? LocationSource.fallback : LocationSource.device,
        label: label,
      ),
    );
  }
}
