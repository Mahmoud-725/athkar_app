import 'package:material_ui/material_ui.dart';

import '../../core/widgets/coming_soon_page.dart';

class QuranPage extends StatelessWidget {
  const QuranPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonPage(
      title: 'المصحف',
      icon: Icons.menu_book_outlined,
      note: 'قارئ الصفحات والفهرس والبحث والعلامات في خطوة المصحف، بعد ما ترخيص الصور يتحدد.',
    );
  }
}
