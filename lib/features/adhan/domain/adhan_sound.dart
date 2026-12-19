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
      id: 'misr',
      title: 'أذان مصر',
      description: 'تسجيل مصري — 3:21',
      rawName: 'adhan_misr',
    ),
    AdhanSound(
      id: 'quds',
      title: 'أذان القدس',
      description: 'تسجيل مقدسي — 3:02',
      rawName: 'adhan_quds',
    ),
    AdhanSound(
      id: 'makki',
      title: 'الأذان المكي',
      description: 'تسجيل مكي — 3:25',
      rawName: 'adhan_makki',
    ),
  ];

  /// الصوت الافتراضي: أول صوت مدمج (أذان مصر).
  static AdhanSound get defaultSound => bundled.first;

  /// معرّفات الأصوات القديمة (من إصدارات سابقة) بتتحوّل للصوت الافتراضي،
  /// عشان إعدادات حد محدّثش التطبيق ما تبوظش.
  static const Map<String, String> _legacyIds = <String, String>{
    'adhan': 'misr',
    'beautiful': 'quds',
    'short': 'makki',
  };

  static const AdhanSound custom = AdhanSound(
    id: customId,
    title: 'ملف من جهازك',
    description: 'اختار ملف صوتي، والتطبيق بيحتفظ بنسخة منه.',
  );

  static AdhanSound byId(String id) {
    final resolved = _legacyIds[id] ?? id;
    for (final sound in bundled) {
      if (sound.id == resolved) return sound;
    }
    if (resolved == customId) return custom;
    return defaultSound;
  }
}
