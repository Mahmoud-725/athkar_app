/// إجمالي صفحات المصحف.
const int kTotalMushafPages = 604;

/// نوع الخطة: تقدّم حر (هدف يومي من غير تاريخ) أو خطة بموعد (تاريخ نهاية).
enum PlanMode { free, deadline }

/// خطة الحفظ. الوحدة الأساسية صفحة، وأي وحدة أكبر (نصف جزء = 10 صفحات)
/// بتتحسب من الصفحات.
class MemorizationPlan {
  const MemorizationPlan({
    this.mode = PlanMode.free,
    this.startPage = 1,
    this.endPage = kTotalMushafPages,
    this.currentPage = 0,
    this.dailyTarget = 1,
    this.targetDate,
  });

  final PlanMode mode;

  /// آخر صفحة في الخطة (بتتحدد في وضع الموعد).
  final int endPage;

  /// أول صفحة في الخطة.
  final int startPage;

  /// آخر صفحة اتحفظت (0 معناها لسه ما بدأش).
  final int currentPage;

  /// هدف يومي بالصفحات.
  final int dailyTarget;

  /// تاريخ الختمة (اختياري).
  final DateTime? targetDate;

  int get pagesMemorized =>
      currentPage < startPage ? 0 : currentPage - startPage + 1;

  int get pagesRemaining =>
      currentPage < startPage ? endPage - startPage + 1 : endPage - currentPage;

  double get ratio => (pagesMemorized / kTotalMushafPages).clamp(0, 1);

  bool get started => currentPage >= startPage;

  int? get daysToFinish {
    final remaining = pagesRemaining;
    if (dailyTarget <= 0) return null;
    return (remaining / dailyTarget).ceil();
  }

  /// عدد الأيام من النهاردة لتاريخ النهاية.
  int? get daysUntilTarget {
    final target = targetDate;
    if (target == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(target.year, target.month, target.day);
    final days = end.difference(today).inDays + 1;
    return days < 1 ? 1 : days;
  }

  /// الهدف اليومي المطلوب للوفاء بتاريخ النهاية (لو الخطة بموعد).
  int? get requiredDailyTarget {
    final days = daysUntilTarget;
    if (mode != PlanMode.deadline || days == null) return null;
    return (pagesRemaining / days).ceil().clamp(1, 604);
  }

  MemorizationPlan copyWith({
    PlanMode? mode,
    int? startPage,
    int? endPage,
    int? currentPage,
    int? dailyTarget,
    DateTime? targetDate,
    bool clearTargetDate = false,
  }) {
    return MemorizationPlan(
      mode: mode ?? this.mode,
      startPage: startPage ?? this.startPage,
      endPage: endPage ?? this.endPage,
      currentPage: currentPage ?? this.currentPage,
      dailyTarget: dailyTarget ?? this.dailyTarget,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'mode': mode.name,
    'endPage': endPage,
    'startPage': startPage,
    'currentPage': currentPage,
    'dailyTarget': dailyTarget,
    'targetDate': targetDate?.toIso8601String(),
  };

  factory MemorizationPlan.fromJson(Map<String, dynamic> json) {
    final target = json['targetDate'] as String?;
    final modeName = json['mode'] as String? ?? PlanMode.free.name;
    return MemorizationPlan(
      mode: modeName == PlanMode.deadline.name
          ? PlanMode.deadline
          : PlanMode.free,
      endPage: (json['endPage'] as int?) ?? kTotalMushafPages,
      startPage: (json['startPage'] as int?) ?? 1,
      currentPage: (json['currentPage'] as int?) ?? 0,
      dailyTarget: (json['dailyTarget'] as int?) ?? 1,
      targetDate: target == null ? null : DateTime.tryParse(target),
    );
  }
}

/// يوم واحد في السجل: كام صفحة اتحفظت.
class MemorizationDay {
  const MemorizationDay({required this.date, required this.pages});

  final DateTime date;
  final int pages;

  String get key =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// حالة الحفظ كاملة: الخطة + سجل الأيام.
class MemorizationState {
  const MemorizationState({required this.plan, required this.log});

  final MemorizationPlan plan;

  /// تاريخ (يوم) -> عدد الصفحات. المفتاح yyyy-mm-dd.
  final Map<String, int> log;

  int pagesOn(DateTime day) => log[_key(day)] ?? 0;

  int get todayPages => todayPagesAt(DateTime.now());

  /// صفحات [day] نفسها. اللي بيعرض بيمرّر اليوم اللي بيتابعه من
  /// `todayProvider` بدل ما يعتمد على الساعة وقت البناء.
  int todayPagesAt(DateTime day) => pagesOn(day);

  int get streakDays => streakDaysAt(DateTime.now());

  /// عدد الأيام المتتابعة اللي فيها حفظ، محسوب من [today] ورايح لورا.
  int streakDaysAt(DateTime today) {
    var streak = 0;
    var day = today;
    while (true) {
      if ((log[_key(day)] ?? 0) > 0) {
        streak++;
        day = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  /// الصفحات اللي اتحفظت في آخر [days] يوم (للمراجعة).
  List<int> recentPages(int days) => recentPagesAt(days, DateTime.now());

  List<int> recentPagesAt(int days, DateTime today) {
    final result = <int>[];
    for (var i = 0; i < days; i++) {
      final day = today.subtract(Duration(days: i));
      final count = log[_key(day)] ?? 0;
      for (var p = 0; p < count; p++) {
        final page = plan.currentPage - result.length - p;
        if (page >= plan.startPage) result.add(page);
      }
    }
    result.sort();
    return result;
  }

  /// مفتاح يوم في السجل بصيغة yyyy-mm-dd.
  static String keyFor(DateTime day) => _key(day);

  static String _key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
