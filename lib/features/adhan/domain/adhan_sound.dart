/// صوت أذان: إما تسجيل مدمج مع التطبيق، أو ملف اختاره المستخدم من جهازه.
class AdhanSound {
  const AdhanSound({
    required this.id,
    required this.title,
    required this.description,
    this.rawName,
  });

  /// معرّف ثابت بيتخزن في الإعدادات.
  final String id;

  final String title;

  /// سطر قصير بيوصف التسجيل (المصدر أو الطول).
  final String description;

  /// اسم المورد في `res/raw` للتسجيلات المدمجة.
  final String? rawName;

  /// معرّف الصوت المخصص (ملف من جهاز المستخدم).
  static const String customId = 'custom';

  bool get isCustom => id == customId;

  static const List<AdhanSound> bundled = <AdhanSound>[
    AdhanSound(
      id: 'adhan',
      title: 'أذان مختصر',
      description: 'تسجيل Aaqib Azeez — 1:27 — CC0',
      rawName: 'adhan',
    ),
    AdhanSound(
      id: 'beautiful',
      title: 'أذان كامل',
      description: 'تسجيل Adam-synagda — 2:34 — CC0',
      rawName: 'adhan_beautiful',
    ),
    AdhanSound(
      id: 'short',
      title: 'أذان قصير',
      description: 'تسجيل Aishatu98 — 0:42 — CC0',
      rawName: 'adhan_short',
    ),
  ];

  static const AdhanSound custom = AdhanSound(
    id: customId,
    title: 'ملف من جهازك',
    description: 'اختار ملف صوتي، والتطبيق بيحتفظ بنسخة منه.',
  );

  static AdhanSound byId(String id) {
    for (final sound in bundled) {
      if (sound.id == id) return sound;
    }
    return custom;
  }
}
