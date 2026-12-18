import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../prayer/providers/prayer_providers.dart';

/// إعدادات عامة: حالة الموقع وإعادة طلب الإذن، ورابط شاشة «عن التطبيق».
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final locationAsync = ref.watch(appLocationProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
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
                Text('الموقع', style: text.titleSmall),
                const SizedBox(height: 6),
                locationAsync.when(
                  loading: () => Text('جاري تحديد الموقع…', style: text.bodySmall),
                  error: (_, _) =>
                      Text('تعذّر قراءة الموقع', style: text.bodySmall),
                  data: (location) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        location.isFallback
                            ? 'المواقيت محسوبة على القاهرة (الموقع مش متاح).'
                            : 'الموقع متاح، والمواقيت محسوبة على إحداثيات جهازك.',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${location.latitude.toStringAsFixed(4)}, '
                        '${location.longitude.toStringAsFixed(4)}',
                        textDirection: TextDirection.ltr,
                        style: text.labelSmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    OutlinedButton(
                      onPressed: () => ref.invalidate(appLocationProvider),
                      child: const Text('تحديث الموقع'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => Geolocator.openLocationSettings(),
                      child: const Text('إعدادات النظام'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'لو الإذن مرفوض، افتح إعدادات النظام واسمح بالموقع للتطبيق.',
                  style: text.bodySmall?.copyWith(color: palette.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: palette.card,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => context.push('/about'),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: palette.outline),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.info_outline, color: palette.gold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('عن التطبيق', style: text.titleSmall),
                          Text(
                            'الإصدار ومصادر البيانات وتراخيصها',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_left, color: palette.textMuted),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
