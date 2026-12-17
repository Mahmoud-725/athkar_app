import 'package:material_ui/material_ui.dart';

import '../../core/widgets/coming_soon_page.dart';

class MemorizationPage extends StatelessWidget {
  const MemorizationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonPage(
      title: 'حفظي',
      icon: Icons.bookmark_outline,
      note: 'خطة الورد والمراجعة والاختبار والإعدادات في خطوة الحفظ.',
    );
  }
}
