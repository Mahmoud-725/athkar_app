import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_mode_provider.dart';
import '../prayer/providers/prayer_providers.dart';

/// إعدادات عامة: حالة الموقع وإعادة طلب الإذن، ورابط شاشة «عن التطبيق».
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, AppLayout.contentBottomPadding(context)),
        children: <Widget>[
          const _AppearanceCard(),
          const SizedBox(height: 12),
          const _LocationCard(),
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


/// كارت الموقع: حالة الإذن، زر «استخدم موقعي»، واختيار مدينة يدويًا.
class _LocationCard extends ConsumerWidget {
  const _LocationCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final locationAsync = ref.watch(appLocationProvider);
    final notifier = ref.read(appLocationProvider.notifier);
    final location = locationAsync.value;

    final statusLine = switch (location?.source) {
      LocationSource.device => 'المواقيت محسوبة على موقع جهازك.',
      LocationSource.lastKnown => 'المواقيت على آخر موقع معروف من جهازك.',
      LocationSource.manual => 'المواقيت محسوبة على المدينة اللي اخترتها.',
      LocationSource.fallback || null =>
        'المواقيت على القاهرة لحد ما تحدد موقعك.',
    };

    final permissionLine = switch (notifier.permission) {
      LocationPermissionState.granted => null,
      LocationPermissionState.denied =>
        'إذن الموقع مش ممنوح. دوس «استخدم موقعي» واسمح بالموقع.',
      LocationPermissionState.deniedForever =>
        'إذن الموقع مرفوض نهائيًا. افتح إعدادات النظام واسمح بالموقع.',
      LocationPermissionState.serviceDisabled =>
        'خدمة الموقع في النظام مقفولة. افتح إعدادات الموقع وشغّلها.',
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.place_outlined, color: palette.gold, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text('الموقع', style: text.titleSmall)),
              Text(
                location?.label ?? 'غير محدد',
                style: text.labelMedium?.copyWith(color: palette.textMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(statusLine, style: text.bodyMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            location == null
                ? 'بدون إحداثيات'
                : '${location.latitude.toStringAsFixed(4)}, '
                      '${location.longitude.toStringAsFixed(4)}',
            textDirection: TextDirection.ltr,
            style: text.labelSmall?.copyWith(color: palette.textMuted),
          ),
          if (permissionLine != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              permissionLine,
              style: text.bodySmall?.copyWith(color: scheme.error),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              FilledButton.tonal(
                onPressed: () async {
                  final ok = await notifier.useDeviceLocation();
                  if (!context.mounted) return;
                  if (!ok) {
                    _showMessage(
                      context,
                      notifier.permission ==
                              LocationPermissionState.deniedForever
                          ? 'الإذن مرفوض نهائيًا. اسمح بالموقع من إعدادات النظام.'
                          : 'مقدرناش نوصل للموقع. جرّب تاني أو اختار مدينة.',
                    );
                  }
                },
                child: const Text('استخدم موقعي'),
              ),
              const SizedBox(width: AppSpacing.sm),
              OutlinedButton(
                onPressed: () => _pickCity(context, ref),
                child: const Text('اختَر مدينة'),
              ),
            ],
          ),
          if (notifier.permission == LocationPermissionState.deniedForever ||
              notifier.permission == LocationPermissionState.serviceDisabled)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: OutlinedButton(
                onPressed: notifier.openSystemLocationSettings,
                child: const Text('إعدادات النظام'),
              ),
            ),
          if (location?.source == LocationSource.manual)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: TextButton(
                onPressed: notifier.clearManualCity,
                child: const Text('إلغاء المدينة المختارة'),
              ),
            ),
        ],
      ),
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickCity(BuildContext context, WidgetRef ref) async {
    final city = await showModalBottomSheet<CityOption>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _CityPickerSheet(),
    );
    if (city == null) return;
    await ref.read(appLocationProvider.notifier).setManualCity(city);
  }
}

/// ورقة اختيار المدينة من القائمة المدمجة، مع بحث بالاسم.
class _CityPickerSheet extends ConsumerStatefulWidget {
  const _CityPickerSheet();

  @override
  ConsumerState<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends ConsumerState<_CityPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final citiesAsync = ref.watch(cityListProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('اختَر مدينة', style: text.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                autofocus: false,
                decoration: const InputDecoration(
                  hintText: 'دوّر على المدينة',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => _query = value.trim()),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: citiesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Text('تعذّر تحميل قائمة المدن', style: text.bodySmall),
                  data: (cities) {
                    final filtered = _query.isEmpty
                        ? cities
                        : cities
                              .where(
                                (c) =>
                                    c.name.contains(_query) ||
                                    c.nameEn.toLowerCase().contains(
                                      _query.toLowerCase(),
                                    ),
                              )
                              .toList();
                    if (filtered.isEmpty) {
                      return Text('مفيش مدينة بالاسم ده', style: text.bodySmall);
                    }
                    return ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final city = filtered[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(city.name),
                          subtitle: Text(
                            city.nameEn,
                            style: text.labelSmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                          onTap: () => Navigator.of(context).pop(city),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// كارت المظهر: فاتح / داكن / تلقائي، والاختيار محفوظ.
class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeProvider);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                mode == ThemeMode.dark
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                color: palette.gold,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('المظهر', style: text.titleSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              _modeChip(
                context,
                ref,
                mode: ThemeMode.light,
                current: mode,
                label: 'فاتح',
              ),
              _modeChip(
                context,
                ref,
                mode: ThemeMode.dark,
                current: mode,
                label: 'داكن',
              ),
              _modeChip(
                context,
                ref,
                mode: ThemeMode.system,
                current: mode,
                label: 'تلقائي',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            mode == ThemeMode.system
                ? 'تلقائي بيتبع وضع النظام.'
                : 'الاختيار محفوظ وبيفضل بعد ما تقفل التطبيق.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _modeChip(
    BuildContext context,
    WidgetRef ref, {
    required ThemeMode mode,
    required ThemeMode current,
    required String label,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: current == mode,
      showCheckmark: false,
      onSelected: (_) => ref.read(themeModeProvider.notifier).setMode(mode),
    );
  }
}
