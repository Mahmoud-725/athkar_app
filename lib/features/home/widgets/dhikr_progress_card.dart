import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/arabic_digits.dart';

/// كارت أذكار الصباح أو المساء مع عدّاد التقدم.
class DhikrProgressCard extends StatelessWidget {
  const DhikrProgressCard({
    super.key,
    required this.title,
    required this.icon,
    required this.done,
    required this.total,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final int done;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final fraction = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: palette.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(icon, size: 20, color: palette.gold),
                  const SizedBox(width: 8),
                  Text(title, style: text.titleSmall),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                ArabicDigits.format('$done من $total'),
                style: text.bodySmall,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 6,
                  backgroundColor: palette.cardHigh,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
