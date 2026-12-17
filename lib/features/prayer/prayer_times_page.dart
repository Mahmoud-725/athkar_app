import 'package:material_ui/material_ui.dart';

import '../../core/widgets/coming_soon_page.dart';

class PrayerTimesPage extends StatelessWidget {
  const PrayerTimesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonPage(
      title: 'الصلاة',
      icon: Icons.mosque_outlined,
      note: 'المواقيت والقبلة وإعدادات الحساب والأذان في خطوة الصلاة.',
    );
  }
}
