import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../quran/providers/quran_providers.dart';
import '../../../core/utils/arabic_digits.dart';

/// كارت آخر موضع في المصحف مع شريط تقدم من 604 صفحة.
class LastReadCard extends StatelessWidget {
  const LastReadCard({super.key, required this.lastRead, required this.onTap});

  final QuranLastRead? lastRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final read = lastRead;

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: palette.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.menu_book_outlined, size: 20, color: palette.gold),
                  const SizedBox(width: 8),
                  Text('آخر موضع في المصحف', style: text.titleSmall),
                  const Spacer(),
                  Icon(
                    Icons.chevron_left,
                    size: 20,
                    color: palette.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (read == null)
                Text('لسه ما بدأتش القراءة', style: text.bodySmall)
              else ...<Widget>[
                Text('سورة ${read.surahName}', style: text.bodyMedium),
                const SizedBox(height: 2),
                Text(
                  ArabicDigits.format('صفحة ${read.page}'),
                  style: text.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: read?.fraction ?? 0,
                  minHeight: 6,
                  backgroundColor: palette.cardHigh,
                  color: palette.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
