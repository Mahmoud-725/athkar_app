import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// شاشة مؤقتة للتبويبات اللي لسه ما اتبنتش. مكتوب فيها صراحة إنها جاية في
/// خطوة لاحقة بدل ما تبان شاشة ناقصة.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({
    super.key,
    required this.title,
    required this.icon,
    required this.note,
  });

  final String title;
  final IconData icon;
  final String note;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 48, color: palette.gold),
              const SizedBox(height: 16),
              Text(title, style: text.titleLarge),
              const SizedBox(height: 8),
              Text(
                note,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: palette.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
