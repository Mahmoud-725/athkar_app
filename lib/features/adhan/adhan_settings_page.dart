import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_spacing.dart';

import '../../core/system/audio_channel.dart';
import '../../core/system/diagnostics_channel.dart';
import 'data/adhan_debug_log.dart';
import 'data/adhan_scheduler.dart';
import '../../core/system/system_settings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/arabic_digits.dart';
import '../../core/utils/date_text.dart';
import '../prayer/domain/prayer_models.dart';
import '../prayer/providers/prayer_providers.dart';
import 'domain/adhan_settings.dart';
import 'domain/adhan_sound.dart';
import 'providers/adhan_providers.dart';
import 'providers/notification_permission_provider.dart';

/// إعدادات الأذان: مفتاح عام، إعداد افتراضي بيتطبق على أي صلاة لسه على
/// الافتراضي، و override لكل صلاة لوحدها.
class AdhanSettingsPage extends ConsumerWidget {
  const AdhanSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(adhanSettingsProvider);
    final day = ref.watch(prayerDayProvider);
    final notifier = ref.read(adhanSettingsProvider.notifier);

    Future<void> apply(Future<bool> action) async {
      final ok = await action;
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('محتاج إذن الإشعارات عشان الأذان يشتغل.')),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('الأذان')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, AppLayout.contentBottomPadding(context)),
        children: <Widget>[
          _MasterCard(
            enabled: settings.masterEnabled,
            palette: palette,
            onChanged: (value) => apply(notifier.setMaster(value)),
          ),
          const SizedBox(height: 12),
          const _PermissionBanner(),
          const _BatteryCard(),
          const _OemCard(),
          const _ScheduleStatusCard(),
          const SizedBox(height: 12),
          const _DiagnosticsCard(),
          if (settings.masterEnabled) ...<Widget>[
            const SizedBox(height: 12),
            _SoundCard(
              settings: settings,
              palette: palette,
              onSelectSound: notifier.setSound,
              onPickFile: () async {
                final picked = await pickAdhanAudio();
                if (picked != null) {
                  await notifier.setCustomSound(picked);
                }
              },
            ),
            const SizedBox(height: 12),
            _DefaultsCard(
              defaults: settings.defaults,
              palette: palette,
              onChanged: (alert) => apply(notifier.setDefaults(alert)),
            ),
            const SizedBox(height: 12),
            Text('الصلوات', style: text.titleMedium),
            const SizedBox(height: 8),
            for (final slot in AdhanSettings.prayers) ...<Widget>[
              _PrayerAlertCard(
                slot: slot,
                time: day?.timeOf(slot),
                alert: settings.alertFor(slot),
                customized: settings.isCustomized(slot),
                palette: palette,
                onChanged: (alert) => apply(notifier.update(slot, alert)),
                onReset: () => notifier.resetSlot(slot),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'لو إذن المنبهات الدقيقة مرفوض، الإشعار ممكن يتأخر دقايق قليلة عن وقت الصلاة.',
              style: text.bodySmall?.copyWith(color: palette.textMuted),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'الأذان مقفول. لمّا تشغّله من المفتاح اللي فوق، تقدر تظبط إعداد '
                'عام لكل الصلوات وتعدّل أي صلاة لوحدها.',
                style: text.bodySmall?.copyWith(color: palette.textMuted),
              ),
            ),
        ],
      ),
    );
  }
}

class _MasterCard extends StatelessWidget {
  const _MasterCard({
    required this.enabled,
    required this.palette,
    required this.onChanged,
  });

  final bool enabled;
  final AppPalette palette;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: enabled ? palette.gold : palette.outline),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('الأذان', style: text.titleMedium),
                const SizedBox(height: 2),
                Text(
                  enabled
                      ? 'شغّال — كل الصلوات اللي مفعّلة بتتجدول.'
                      : 'مقفول — مفيش أي إشعار أذان بيتجدول.',
                  style: text.bodySmall?.copyWith(color: palette.textMuted),
                ),
              ],
            ),
          ),
          Switch(value: enabled, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// تنبيه دائم لو إشعارات التطبيق مقفولة من إعدادات النظام.
class _PermissionBanner extends ConsumerStatefulWidget {
  const _PermissionBanner();

  @override
  ConsumerState<_PermissionBanner> createState() => _PermissionBannerState();
}

class _PermissionBannerState extends ConsumerState<_PermissionBanner>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // رجع من إعدادات النظام: بنقرا الإذن من جديد.
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(notificationsEnabledProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final enabled = ref.watch(notificationsEnabledProvider);
    // مش بنعرض حاجة لحد ما نعرف الحالة فعلًا.
    final blocked = enabled.maybeWhen(data: (value) => !value, orElse: () => false);
    if (!blocked) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardHigh,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.gold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.notifications_off_outlined, color: palette.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text('إشعارات التطبيق مقفولة', style: text.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'الإعدادات هنا متسجلة، بس مفيش أذان هيوصلك لحد ما تفتح إشعارات '
            'التطبيق من إعدادات النظام.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              await openNotificationSettings();
              ref.invalidate(notificationsEnabledProvider);
            },
            icon: const Icon(Icons.settings_outlined, size: 18),
            label: const Text('افتح إعدادات النظام'),
          ),
        ],
      ),
    );
  }
}

/// بيعرض اللي اتسجل فعلًا: عدد الإشعارات وأقرب وقت، أو سبب الفشل مع زرار
/// يفتح إعدادات المنبهات الدقيقة.
class _ScheduleStatusCard extends ConsumerStatefulWidget {
  const _ScheduleStatusCard();

  @override
  ConsumerState<_ScheduleStatusCard> createState() =>
      _ScheduleStatusCardState();
}

class _ScheduleStatusCardState extends ConsumerState<_ScheduleStatusCard>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // رجع من إعدادات النظام: بنعيد الجدولة بالإذن الجديد.
    if (state == AppLifecycleState.resumed) {
      ref.read(adhanSettingsProvider.notifier).rescheduleNow();
    }
  }

  /// «تذكير العصر ٢:١٠ م» أو «أذان العصر ٢:٤٠ م».
  static String _nearestText(AdhanScheduleResult result) {
    final time = ArabicDigits.format(DateText.time(result.firstWhen!));
    final slot = result.firstSlot?.arabicName;
    if (slot == null) return time;
    return result.firstIsPre ? 'تذكير $slot $time' : 'أذان $slot $time';
  }

  /// ترجمة أكواد الفشل الشائعة لعبارة مفهومة.
  static String? _reasonText(String? code) {
    if (code == null || code.isEmpty) return null;
    if (code.contains('exact_alarms')) return 'إذن المنبهات الدقيقة مقفول';
    if (code.contains('permission')) return 'صلاحية مرفوضة';
    if (code.contains('notifications')) return 'الإشعارات مقفولة';
    return code;
  }

  Future<void> _openExactAlarmSettings() async {
    final ok = await ref
        .read(adhanSchedulerProvider)
        .requestExactAlarmPermission();
    if (ok) {
      await ref.read(adhanSettingsProvider.notifier).rescheduleNow();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final result = ref.watch(adhanScheduleStatusProvider);
    final settings = ref.watch(adhanSettingsProvider);
    if (result == null || !settings.masterEnabled) {
      return const SizedBox.shrink();
    }

    final problem = result.hasProblem;
    final approximate = !problem && result.inexact > 0;
    final accent = problem ? palette.gold : palette.gold;

    final String title;
    final String body;
    if (problem) {
      title = 'مفيش أذان مجدول دلوقتي';
      final reason = _reasonText(result.error);
      body =
          'آخر محاولة جدولة فشلت${reason == null ? '' : ' — $reason'}. '
          'افتح إذن المنبهات والتذكيرات والتطبيق هيعيد الجدولة لوحده أول ما ترجع.';
    } else if (approximate) {
      title = 'الإشعارات متسجلة بوقت تقريبي';
      body =
          'إذن المنبهات الدقيقة مش ممنوح، فالتنبيه ممكن يوصل متأخر دقيقة أو '
          'دقيقتين. لو فتحت الإذن هيبقى في وقت الصلاة بالثانية.';
    } else {
      title = PlanTextCounts.summary(
        adhan: result.adhanCount,
        pre: result.preCount,
      );
      body = result.firstWhen == null
          ? 'الجدولة تمام.'
          : 'أقرب تنبيه: ${_nearestText(result)}.';
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardHigh,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: problem ? 1 : 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                problem
                    ? Icons.error_outline
                    : approximate
                    ? Icons.schedule
                    : Icons.notifications_active_outlined,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: text.titleSmall)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
          if (problem || approximate) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _openExactAlarmSettings,
                  icon: const Icon(Icons.alarm_on_outlined, size: 18),
                  label: const Text('إذن المنبهات والتذكيرات'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await openNotificationSettings();
                    ref.invalidate(notificationsEnabledProvider);
                  },
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('إعدادات النظام'),
                ),
              ],
            ),
          ] else ...<Widget>[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () =>
                    ref.read(adhanSettingsProvider.notifier).rescheduleNow(),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('حدّث الجدولة'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// صياغة عدد الإشعارات المجدولة بالعربي: «مجدول: ٥ أذان + ٢ تذكير قبل الأذان».
abstract final class PlanTextCounts {
  static String summary({required int adhan, required int pre}) {
    final parts = <String>[];
    if (adhan > 0) parts.add(_adhan(adhan));
    if (pre > 0) parts.add(_pre(pre));
    if (parts.isEmpty) return 'مفيش حاجة مجدولة';
    return 'مجدول: ${parts.join(' + ')}';
  }

  static String _adhan(int n) {
    if (n == 1) return 'أذان واحد';
    if (n == 2) return 'أذانين';
    return '${ArabicDigits.format('$n')} أذان';
  }

  static String _pre(int n) {
    if (n == 1) return 'تذكير قبل الأذان';
    if (n == 2) return 'تذكيرين قبل الأذان';
    return '${ArabicDigits.format('$n')} تذكير قبل الأذان';
  }
}

class _DefaultsCard extends StatelessWidget {
  const _DefaultsCard({
    required this.defaults,
    required this.palette,
    required this.onChanged,
  });

  final PrayerAlert defaults;
  final AppPalette palette;
  final ValueChanged<PrayerAlert> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('الإعداد الافتراضي', style: text.titleSmall),
          const SizedBox(height: 2),
          Text(
            'بيتطبق على أي صلاة لسه على الافتراضي. اللي عدّلته بنفسك بيفضل زي ما هو.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: 10),
          _AlertEditor(
            alert: defaults,
            palette: palette,
            onChanged: onChanged,
            slot: PrayerSlot.fajr,
            showMode: false,
          ),
        ],
      ),
    );
  }
}

class _PrayerAlertCard extends StatelessWidget {
  const _PrayerAlertCard({
    required this.slot,
    required this.time,
    required this.alert,
    required this.customized,
    required this.palette,
    required this.onChanged,
    required this.onReset,
  });

  final PrayerSlot slot;
  final DateTime? time;
  final PrayerAlert alert;
  final bool customized;
  final AppPalette palette;
  final ValueChanged<PrayerAlert> onChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final enabled = alert.mode != AdhanMode.off;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: customized ? palette.gold : palette.outline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(slot.arabicName, style: text.titleSmall),
              const SizedBox(width: 8),
              if (time != null)
                Text(
                  DateText.time(time!),
                  style: text.labelMedium?.copyWith(color: palette.textMuted),
                ),
              const Spacer(),
              Switch(
                value: enabled,
                onChanged: (value) => onChanged(
                  alert.copyWith(
                    mode: value ? AdhanMode.sound : AdhanMode.off,
                  ),
                ),
              ),
            ],
          ),
          if (enabled) ...<Widget>[
            const SizedBox(height: 4),
            _AlertEditor(
              alert: alert,
              palette: palette,
              onChanged: onChanged,
              slot: slot,
              showMode: true,
            ),
          ],
          if (customized) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.goldCapsule,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('متعدّلة عن الافتراضي', style: text.labelSmall),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onReset,
                  child: const Text('رجّع للافتراضي'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// محرّر إعداد واحد: الوضع (صوت/صامت)، الاهتزاز، والتذكير قبل الأذان.
class _AlertEditor extends StatelessWidget {
  const _AlertEditor({
    required this.alert,
    required this.palette,
    required this.onChanged,
    required this.slot,
    this.showMode = true,
  });

  final PrayerAlert alert;
  final AppPalette palette;
  final ValueChanged<PrayerAlert> onChanged;
  final PrayerSlot slot;
  final bool showMode;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showMode) ...<Widget>[
          SegmentedButton<AdhanMode>(
            segments: const <ButtonSegment<AdhanMode>>[
              ButtonSegment<AdhanMode>(
                value: AdhanMode.sound,
                label: Text('بصوت'),
              ),
              ButtonSegment<AdhanMode>(
                value: AdhanMode.silent,
                label: Text('صامت'),
              ),
            ],
            selected: <AdhanMode>{
              alert.mode == AdhanMode.off ? AdhanMode.sound : alert.mode,
            },
            onSelectionChanged: (value) =>
                onChanged(alert.copyWith(mode: value.first)),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: <Widget>[
            Text('اهتزاز', style: text.bodySmall),
            const Spacer(),
            Switch(
              value: alert.vibrate,
              onChanged: (value) => onChanged(alert.copyWith(vibrate: value)),
            ),
          ],
        ),
        Row(
          children: <Widget>[
            Text('تذكير قبل الأذان', style: text.bodySmall),
            const Spacer(),
            if (alert.preMinutes > 0 && showMode)
              _PrePreviewButton(slot: slot, palette: palette),
            DropdownButton<int>(
              value: alert.preMinutes,
              underline: const SizedBox.shrink(),
              items: const <DropdownMenuItem<int>>[
                DropdownMenuItem<int>(value: 0, child: Text('مفيش')),
                DropdownMenuItem<int>(value: 5, child: Text('5 دقايق')),
                DropdownMenuItem<int>(value: 10, child: Text('10 دقايق')),
                DropdownMenuItem<int>(value: 15, child: Text('15 دقيقة')),
                DropdownMenuItem<int>(value: 30, child: Text('30 دقيقة')),
              ],
              onChanged: (value) {
                if (value != null) {
                  onChanged(alert.copyWith(preMinutes: value));
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// اختيار صوت الأذان: التسجيلات المدمجة، أو ملف من جهاز المستخدم،
/// مع زرار تجربة بيشغّل الصوت على طول.
class _SoundCard extends StatefulWidget {
  const _SoundCard({
    required this.settings,
    required this.palette,
    required this.onSelectSound,
    required this.onPickFile,
  });

  final AdhanSettings settings;
  final AppPalette palette;
  final ValueChanged<String> onSelectSound;
  final Future<void> Function() onPickFile;

  @override
  State<_SoundCard> createState() => _SoundCardState();
}

class _SoundCardState extends State<_SoundCard> {
  bool _playing = false;

  /// بيميّز كل تشغيل عن اللي بعده: لو المستخدم داس إيقاف والتشغيل لسه
  /// بيرجع، بنلغي التشغيل بدل ما الصوت يبدأ بعد الإيقاف.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    setSoundCompletedHandler(_onCompleted);
  }

  void _onCompleted() {
    if (!mounted) return;
    setState(() => _playing = false);
  }

  @override
  void dispose() {
    // التجربة ما تفضلش شغالة بعد ما المستخدم يسيب الشاشة.
    setSoundCompletedHandler(null);
    stopSound();
    super.dispose();
  }

  Future<void> _preview() async {
    final settings = widget.settings;
    final generation = ++_generation;
    setState(() => _playing = true);
    final ok = settings.sound.isCustom
        ? await playSoundFile(settings.customSoundPath ?? '')
        : await playRawSound(
          settings.sound.rawName ?? AdhanSound.defaultSound.rawName ?? '',
        );
    if (!mounted) return;
    // المستخدم داس إيقاف قبل ما نداء التشغيل يرجع: منسيبش الصوت يكمل.
    if (generation != _generation) {
      await stopSound();
      return;
    }
    if (!ok) {
      setState(() => _playing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مش قادر أشغّل الصوت ده.')),
      );
    }
    // الحالة بتفضل «شغّال» لحد ما الصوت يخلص لوحده أو المستخدم يوقفه.
  }

  Future<void> _stop() async {
    _generation++;
    await stopSound();
    if (!mounted) return;
    setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final text = Theme.of(context).textTheme;
    final settings = widget.settings;
    final customMissing =
        settings.sound.isCustom && (settings.customSoundPath?.isEmpty ?? true);

    return Container(
      padding: const EdgeInsets.all(16),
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
              Text('صوت الأذان', style: text.titleSmall),
              const Spacer(),
              if (_playing)
                TextButton.icon(
                  onPressed: _stop,
                  icon: const Icon(Icons.stop, size: 18),
                  label: const Text('إيقاف'),
                )
              else
                TextButton.icon(
                  onPressed: _preview,
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('تجربة'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (final sound in AdhanSound.bundled) ...<Widget>[
            _SoundTile(
              title: sound.title,
              subtitle: sound.description,
              selected: settings.soundId == sound.id,
              palette: palette,
              onTap: () => widget.onSelectSound(sound.id),
            ),
          ],
          _SoundTile(
            title: AdhanSound.custom.title,
            subtitle: customMissing
                ? 'لسه ما اخترتش ملف'
                : (settings.customSoundName ?? 'ملف من جهازك'),
            selected: settings.soundId == AdhanSound.customId,
            palette: palette,
            onTap: widget.onPickFile,
          ),
          if (customMissing && settings.soundId == AdhanSound.customId)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'مفيش ملف متسجل، فالإشعار هيستخدم الأذان الافتراضي لحد ما تختار ملف.',
                style: text.bodySmall?.copyWith(color: palette.textMuted),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'التسجيلات المدمجة محفوظة جوه التطبيق ومش محتاجة إنترنت.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SoundTile extends StatelessWidget {
  const _SoundTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? palette.gold : palette.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: text.bodyMedium),
                  Text(
                    subtitle,
                    style: text.labelSmall?.copyWith(color: palette.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// تجربة صوت تذكير الصلاة: بيسمّع ملف «اقتربت صلاة …» بتاع الصلاة دي.
/// الزرار بيفضل «إيقاف» طول ما الصوت شغّال، ويرجع «تجربة» لما يخلص أو
/// لما المستخدم يوقفه.
class _PrePreviewButton extends StatefulWidget {
  const _PrePreviewButton({required this.slot, required this.palette});

  final PrayerSlot slot;
  final AppPalette palette;

  @override
  State<_PrePreviewButton> createState() => _PrePreviewButtonState();
}

class _PrePreviewButtonState extends State<_PrePreviewButton> {
  bool _playing = false;

  @override
  void dispose() {
    if (_playing) stopSound();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await stopSound();
      if (!mounted) return;
      setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    final ok = await playRawSoundAndWait(
      AdhanScheduler.preRawNameFor(widget.slot),
    );
    if (!mounted) return;
    setState(() => _playing = false);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مش قادر أشغّل صوت التذكير.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: _toggle,
      icon: Icon(_playing ? Icons.stop : Icons.play_arrow, size: 16),
      label: Text(_playing ? 'إيقاف' : 'تجربة'),
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        foregroundColor: widget.palette.gold,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }
}

/// تشخيص الجدولة: أرقام من النظام نفسه بدل التخمين.
class _DiagnosticsCard extends StatefulWidget {
  const _DiagnosticsCard();

  @override
  State<_DiagnosticsCard> createState() => _DiagnosticsCardState();
}

class _DiagnosticsCardState extends State<_DiagnosticsCard> {
  DiagnosticsStatus? _status;
  List<String> _log = const <String>[];
  bool _loading = true;
  bool _scheduling = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final status = await readDiagnostics();
    final log = await AdhanDebugLog.tail(count: 4);
    if (!mounted) return;
    setState(() {
      _status = status;
      _log = log;
      _loading = false;
    });
  }

  Future<void> _scheduleTest() async {
    setState(() => _scheduling = true);
    final ok = await scheduleTestAlarm(seconds: 120);
    if (!mounted) return;
    setState(() => _scheduling = false);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'اتضبط منبه اختبار بعد دقيقتين. سيب التطبيق ومتقفلوش، ولما ترجع '
                    'افتح الشاشة دي تاني وشوف «وصل».'
              : 'مش قادر أضبط منبه الاختبار.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final status = _status;

    Widget row(String label, String value, {Color? color, Widget? action}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: <Widget>[
            Text(label, style: text.bodySmall?.copyWith(color: palette.textMuted)),
            const Spacer(),
            Text(
              value,
              style: text.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            if (action != null) ...<Widget>[const SizedBox(width: 6), action],
          ],
        ),
      );
    }

    Widget openButton(VoidCallback onTap) => TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: const Size(0, 28),
      ),
      child: const Text('فتح'),
    );

    final now = status?.deviceNow;
    final testLine = status == null
        ? '—'
        : status.testScheduledAt == null
        ? 'لسه ما اتعملش'
        : status.testArrived
        ? 'وصل ${DateText.time(status.testFiredAt!)}'
        : 'اتضبط ${DateText.time(status.testScheduledAt!)} — لسه موصلش';

    return Container(
      padding: const EdgeInsets.all(16),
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
              Text('تشخيص الجدولة', style: text.titleSmall),
              const Spacer(),
              IconButton(
                tooltip: 'تحديث',
                visualDensity: VisualDensity.compact,
                onPressed: _load,
                icon: Icon(Icons.refresh, size: 18, color: palette.textMuted),
              ),
            ],
          ),
          if (_loading)
            Text('بقرا من النظام…', style: text.bodySmall)
          else ...<Widget>[
            row(
              'منبهات في النظام',
              status == null
                  ? 'مش معروف'
                  : ArabicDigits.format('${status.scheduledAlarms}'),
            ),
            row(
              'الساعة دلوقتي',
              now == null
                  ? '—'
                  : '${DateText.time(now)} · ${status!.timeZoneId}',
            ),
            row(
              'إذن المنبهات الدقيقة',
              status?.exactAlarmsAllowed ?? false ? 'مفتوح' : 'مقفول',
              color: (status?.exactAlarmsAllowed ?? false)
                  ? null
                  : palette.gold,
              action: openButton(openExactAlarmSettings),
            ),
            row(
              'استثناء البطارية',
              status?.ignoringBatteryOptimizations ?? false ? 'مفعّل' : 'مش مفعّل',
              color: (status?.ignoringBatteryOptimizations ?? false)
                  ? null
                  : palette.gold,
              action: openButton(openBatterySettings),
            ),
            row(
              'إشعارات التطبيق',
              status?.notificationsEnabled ?? false ? 'مفتوحة' : 'مقفولة',
              color: (status?.notificationsEnabled ?? false) ? null : palette.gold,
              action: openButton(() async {
                await openNotificationSettings();
                await _load();
              }),
            ),
            row(
              'آخر اختبار',
              testLine,
              color: status?.testArrived ?? false ? null : palette.textMuted,
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: _scheduling ? null : _scheduleTest,
                icon: const Icon(Icons.timer_outlined, size: 18),
                label: const Text('اختبار جدولة (بعد دقيقتين)'),
              ),
            ),
            if (_log.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                'آخر أحداث الجدولة',
                style: text.labelSmall?.copyWith(color: palette.textMuted),
              ),
              const SizedBox(height: 2),
              for (final line in _log)
                Text(
                  line,
                  textDirection: TextDirection.ltr,
                  style: text.labelSmall?.copyWith(
                    color: palette.textMuted,
                    fontFamily: 'monospace',
                  ),
                ),
            ],
            const SizedBox(height: 4),
            Text(
              'الاختبار بيستخدم نفس منبهات النظام الدقيقة. لو «لسه موصلش» بعد '
              'دقيقتين والتطبيق مقفول، المشكلة في النظام مش في التطبيق.',
              style: text.bodySmall?.copyWith(color: palette.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// تحذير استثناء البطارية: من غيره النظام ممكن يقتل منبهات التطبيق.
class _BatteryCard extends StatefulWidget {
  const _BatteryCard();

  @override
  State<_BatteryCard> createState() => _BatteryCardState();
}

class _BatteryCardState extends State<_BatteryCard> {
  bool? _exempt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final status = await readDiagnostics();
    if (!mounted) return;
    setState(() => _exempt = status?.ignoringBatteryOptimizations);
  }

  @override
  Widget build(BuildContext context) {
    if (_exempt != false) return const SizedBox.shrink();
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardHigh,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.gold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.battery_alert_outlined, color: palette.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'التطبيق مش مستثنى من تحسين البطارية',
                  style: text.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'من غير الاستثناء ده، أندرويد ممكن يقتل منبهات التطبيق وهو مقفول '
            'فالأذان والتذكير ما يوصلوش. فعّله مرة واحدة.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final result = await openBatterySettings();
              await AdhanDebugLog.add('battery settings open: $result');
              if (!mounted) return;
              await _load();
              if (result == 'failed') {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'مش قادر أفتح شاشة الاستثناء على الجهاز ده. افتحها من '
                      'إعدادات النظام > التطبيقات > رفيق > البطارية.',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.battery_saver_outlined, size: 18),
            label: const Text('استثناء من تحسين البطارية'),
          ),
        ],
      ),
    );
  }
}

/// خطوات الشركات: أندرويد القياسي مش كفاية على Honor/Huawei/Xiaomi/Oppo/Vivo.
class _OemCard extends StatelessWidget {
  const _OemCard();

  static const List<(String, String)> _steps = <(String, String)>[
    ('Honor / Huawei', 'إعدادات > البطارية > تشغيل التطبيقات في الخلفية > رفيق: '
        'إدارة يدوية + السماح بالتشغيل التلقائي، واستهلاك الطاقة: بدون قيود.'),
    ('Xiaomi / Redmi', 'الإعدادات > التطبيقات > رفيق > التشغيل التلقائي: شغّله، '
        'وتوفير الطاقة: بدون قيود، وقفل التطبيق في قائمة التطبيقات الحديثة.'),
    ('Oppo / Realme', 'الإعدادات > البطارية > تحسين البطارية > رفيق: اسمح '
        'بالتشغيل في الخلفية، وشيله من قائمة التنظيف التلقائي.'),
    ('Vivo', 'الإعدادات > البطارية > استهلاك الطاقة في الخلفية > رفيق: اسمح.'),
    ('Samsung', 'الإعدادات > العناية بالبطارية > الحدود > التطبيقات النايمة: '
        'شيل رفيق من القائمة.'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.outline),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text('إعدادات الشركة (مهمة)', style: text.titleSmall),
          subtitle: Text(
            'بعض الموبايلات بتقتل التطبيق من نفسها. الإعدادات دي بتخلي '
            'المنبهات توصل.',
            style: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
          children: <Widget>[
            for (final step in _steps)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      step.$1,
                      style: text.labelLarge?.copyWith(color: palette.gold),
                    ),
                    const SizedBox(height: 2),
                    Text(step.$2, style: text.bodySmall),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
