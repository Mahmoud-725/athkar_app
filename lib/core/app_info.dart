/// معلومات التطبيق ومصادر البيانات.
///
/// الإصدار ورقم البناء بيتقروا وقت التشغيل من الحزمة نفسها
/// (`packageInfoProvider`)، مش مكتوبين باليد هنا.
const String kAppName = 'رفيق';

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
        'تلات تسجيلات أذان مدمجة: أذان مصر، أذان القدس، والأذان المكي. '
        'التطبيق بيسمح كمان باختيار ملف صوت من جهازك.',
    license: 'ملفات مدمجة في التطبيق',
    url: '',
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
