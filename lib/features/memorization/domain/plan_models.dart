import 'quran_index.dart';

/// وحدة الورد اليومي: نفس وحدات رفيق ومفاتيحها في التخزين.
///
/// الوحدة **اسم للعرض بس**. الوتيرة دايمًا ربع في اليوم (زي walkPieces في رفيق)،
/// والوحدة بتغيّر اللابل اللي بيتعرض ومفتاح الكاش، ما عدا «مخصص» اللي بيقسّم
/// النطاق على المدة بالعدل.
enum PlanUnit {
  q1,
  q2,
  q4,
  q8,
  pg,
  cst;

  static PlanUnit fromKey(String? key) {
    for (final unit in PlanUnit.values) {
      if (unit.name == key) return unit;
    }
    return PlanUnit.q1;
  }

  String get storageKey => name;

  /// عدد الأرباع في الوحدة (صفر لصفحة/مخصص).
  int get rubStep {
    switch (this) {
      case PlanUnit.q1:
        return 1;
      case PlanUnit.q2:
        return 2;
      case PlanUnit.q4:
        return 4;
      case PlanUnit.q8:
        return 8;
      case PlanUnit.pg:
      case PlanUnit.cst:
        return 0;
    }
  }

  /// الاسم اللي بيتعرض في الخطة والملخص (PZUN.n في رفيق).
  String get title {
    switch (this) {
      case PlanUnit.q1:
        return 'ربع';
      case PlanUnit.q2:
        return 'نص حزب';
      case PlanUnit.q4:
        return 'حزب';
      case PlanUnit.q8:
        return 'جزء';
      case PlanUnit.pg:
        return 'صفحة';
      case PlanUnit.cst:
        return 'مخصص أسبوعي';
    }
  }

  /// الاسم جوه قايمة الاختيار في شاشة الإعداد.
  String get optionTitle {
    switch (this) {
      case PlanUnit.q1:
        return 'ربع';
      case PlanUnit.q2:
        return 'نص حزب (ربعين)';
      case PlanUnit.q4:
        return 'حزب (٤ أرباع)';
      case PlanUnit.q8:
        return 'جزء (٨ أرباع)';
      case PlanUnit.pg:
        return 'صفحة';
      case PlanUnit.cst:
        return 'مخصص';
    }
  }
}

/// اتجاه الحفظ.
enum PlanDirection {
  asc,
  desc;

  static PlanDirection fromKey(String? key) =>
      key == 'desc' ? PlanDirection.desc : PlanDirection.asc;

  String get storageKey => name;
}

/// تصرّف الأيام الفايتة (PP.miss في رفيق).
enum MissedPolicy {
  /// الخطة تستمر كما هي.
  cont,

  /// يتأجل الورد والمواعيد تتحرك.
  post;

  static MissedPolicy fromKey(String? key) =>
      key == 'post' ? MissedPolicy.post : MissedPolicy.cont;

  String get storageKey => name;

  String get optionTitle =>
      this == MissedPolicy.cont ? 'الخطة تستمر كما هي' : 'يتأجل الورد والمواعيد تتحرك';
}

/// تذكير يومي واحد (a/b/c في رفيق).
class PlanReminder {
  const PlanReminder({this.enabled = true, this.hour = 6, this.minute = 0});

  final bool enabled;
  final int hour;
  final int minute;

  PlanReminder copyWith({bool? enabled, int? hour, int? minute}) => PlanReminder(
    enabled: enabled ?? this.enabled,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'on': enabled,
    'h': hour,
    'm': minute,
  };

  static PlanReminder fromJson(Map<String, dynamic>? json, PlanReminder fallback) {
    if (json == null) return fallback;
    return PlanReminder(
      enabled: json['on'] == true,
      hour: (json['h'] as num?)?.toInt() ?? fallback.hour,
      minute: (json['m'] as num?)?.toInt() ?? fallback.minute,
    );
  }
}

/// خطة الحفظ بنفس حقول رفيق ونفس مفاتيح التخزين.
class MemorizationPlan {
  const MemorizationPlan({
    this.active = false,
    this.version = schemaVersion,
    this.payloadVersion = 2,
    this.edition = MushafEdition.madinah,
    this.direction = PlanDirection.asc,
    this.reviewDirection = PlanDirection.asc,
    this.unit = PlanUnit.q1,
    this.startVerse = 0,
    this.endVerse = 0,
    this.days = 30,
    this.startDate,
    this.missedPolicy = MissedPolicy.cont,
    this.reminders = defaultReminders,
    this.reviewEnabled = false,
    this.reviewStartVerse = 0,
    this.reviewEndVerse = 0,
    this.dayOff = 0,
    this.missedAsked = false,
  });

  static const int schemaVersion = 3;

  /// الافتراضيات اللي رفيق بيفتح بيها شاشة الإعداد.
  static const List<PlanReminder> defaultReminders = <PlanReminder>[
    PlanReminder(hour: 6),
    PlanReminder(hour: 13),
    PlanReminder(hour: 20),
  ];

  /// الخطة شغالة (on).
  final bool active;

  /// إصدار المخطّط (v).
  final int version;

  /// إصدار شكل الخطة (pv).
  final int payloadVersion;

  final MushafEdition edition;

  /// اتجاه الحفظ (dir).
  final PlanDirection direction;

  /// اتجاه المراجعة (rdir).
  final PlanDirection reviewDirection;

  /// الوحدة (اسم للعرض).
  final PlanUnit unit;

  /// أول آية في الخطة (nv0)، 0-based.
  final int startVerse;

  /// آخر آية في الخطة (nv1)، بتتحسب من البداية + المدة.
  final int endVerse;

  /// مدة الخطة بالأيام.
  final int days;

  /// تاريخ بداية الخطة yyyy-mm-dd.
  final String? startDate;

  /// تصرّف الأيام الفايتة (miss).
  final MissedPolicy missedPolicy;

  /// 3 تذكيرات: a / b / c.
  final List<PlanReminder> reminders;

  /// المراجعة اليومية مفعّلة (rv).
  final bool reviewEnabled;
  final int reviewStartVerse;
  final int reviewEndVerse;

  /// إزاحة أيام اتعدّت قبل التعديل (dayOff).
  final int dayOff;

  /// اتسأل عن الأيام الفايتة (missAsked).
  final bool missedAsked;

  bool get hasReview => reviewEnabled;

  MemorizationPlan copyWith({
    bool? active,
    int? version,
    int? payloadVersion,
    MushafEdition? edition,
    PlanDirection? direction,
    PlanDirection? reviewDirection,
    PlanUnit? unit,
    int? startVerse,
    int? endVerse,
    int? days,
    String? startDate,
    MissedPolicy? missedPolicy,
    List<PlanReminder>? reminders,
    bool? reviewEnabled,
    int? reviewStartVerse,
    int? reviewEndVerse,
    int? dayOff,
    bool? missedAsked,
  }) => MemorizationPlan(
    active: active ?? this.active,
    version: version ?? this.version,
    payloadVersion: payloadVersion ?? this.payloadVersion,
    edition: edition ?? this.edition,
    direction: direction ?? this.direction,
    reviewDirection: reviewDirection ?? this.reviewDirection,
    unit: unit ?? this.unit,
    startVerse: startVerse ?? this.startVerse,
    endVerse: endVerse ?? this.endVerse,
    days: days ?? this.days,
    startDate: startDate ?? this.startDate,
    missedPolicy: missedPolicy ?? this.missedPolicy,
    reminders: reminders ?? this.reminders,
    reviewEnabled: reviewEnabled ?? this.reviewEnabled,
    reviewStartVerse: reviewStartVerse ?? this.reviewStartVerse,
    reviewEndVerse: reviewEndVerse ?? this.reviewEndVerse,
    dayOff: dayOff ?? this.dayOff,
    missedAsked: missedAsked ?? this.missedAsked,
  );

  /// نفس شكل JSON بتاع رفيق، والسجل جواه زي PP.log.
  Map<String, dynamic> toJson({Map<String, DayLog>? log}) => <String, dynamic>{
    'on': active,
    'v': version,
    'pv': payloadVersion,
    'mush': edition.storageKey,
    'dir': direction.storageKey,
    'rdir': reviewDirection.storageKey,
    'unit': unit.storageKey,
    'nv0': startVerse,
    'nv1': endVerse,
    'days': days,
    'startDate': startDate,
    'miss': missedPolicy.storageKey,
    'rem': <String, dynamic>{
      for (var i = 0; i < reminders.length && i < 3; i++)
        _reminderKeys[i]: reminders[i].toJson(),
    },
    'rv': reviewEnabled ? 1 : 0,
    'rv0': reviewStartVerse,
    'rv1': reviewEndVerse,
    'dayOff': dayOff,
    'missAsked': missedAsked,
    if (log != null)
      'log': <String, dynamic>{
        for (final entry in log.entries) entry.key: entry.value.toJson(),
      },
  };

  static const List<String> _reminderKeys = <String>['a', 'b', 'c'];

  static MemorizationPlan fromJson(Map<String, dynamic> json) {
    final remJson = json['rem'] as Map<String, dynamic>?;
    final reminders = <PlanReminder>[];
    for (var i = 0; i < 3; i++) {
      reminders.add(
        PlanReminder.fromJson(
          remJson?[_reminderKeys[i]] as Map<String, dynamic>?,
          defaultReminders[i],
        ),
      );
    }
    return MemorizationPlan(
      active: json['on'] == true,
      version: (json['v'] as num?)?.toInt() ?? schemaVersion,
      payloadVersion: (json['pv'] as num?)?.toInt() ?? 2,
      edition: MushafEdition.fromKey(json['mush'] as String?),
      direction: PlanDirection.fromKey(json['dir'] as String?),
      reviewDirection: PlanDirection.fromKey(json['rdir'] as String?),
      unit: PlanUnit.fromKey(json['unit'] as String?),
      startVerse: (json['nv0'] as num?)?.toInt() ?? 0,
      endVerse: (json['nv1'] as num?)?.toInt() ?? 0,
      days: (json['days'] as num?)?.toInt() ?? 30,
      startDate: json['startDate'] as String?,
      missedPolicy: MissedPolicy.fromKey(json['miss'] as String?),
      reminders: reminders,
      reviewEnabled: json['rv'] == 1 || json['rv'] == true,
      reviewStartVerse: (json['rv0'] as num?)?.toInt() ?? 0,
      reviewEndVerse: (json['rv1'] as num?)?.toInt() ?? 0,
      dayOff: (json['dayOff'] as num?)?.toInt() ?? 0,
      missedAsked: json['missAsked'] == true,
    );
  }

  /// سجل الأيام اللي جوه الخطة المحفوظة.
  static Map<String, DayLog> logFromJson(Map<String, dynamic> json) {
    final out = <String, DayLog>{};
    final raw = json['log'];
    if (raw is Map<String, dynamic>) {
      raw.forEach((key, value) {
        if (value is Map<String, dynamic>) out[key] = DayLog.fromJson(value);
      });
    }
    return out;
  }
}

/// سجل يوم واحد: bitmask زي رفيق (1 = الورد، 2 = المراجعة).
class DayLog {
  const DayLog({
    this.bits = 0,
    this.verseStart = 0,
    this.verseEnd = 0,
    this.reviewRequired = false,
  });

  static const int memorizedBit = 1;
  static const int reviewedBit = 2;

  final int bits;
  final int verseStart;
  final int verseEnd;

  /// اليوم ده له مراجعة (nr في رفيق).
  final bool reviewRequired;

  bool get memorizedDone => bits & memorizedBit != 0;
  bool get reviewDone => bits & reviewedBit != 0;

  bool get complete => memorizedDone && (!reviewRequired || reviewDone);

  DayLog toggle(int bit) => DayLog(
    bits: bits ^ bit,
    verseStart: verseStart,
    verseEnd: verseEnd,
    reviewRequired: reviewRequired,
  );

  DayLog copyWith({
    int? bits,
    int? verseStart,
    int? verseEnd,
    bool? reviewRequired,
  }) => DayLog(
    bits: bits ?? this.bits,
    verseStart: verseStart ?? this.verseStart,
    verseEnd: verseEnd ?? this.verseEnd,
    reviewRequired: reviewRequired ?? this.reviewRequired,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'b': bits,
    'vs': verseStart,
    've': verseEnd,
    'nr': reviewRequired ? 1 : 0,
  };

  static DayLog fromJson(Map<String, dynamic> json) => DayLog(
    bits: (json['b'] as num?)?.toInt() ?? 0,
    verseStart: (json['vs'] as num?)?.toInt() ?? 0,
    verseEnd: (json['ve'] as num?)?.toInt() ?? 0,
    reviewRequired: json['nr'] == 1 || json['nr'] == true,
  );
}

/// خطة قديمة في الأرشيف (azplans1، آخر 20).
class ArchivedPlan {
  const ArchivedPlan({
    required this.date,
    required this.done,
    required this.total,
    required this.plan,
  });

  final String date;
  final int done;
  final int total;
  final MemorizationPlan plan;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'P': plan.toJson(),
    'at': date,
    'done': done,
    'total': total,
  };

  static ArchivedPlan fromJson(Map<String, dynamic> json) => ArchivedPlan(
    date: json['at'] as String? ?? '',
    done: (json['done'] as num?)?.toInt() ?? 0,
    total: (json['total'] as num?)?.toInt() ?? 0,
    plan: MemorizationPlan.fromJson(
      (json['P'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    ),
  );
}

/// حالة القسم: الخطة + سجل الأيام + الأرشيف.
class MemorizationState {
  const MemorizationState({
    this.plan = const MemorizationPlan(),
    this.log = const <String, DayLog>{},
    this.archive = const <ArchivedPlan>[],
  });

  final MemorizationPlan plan;
  final Map<String, DayLog> log;
  final List<ArchivedPlan> archive;

  MemorizationState copyWith({
    MemorizationPlan? plan,
    Map<String, DayLog>? log,
    List<ArchivedPlan>? archive,
  }) => MemorizationState(
    plan: plan ?? this.plan,
    log: log ?? this.log,
    archive: archive ?? this.archive,
  );
}
