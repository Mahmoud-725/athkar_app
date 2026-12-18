/// معلومات التطبيق ومصادر البيانات.
///
/// الإصدار ورقم البناء بيتقروا وقت التشغيل من الحزمة نفسها
/// (`packageInfoProvider`)، مش مكتوبين باليد هنا.
const String kAppName = 'أذكار';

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
    title: 'أصوات الأذان',
    description:
        'تلات تسجيلات أذان من Wikimedia Commons: Aaqib Azeez (رافع: Atcovi)، '
        'Adam-synagda، وAishatu98. التسجيلات من مصادر حرة، والتطبيق بيسمح '
        'كمان باختيار ملف صوت من جهازك.',
    license: 'CC0 1.0 (Public Domain Dedication)',
    url: 'https://commons.wikimedia.org/wiki/Category:Adhan',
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
    title: 'نص المصحف',
    description:
        'نص القرآن بالرسم العثماني من مشروع Tanzil، مقسوم على 604 صفحة بحدود '
        'مصحف المدينة. النص منقول حرفيًا من غير أي تعديل.',
    license: 'Tanzil Quran Text — نسخ حرفي مسموح مع الإسناد والربط بـ tanzil.net',
    url: 'https://tanzil.net',
  ),
  DataSource(
    title: 'الخطوط',
    description:
        'Cairo للواجهة، Amiri لنصوص الأذكار، وAmiri Quran لصفحات المصحف.',
    license: 'SIL Open Font License 1.1',
    url: 'https://github.com/aliftype/amiri',
  ),
];
