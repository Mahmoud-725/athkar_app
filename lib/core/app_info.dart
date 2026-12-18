/// معلومات التطبيق ومصادر البيانات. الإصدار بيتحدّث مع كل خطوة
/// (نفس رقم version في pubspec.yaml).
const String kAppName = 'أذكار';
const String kAppVersion = '1.0.0';
const String kAppBuild = '2006';

class DataSource {
  const DataSource({
    required this.title,
    required this.description,
    required this.license,
    required this.url,
  });

  final String title;
  final String description;
  final String license;
  final String url;
}

const List<DataSource> kDataSources = <DataSource>[
  DataSource(
    title: 'نصوص الأذكار',
    description:
        'من كتاب حصن المسلم للشيخ سعيد بن علي بن وهف القحطاني، منقولة من ملف '
        'JSON مكتوب بخط اليد من الكتاب المطبوع ومُدقَّق.',
    license: 'MIT License — © 2021 Abdellah SELLAM',
    url: 'https://github.com/asellam/HisnElMuslim',
  ),
  DataSource(
    title: 'صوت الأذان',
    description:
        'تسجيل الأذان بصوت Aaqib Azeez، من Wikimedia Commons.',
    license: 'CC0 1.0 (Public Domain Dedication)',
    url: 'https://commons.wikimedia.org/wiki/File:The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3',
  ),
  DataSource(
    title: 'حساب مواقيت الصلاة والقبلة',
    description:
        'مكتبة adhan مفتوحة المصدر (Dart)، على إحداثيات الجهاز، '
        'والانحراف المغناطيسي من حساسات الجهاز.',
    license: 'MIT License',
    url: 'https://pub.dev/packages/adhan',
  ),
  DataSource(
    title: 'الخطوط',
    description: 'Cairo للواجهة و Amiri لنصوص الأذكار.',
    license: 'SIL Open Font License 1.1',
    url: 'https://fonts.google.com',
  ),
];
