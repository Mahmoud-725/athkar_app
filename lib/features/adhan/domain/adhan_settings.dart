import '../../prayer/domain/prayer_models.dart';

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

/// إعدادات الأذان لكل الصلوات الخمس.
class AdhanSettings {
  const AdhanSettings({required this.alerts});

  final Map<PrayerSlot, PrayerAlert> alerts;

  static const List<PrayerSlot> prayers = <PrayerSlot>[
    PrayerSlot.fajr,
    PrayerSlot.dhuhr,
    PrayerSlot.asr,
    PrayerSlot.maghrib,
    PrayerSlot.isha,
  ];

  factory AdhanSettings.defaults() {
    return AdhanSettings(
      alerts: <PrayerSlot, PrayerAlert>{
        for (final slot in prayers)
          slot: const PrayerAlert(mode: AdhanMode.sound),
      },
    );
  }

  PrayerAlert alertFor(PrayerSlot slot) =>
      alerts[slot] ?? const PrayerAlert(mode: AdhanMode.off);

  AdhanSettings withAlert(PrayerSlot slot, PrayerAlert alert) {
    return AdhanSettings(
      alerts: <PrayerSlot, PrayerAlert>{...alerts, slot: alert},
    );
  }

  bool get anyEnabled =>
      alerts.values.any((alert) => alert.mode != AdhanMode.off);

  Map<String, dynamic> toJson() => <String, dynamic>{
    for (final entry in alerts.entries) entry.key.name: entry.value.toJson(),
  };

  factory AdhanSettings.fromJson(Map<String, dynamic> json) {
    final alerts = <PrayerSlot, PrayerAlert>{};
    for (final slot in prayers) {
      final raw = json[slot.name];
      alerts[slot] = raw is Map<String, dynamic>
          ? PrayerAlert.fromJson(raw)
          : const PrayerAlert(mode: AdhanMode.off);
    }
    return AdhanSettings(alerts: alerts);
  }
}
