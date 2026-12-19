import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('athkar/audio');

/// بيشغّل صوت مدمج في التطبيق من `res/raw` باسم المورد.
Future<bool> playRawSound(String rawName) async {
  try {
    final result = await _channel.invokeMethod<bool>('playRaw', <String, Object>{
      'name': rawName,
    });
    return result ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

/// بيشغّل ملف صوتي من مساحة التطبيق.
Future<bool> playSoundFile(String path) async {
  try {
    final result = await _channel.invokeMethod<bool>('playFile', <String, Object>{
      'path': path,
    });
    return result ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

Future<void> stopSound() async {
  try {
    await _channel.invokeMethod<bool>('stop');
  } on PlatformException {
    // مفيش صوت شغّال أصلًا.
  } on MissingPluginException {
    // مفيش قناة صوت (اختبار مثلًا).
  }
}

/// بيشغّل صوت مدمج ويرجّع لما يخلص أو يتوقف.
/// true لو خلص لوحده، false لو اتوقف أو فشل.
Future<bool> playRawSoundAndWait(String rawName) async {
  try {
    final result = await _channel.invokeMethod<bool>(
      'playRawAwait',
      <String, Object>{'name': rawName},
    );
    return result ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

/// هل فيه صوت مدمج بالاسم ده في `res/raw`؟ (مثال: pre_fajr)
Future<bool> hasRawSound(String rawName) async {
  try {
    final result = await _channel.invokeMethod<bool>('hasRaw', <String, Object>{
      'name': rawName,
    });
    return result ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

/// بيتنادى لما الصوت اللي شغّال يخلص لوحده (مش لما المستخدم يوقفه).
void setSoundCompletedHandler(void Function()? handler) {
  _channel.setMethodCallHandler(
    handler == null
        ? null
        : (call) async {
            if (call.method == 'onCompleted') handler();
            return null;
          },
  );
}

class PickedAudio {
  const PickedAudio({required this.path, required this.name});

  /// مسار النسخة المحفوظة جوه مساحة التطبيق.
  final String path;

  /// الاسم اللي المستخدم شافه في منتقي الملفات.
  final String name;
}

/// بيفتح منتقي ملفات الصوت ويحفظ نسخة من الملف المختار في مساحة التطبيق.
/// بيرجع null لو المستخدم لغى.
Future<PickedAudio?> pickAdhanAudio() async {
  try {
    final result = await _channel.invokeMapMethod<String, dynamic>('pickAudio');
    if (result == null) return null;
    final path = result['path'] as String?;
    if (path == null) return null;
    return PickedAudio(
      path: path,
      name: (result['name'] as String?) ?? 'ملف صوتي',
    );
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

/// الـ content URI اللي إشعارات النظام تقدر تقرا بيه الملف.
Future<String?> soundContentUri(String path) async {
  try {
    return await _channel.invokeMethod<String>('contentUri', <String, Object>{
      'path': path,
    });
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
