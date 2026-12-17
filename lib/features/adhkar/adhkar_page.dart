import 'package:material_ui/material_ui.dart';

import '../../core/widgets/coming_soon_page.dart';

class AdhkarPage extends StatelessWidget {
  const AdhkarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonPage(
      title: 'الأذكار',
      icon: Icons.auto_stories_outlined,
      note: 'التصنيفات وشاشة الذكر والمسبحة والمفضلة في خطوة الأذكار.',
    );
  }
}
