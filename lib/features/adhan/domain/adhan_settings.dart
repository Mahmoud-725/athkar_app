import '../../prayer/domain/prayer_models.dart';
import 'adhan_sound.dart';

/// وضع الإشعار لكل صلاة.
enum AdhanMode {
  /// أذان بصوت كامل.
  sound,

  /// إشعار صامت بس.
  silent,

  /// مفيش إشعار خالص.
  off,
}

extension AdhanModeText on AdhanMode {
  String get arabicTitle {
    switch (this) {
      case AdhanMode.sound:
        return 'أذان بصوت';
      case AdhanMode.silent:
        return 'إشعار صامت';
      case AdhanMode.off:
        return 'مقفول';
    }
  }
}

/// إعداد صلاة واحدة.
class PrayerAlert {
  const PrayerAlert({
    required this.mode,
    this.vibrate = true,
    this.preMinutes = 0,
  });

  final AdhanMode mode;
  final bool vibrate;

  /// تذكير قبل الأذان بكام دقيقة (0 = مفيش).
  final int preMinutes;

  PrayerAlert copyWith({AdhanMode? mode, bool? vibrate, int? preMinutes}) {
    return PrayerAlert(
      mode: mode ?? this.mode,
      vibrate: vibrate ?? this.vibrate,
      preMinutes: preMinutes ?? this.preMinutes,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'mode': mode.name,
    'vibrate': vibrate,
    'preMinutes': preMinutes,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerAlert &&
          other.mode == mode &&
          other.vibrate == vibrate &&
          other.preMinutes == preMinutes;

  @override
  int get hashCode => Object.hash(mode, vibrate, preMinutes);

  factory PrayerAlert.fromJson(Map<String, dynamic> json) {
    final modeName = json['mode'] as String? ?? AdhanMode.off.name;
    return PrayerAlert(
      mode: AdhanMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => AdhanMode.off,
      ),
      vibrate: (json['vibrate'] as bool?) ?? true,
      preMinutes: (json['preMinutes'] as int?) ?? 0,
    );
  }
}

/// إعدادات الأذان: مفتاح عام، إعداد افتراضي بيتطبق على أي صلاة لسه على
/// الافتراضي، و override اختياري لكل صلاة لوحدها.
class AdhanSettings {
  /// مفتاح التخزين في SharedPreferences (البوت بيقرا نفس المفتاح).
  static const String prefsKey = 'adhan.settings';

  const AdhanSettings({
    required this.masterEnabled,
    required this.defaults,
    required this.overrides,
    this.soundId = 'misr',
    this.customSoundPath,
    this.customSoundName,
  });

  /// المفتاح العام. لو مقفول مفيش أي أذان بيتجدول.
  final bool masterEnabled;

  /// الإعداد الافتراضي العام (صوت/صامت، اهتزاز، تذكير قبل الأذان).
  final PrayerAlert defaults;

  /// الصلوات اللي ليها إعداد مختلف عن الافتراضي.
  final Map<PrayerSlot, PrayerAlert> overrides;

  /// الصوت المختار: معرّف من [AdhanSound.bundled] أو [AdhanSound.customId].
  final String soundId;

  /// مسار نسخة الملف المخصص جوه مساحة التطبيق.
  final String? customSoundPath;

  /// الاسم اللي المستخدم شافه للملف المخصص.
  final String? customSoundName;


  static const List<PrayerSlot> prayers = <PrayerSlot>[
    PrayerSlot.fajr,
    PrayerSlot.dhuhr,
    PrayerSlot.asr,
    PrayerSlot.maghrib,
    PrayerSlot.isha,
  ];

  factory AdhanSettings.defaults() {
    return const AdhanSettings(
      masterEnabled: false,
      defaults: PrayerAlert(mode: AdhanMode.sound),
      overrides: <PrayerSlot, PrayerAlert>{},
    );
  }

  AdhanSound get sound => AdhanSound.byId(soundId);

  /// هل الصوت المختار جاهز فعلًا (الملف المخصص موجود)؟
  bool get hasUsableSound =>
      !sound.isCustom || (customSoundPath?.isNotEmpty ?? false);

  /// الإعداد الفعلي لأي صلاة: الـ override لو موجود، وإلا الافتراضي.
  PrayerAlert alertFor(PrayerSlot slot) => overrides[slot] ?? defaults;

  bool isCustomized(PrayerSlot slot) => overrides.containsKey(slot);

  bool get hasOverrides => overrides.isNotEmpty;

  AdhanSettings copyWith({
    bool? masterEnabled,
    PrayerAlert? defaults,
    Map<PrayerSlot, PrayerAlert>? overrides,
    String? soundId,
    String? customSoundPath,
    String? customSoundName,
    bool clearCustomSound = false,
  }) {
    return AdhanSettings(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      defaults: defaults ?? this.defaults,
      overrides: overrides ?? this.overrides,
      soundId: soundId ?? this.soundId,
      customSoundPath: clearCustomSound
          ? null
          : (customSoundPath ?? this.customSoundPath),
      customSoundName: clearCustomSound
          ? null
          : (customSoundName ?? this.customSoundName),
    );
  }

  /// اختيار تسجيل مدمج.
  AdhanSettings withBundledSound(String id) => copyWith(soundId: id);

  /// اختيار ملف من جهاز المستخدم (نسخة محفوظة في مساحة التطبيق).
  AdhanSettings withCustomSound({
    required String path,
    required String name,
  }) => copyWith(
    soundId: AdhanSound.customId,
    customSoundPath: path,
    customSoundName: name,
  );

  AdhanSettings withMaster(bool value) => copyWith(masterEnabled: value);

  /// تغيير الافتراضي العام. الصلوات اللي كانت على الافتراضي القديم بقت
  /// على الافتراضي الجديد، والـ overrides زي ما هي.
  AdhanSettings withDefaults(PrayerAlert value) {
    final next = <PrayerSlot, PrayerAlert>{};
    for (final entry in overrides.entries) {
      // الـ override اللي بقى مساوي للافتراضي الجديد بيتشال.
      if (entry.value != value) next[entry.key] = entry.value;
    }
    return copyWith(defaults: value, overrides: next);
  }

  /// override لصلاة واحدة. لو بقى زي الافتراضي بالظبط بيتشال عشان
  /// يفضل متابع الافتراضي.
  AdhanSettings withOverride(PrayerSlot slot, PrayerAlert alert) {
    final next = <PrayerSlot, PrayerAlert>{...overrides};
    if (alert == defaults) {
      next.remove(slot);
    } else {
      next[slot] = alert;
    }
    return copyWith(overrides: next);
  }

  AdhanSettings withoutOverride(PrayerSlot slot) {
    final next = <PrayerSlot, PrayerAlert>{...overrides}..remove(slot);
    return copyWith(overrides: next);
  }

  /// في حاجة محتاجة جدولة فعلًا؟
  bool get anyEnabled =>
      masterEnabled &&
      prayers.any((slot) => alertFor(slot).mode != AdhanMode.off);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'master': masterEnabled,
    'defaults': defaults.toJson(),
    'overrides': <String, dynamic>{
      for (final entry in overrides.entries) entry.key.name: entry.value.toJson(),
    },
    'soundId': soundId,
    'customSoundPath': customSoundPath,
    'customSoundName': customSoundName,
  };

  /// بيقرا الشكل الجديد، وبيقرا كمان الشكل القديم (خريطة صلاة -> إعداد)
  /// اللي كان محفوظ قبل ما المفتاح العام يتضاف.
  factory AdhanSettings.fromJson(Map<String, dynamic> json) {
    final rawDefaults = json['defaults'];
    final rawOverrides = json['overrides'];

    if (rawDefaults is Map<String, dynamic> && rawOverrides is Map) {
      final overrides = <PrayerSlot, PrayerAlert>{};
      for (final slot in prayers) {
        final raw = rawOverrides[slot.name];
        if (raw is Map<String, dynamic>) {
          overrides[slot] = PrayerAlert.fromJson(raw);
        }
      }
      return AdhanSettings(
        masterEnabled: (json['master'] as bool?) ?? false,
        defaults: PrayerAlert.fromJson(rawDefaults),
        overrides: overrides,
        soundId: (json['soundId'] as String?) ?? 'misr',
        customSoundPath: json['customSoundPath'] as String?,
        customSoundName: json['customSoundName'] as String?,
      );
    }

    // الشكل القديم: كل صلاة كان ليها إعداد صريح.
    final legacy = <PrayerSlot, PrayerAlert>{};
    for (final slot in prayers) {
      final raw = json[slot.name];
      if (raw is Map<String, dynamic>) {
        legacy[slot] = PrayerAlert.fromJson(raw);
      }
    }
    final enabled = legacy.values.where((a) => a.mode != AdhanMode.off);
    final defaults = enabled.isEmpty
        ? const PrayerAlert(mode: AdhanMode.sound)
        : enabled.first;
    return AdhanSettings(
      masterEnabled: enabled.isNotEmpty,
      defaults: defaults,
      overrides: <PrayerSlot, PrayerAlert>{
        for (final entry in legacy.entries)
          if (entry.value != defaults) entry.key: entry.value,
      },
    );
  }
}
