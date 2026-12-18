import 'package:material_ui/material_ui.dart';

import '../../core/widgets/coming_soon_page.dart';

class QuranPage extends StatelessWidget {
  const QuranPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonPage(
      title: 'المصحف',
      icon: Icons.menu_book_outlined,
      note: 'نص المصحف وحدود الصفحات اتحققوا وجاهزين في docs/quran، '
          'والشاشة هتتبني بالهوية الجديدة لما نرجع للمصحف.',
    );
  }
}
