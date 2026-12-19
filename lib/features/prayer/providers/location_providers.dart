import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/system/location_geocoder.dart';
import '../domain/location_models.dart';

/// حالة إذن الموقع زي ما المستخدم شايفها.
enum LocationPermissionState {
  /// مسموح.
  granted,

  /// مرفوض مؤقتًا (نقدر نطلب تاني).
  denied,

  /// مرفوض نهائيًا (لازم إعدادات النظام).
  deniedForever,

  /// خدمة الموقع نفسها مقفولة من النظام.
  serviceDisabled,
}

/// قائمة المدن المدمجة للاختيار اليدوي.
final cityListProvider = FutureProvider<List<CityOption>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/cities.json');
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return <CityOption>[
    for (final item in json['cities'] as List<dynamic>)
      CityOption.fromJson(item as Map<String, dynamic>),
  ];
});

/// مكان الحساب: الجهاز، أو آخر موقع معروف، أو مدينة يدوية، أو القاهرة.
class AppLocationNotifier extends Notifier<AsyncValue<AppLocation>> {
  static const String _manualKey = 'location.manualCity';
  static const String _lastKnownKey = 'location.lastKnown';

  LocationPermissionState permission = LocationPermissionState.denied;

  @override
  AsyncValue<AppLocation> build() {
    _init();
    return const AsyncValue<AppLocation>.loading();
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // مدينة يدوية مثبّتة بتاخد الأولوية دايمًا.
      final manualRaw = prefs.getString(_manualKey);
      if (manualRaw != null) {
        final city = CityOption.fromJson(
          jsonDecode(manualRaw) as Map<String, dynamic>,
        );
        state = AsyncValue<AppLocation>.data(city.toLocation());
        await _refreshPermissionState();
        return;
      }

      await _refreshPermissionState();

      if (permission == LocationPermissionState.granted) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          final location = await _fromPosition(last, LocationSource.lastKnown);
          state = AsyncValue<AppLocation>.data(location);
          // بنحفظه عشان إعادة الجدولة بعد الريستارت أو التحديث تلاقي مكان.
          await _saveLastKnown(location);
        } else {
          // مفيش آخر موقع معروف: بنحط الاحتياطي على طول بدل ما نسيب
          // الحالة «بتحمّل» للأبد لو قراءة الجهاز فشلت (مكان مقفول،
          // مفيش إشارة، أو timeout). القراءة الأدق بتيجي بعدين وتغيّره.
          state = AsyncValue<AppLocation>.data(await _fallbackLocation(prefs));
        }
        // قراءة أدق في الخلفية بعد أول عرض.
        unawaited(_readDevicePosition());
        return;
      }

      // الإذن مش ممنوح: آخر موقع معروف محفوظ، وإلا القاهرة.
      state = AsyncValue<AppLocation>.data(await _fallbackLocation(prefs));
    } catch (_) {
      state = const AsyncValue<AppLocation>.data(AppLocation.cairoFallback);
    }
  }

  /// آخر موقع محفوظ، وإلا القاهرة. عمرها ما بترجع null.
  Future<AppLocation> _fallbackLocation(SharedPreferences prefs) async {
    final savedRaw = prefs.getString(_lastKnownKey);
    if (savedRaw != null) {
      try {
        final saved = AppLocation.fromJson(
          jsonDecode(savedRaw) as Map<String, dynamic>,
        );
        if (saved != null) {
          return saved.copyWith(source: LocationSource.lastKnown);
        }
      } catch (_) {
        // المحفوظ تالف: بنكمل بالاحتياطي.
      }
    }
    return AppLocation.cairoFallback;
  }

  Future<void> _saveLastKnown(AppLocation location) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastKnownKey, jsonEncode(location.toJson()));
    } catch (_) {
      // مش مشكلة: الجلسة الحالية شغالة، وإعادة الجدولة هتحسب من جديد.
    }
  }

  Future<void> _refreshPermissionState() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        permission = LocationPermissionState.serviceDisabled;
        return;
      }
      final p = await Geolocator.checkPermission();
      permission = switch (p) {
        LocationPermission.always ||
        LocationPermission.whileInUse => LocationPermissionState.granted,
        LocationPermission.deniedForever =>
          LocationPermissionState.deniedForever,
        _ => LocationPermissionState.denied,
      };
    } catch (_) {
      permission = LocationPermissionState.denied;
    }
  }

  Future<AppLocation> _fromPosition(
    Position position,
    LocationSource source,
  ) async {
    final place = await reverseGeocode(
      latitude: position.latitude,
      longitude: position.longitude,
    );
    return AppLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      source: source,
      label: place?.label,
    );
  }

  /// بيقرا الموقع الحالي من الجهاز ويحدّث الحالة.
  Future<void> _readDevicePosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final location = await _fromPosition(position, LocationSource.device);
      state = AsyncValue<AppLocation>.data(location);
      await _saveLastKnown(location);
    } catch (_) {
      // فشل قراءة الموقع مش بيوقف التطبيق؛ بيفضل آخر مكان معروف. ولو مفيش
      // أي مكان محسوب لحد الآن، بنحط الاحتياطي عشان الواجهة ما تفضلش معلّقة.
      if (!state.hasValue) {
        try {
          final prefs = await SharedPreferences.getInstance();
          state = AsyncValue<AppLocation>.data(await _fallbackLocation(prefs));
        } catch (_) {
          state = const AsyncValue<AppLocation>.data(AppLocation.cairoFallback);
        }
      }
    }
  }

  /// «استخدم موقعي»: بيطلب الإذن لو محتاج، وبعدها بيقرا الموقع.
  /// بيرجع false لو الإذن اترفض.
  Future<bool> useDeviceLocation() async {
    await _refreshPermissionState();
    if (permission == LocationPermissionState.serviceDisabled) return false;

    if (permission != LocationPermissionState.granted) {
      final p = await Geolocator.requestPermission();
      permission = switch (p) {
        LocationPermission.always ||
        LocationPermission.whileInUse => LocationPermissionState.granted,
        LocationPermission.deniedForever =>
          LocationPermissionState.deniedForever,
        _ => LocationPermissionState.denied,
      };
      if (permission != LocationPermissionState.granted) {
        await _refreshPermissionState();
        return false;
      }
    }

    // مسح المدينة اليدوية عشان الجهاز ياخد الأولوية.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_manualKey);
    await _readDevicePosition();
    return true;
  }

  /// تثبيت مدينة يدوية (احتياطي أو اختيار).
  Future<void> setManualCity(CityOption city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_manualKey, jsonEncode(city.toJson()));
    state = AsyncValue<AppLocation>.data(city.toLocation());
  }

  /// إلغاء المدينة اليدوية والرجوع لموقع الجهاز/الاحتياطي.
  Future<void> clearManualCity() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_manualKey);
    state = const AsyncValue<AppLocation>.loading();
    await _init();
  }

  /// فتح إعدادات النظام (لما الإذن مرفوض نهائيًا أو خدمة الموقع مقفولة).
  Future<void> openSystemLocationSettings() =>
      Geolocator.openLocationSettings();
}

final appLocationProvider =
    NotifierProvider<AppLocationNotifier, AsyncValue<AppLocation>>(
      AppLocationNotifier.new,
    );
