import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('athkar/system');

/// بيفتح شاشة إشعارات التطبيق في إعدادات النظام. بيرجع false لو الشاشة
/// مش متاحة على الجهاز.
Future<bool> openNotificationSettings() async {
  try {
    final result = await _channel.invokeMethod<bool>('openNotificationSettings');
    return result ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
