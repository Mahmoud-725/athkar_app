import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_spacing.dart';

import '../../core/app_info.dart';
import '../../core/providers/package_info_provider.dart';
import '../../core/theme/app_palette.dart';

/// شاشة «عن التطبيق»: الإصدار، مصادر البيانات وتراخيصها، وشكر.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final info = ref.watch(packageInfoProvider).value;
    final versionLine = info == null
        ? 'الإصدار …'
        : 'الإصدار ${info.version} (بناء ${info.buildNumber})';

    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, AppLayout.contentBottomPadding(context)),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(kAppName, style: text.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  versionLine,
                  textDirection: TextDirection.ltr,
                  style: text.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'أذكار ومواقيت وقبلة وخطة حفظ، بالعربي، وتشتغل من غير إنترنت.',
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('مصادر البيانات والتراخيص', style: text.titleMedium),
          const SizedBox(height: 8),
          for (final source in kDataSources) ...<Widget>[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: palette.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(source.title, style: text.titleSmall),
                  const SizedBox(height: 4),
                  Text(source.description, style: text.bodySmall),
                  const SizedBox(height: 6),
                  Text(
                    source.license,
                    style: text.labelSmall?.copyWith(color: palette.gold),
                  ),
                  if (source.url.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    SelectableText(
                      source.url,
                      textDirection: TextDirection.ltr,
                      style: text.labelSmall?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'شكر خاص لمكتبة adhan، ولمن كتب ودقّق نصوص حصن المسلم، ولمن سجّل الأذان.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 12),
          Text(
            'نصوص الأذكار والقرآن نُقلت كما هي من مصادرها. التطبيق مش بديل عن '
            'الاستشارة الشرعية المتخصصة.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
    );
  }
}
