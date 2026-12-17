import 'package:flutter/services.dart';

/// الانحراف المغناطيسي (الفرق بين الشمال المغناطيسي والحقيقي) بالدرجات.
///
/// بنجيبه من `android.hardware.GeomagneticField` عن طريق قناة أصلية، لأنه
/// موديل WMM ومش موجود في Dart. لو القناة مش متاحة (اختبارات مثلًا) بنرجع صفر
/// وبنقول للمستخدم إن التصحيح مش متاح بدل ما نكدب عليه.
class DeclinationService {
  const DeclinationService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('athkar/geomagnetic');

  final MethodChannel _channel;

  Future<double> declination({
    required double latitude,
    required double longitude,
    double altitude = 0,
    DateTime? at,
  }) async {
    try {
      final value = await _channel.invokeMethod<double>('declination', {
        'latitude': latitude,
        'longitude': longitude,
        'altitude': altitude,
        'timestampMillis': (at ?? DateTime.now()).millisecondsSinceEpoch,
      });
      return value ?? 0;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }
}
