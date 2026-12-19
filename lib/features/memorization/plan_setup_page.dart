import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/arabic_digits.dart';
import 'domain/plan_engine.dart';
import 'domain/plan_models.dart';
import 'domain/plan_text.dart';
import 'domain/quran_index.dart';
import 'providers/plan_providers.dart';
import 'widgets/picker_sheet.dart';
import 'widgets/plan_widgets.dart';

/// شاشة إعداد الخطة: نفس حقول رفيق بنفس الترتيب والافتراضيات.
class PlanSetupPage extends StatelessWidget {
  const PlanSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final editing =
        GoRouterState.of(context).uri.queryParameters['edit'] == '1';
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعداد الخطة'),
        leading: const PlanBackButton(fallbackLocation: '/memorization'),
      ),
      body: PlanSetupView(isEdit: editing),
    );
  }
}

/// جسم شاشة الإعداد، بيتعرض في التبويب لو مفيش خطة شغالة.
class PlanSetupView extends ConsumerStatefulWidget {
  const PlanSetupView({super.key, this.isEdit = false});

  final bool isEdit;

  @override
  ConsumerState<PlanSetupView> createState() => _PlanSetupViewState();
}

class _PlanSetupViewState extends ConsumerState<PlanSetupView> {
  MemorizationPlan _draft = const MemorizationPlan();
  final TextEditingController _daysController = TextEditingController(
    text: '٣٠',
  );

  int _startSura = 0;
  int _startAyah = 1;
  int _startPage = 1;
  int _endSura = 1;
  int _endAyah = 141;
  int _rvStartSura = 0;
  int _rvStartAyah = 1;
  int _rvEndSura = 1;
  int _rvEndAyah = 141;
  int _rvStartPage = 1;
  int _rvEndPage = 20;
  bool _usePage = false;
  String _date = '';
  bool _initialized = false;
  bool _saving = false;
  int? _keepVerse;

  @override
  void dispose() {
    _daysController.dispose();
    super.dispose();
  }

  void _init(QuranIndex index, MemorizationState state) {
    if (_initialized) return;
    _initialized = true;
    final today = ref.read(planTodayProvider);
    final plan = state.plan;
    if (widget.isEdit && plan.active) {
      _draft = plan;
      _daysController.text = ArabicDigits.format('${plan.days}');
      _date = plan.startDate ?? today;
      _startSura = index.suraOf(plan.startVerse);
      _startAyah = index.ayahOf(plan.startVerse);
      _endSura = index.suraOf(plan.endVerse);
      _endAyah = index.ayahOf(plan.endVerse);
      _rvStartSura = index.suraOf(plan.reviewStartVerse);
      _rvStartAyah = index.ayahOf(plan.reviewStartVerse);
      _rvEndSura = index.suraOf(plan.reviewEndVerse);
      _rvEndAyah = index.ayahOf(plan.reviewEndVerse);
      _startPage = index.pageOf(plan.edition, plan.startVerse);
      _rvStartPage = index.pageOf(plan.edition, plan.reviewStartVerse);
      _rvEndPage = index.pageOf(plan.edition, plan.reviewEndVerse);
      final engine = ref.read(planEngineProvider);
      if (engine != null) {
        final todayState = engine.today(plan, state.log, today);
        if (todayState.hasPiece) {
          _keepVerse = todayState.piece!.first.start;
        }
      }
    } else {
      _draft = const MemorizationPlan();
      _date = today;
    }
  }

  // ===== الحساب =====

  int _startVerseOf(QuranIndex index) {
    if (_draft.unit == PlanUnit.cst || !_usePage) {
      return index.verseIndexOf(_startSura + 1, _startAyah);
    }
    final pages = _draft.edition == MushafEdition.madinah
        ? index.madinahPages
        : index.shamerliPages;
    return pages[_startPage];
  }

  int _endVerseOf(QuranIndex index) => index.verseIndexOf(_endSura + 1, _endAyah);

  /// نفس اشتقاق pzSave: البداية من المستخدم، والنهاية من البداية + المدة.
  MemorizationPlan _derived(PlanEngine engine) {
    final index = engine.index;
    final start = _startVerseOf(index);
    var plan = _draft.copyWith(startVerse: start, endVerse: start, startDate: _date);
    if (plan.unit == PlanUnit.cst) {
      final end = _endVerseOf(index);
      plan = plan.copyWith(
        startVerse: math.min(start, end),
        endVerse: math.max(start, end),
      );
    } else {
      final range = engine.planRange(plan);
      plan = plan.direction == PlanDirection.desc
          ? plan.copyWith(endVerse: start, startVerse: range.start)
          : plan.copyWith(startVerse: start, endVerse: range.end);
    }
    if (plan.reviewEnabled) {
      final rvStart = index.verseIndexOf(_rvStartSura + 1, _rvStartAyah);
      final rvEnd = index.verseIndexOf(_rvEndSura + 1, _rvEndAyah);
      plan = plan.copyWith(
        reviewStartVerse: math.min(rvStart, rvEnd),
        reviewEndVerse: math.max(rvStart, rvEnd),
      );
    }
    return plan;
  }

  List<String> _dateOptions(PlanText text, String today) {
    final out = <String>[];
    for (var i = 0; i <= 14; i++) {
      final iso = PlanEngine.addDays(today, i);
      final label = i == 0
          ? 'اليوم، ${text.date(iso)}'
          : i == 1
              ? 'غدًا، ${text.date(iso)}'
              : text.date(iso);
      out.add('$iso|$label');
    }
    if (!out.any((item) => item.startsWith('$_date|'))) {
      out.insert(0, '$_date|${text.date(_date)}');
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(planEngineProvider);
    final text = ref.watch(planTextProvider);
    final state = ref.watch(planProvider).value;
    if (engine == null || text == null || state == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final index = engine.index;
    _init(index, state);
    final derived = _derived(engine);
    final pieces = engine.pieces(derived);
    final palette = Theme.of(context).extension<AppPalette>()!;
    final themeText = Theme.of(context).textTheme;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        AppLayout.contentBottomPadding(context),
      ),
      children: <Widget>[
        PlanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _dropdown<MushafEdition>(
                label: 'المصحف',
                value: _draft.edition,
                items: <DropdownMenuItem<MushafEdition>>[
                  for (final edition in MushafEdition.values)
                    DropdownMenuItem<MushafEdition>(
                      value: edition,
                      child: Text(edition.optionTitle),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _draft = _draft.copyWith(edition: value);
                  });
                },
              ),
              _dropdown<PlanDirection>(
                label: 'اتجاه الحفظ',
                value: _draft.direction,
                items: <DropdownMenuItem<PlanDirection>>[
                  const DropdownMenuItem<PlanDirection>(
                    value: PlanDirection.asc,
                    child: Text('تصاعدي، من أول النطاق لآخره'),
                  ),
                  const DropdownMenuItem<PlanDirection>(
                    value: PlanDirection.desc,
                    child: Text('تنازلي، من آخر النطاق لأوله'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _draft = _draft.copyWith(direction: value));
                },
              ),
              _dropdown<PlanUnit>(
                label: 'الورد اليومي',
                value: _draft.unit,
                items: <DropdownMenuItem<PlanUnit>>[
                  for (final unit in PlanUnit.values)
                    DropdownMenuItem<PlanUnit>(
                      value: unit,
                      child: Text(unit.optionTitle),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _draft = _draft.copyWith(unit: value);
                    if (value == PlanUnit.cst) _usePage = false;
                  });
                },
              ),
              _dropdown<String>(
                label: 'تاريخ البداية',
                value: _date,
                items: <DropdownMenuItem<String>>[
                  for (final option in _dateOptions(text, ref.read(planTodayProvider)))
                    DropdownMenuItem<String>(
                      value: option.split('|').first,
                      child: Text(option.split('|').last),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _date = value);
                },
              ),
              _field(
                label: 'مدة الخطة، بالأيام',
                child: TextField(
                  controller: _daysController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    final days = int.tryParse(ArabicDigits.parse(value)) ?? 1;
                    setState(() {
                      _draft = _draft.copyWith(days: days.clamp(1, 365));
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        const PlanSectionTitle('نطاق الحفظ'),
        PlanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (_draft.unit == PlanUnit.cst) ...<Widget>[
                _versePicker(
                  index: index,
                  label: 'من',
                  sura: _startSura,
                  ayah: _startAyah,
                  onSura: (value) => setState(() {
                    _startSura = value;
                    _startAyah = math.min(
                      _startAyah,
                      index.suraCounts[value],
                    );
                  }),
                  onAyah: (value) => setState(() => _startAyah = value),
                ),
                _versePicker(
                  index: index,
                  label: 'إلى',
                  sura: _endSura,
                  ayah: _endAyah,
                  onSura: (value) => setState(() {
                    _endSura = value;
                    _endAyah = math.min(_endAyah, index.suraCounts[value]);
                  }),
                  onAyah: (value) => setState(() => _endAyah = value),
                ),
                _note('التطبيق يقسم النطاق على مدة الخطة، والباقي بيتحط على آخر يوم.'),
              ] else ...<Widget>[
                _dropdown<bool>(
                  label: 'الاختيار',
                  value: _usePage,
                  items: const <DropdownMenuItem<bool>>[
                    DropdownMenuItem<bool>(
                      value: false,
                      child: Text('بالسورة والآية'),
                    ),
                    DropdownMenuItem<bool>(
                      value: true,
                      child: Text('بالصفحة'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _usePage = value);
                  },
                ),
                if (!_usePage)
                  _versePicker(
                    index: index,
                    label: 'من',
                    sura: _startSura,
                    ayah: _startAyah,
                    onSura: (value) => setState(() {
                      _startSura = value;
                      _startAyah = math.min(
                        _startAyah,
                        index.suraCounts[value],
                      );
                    }),
                    onAyah: (value) => setState(() => _startAyah = value),
                  )
                else
                  PickerField<int>(
                    label: 'من صفحة',
                    valueLabel: _pageLabel(index, _draft.edition, _startPage),
                    onTap: () async {
                      final picked = await showPickerSheet<int>(
                        context,
                        title: 'اختار الصفحة',
                        selected: _startPage,
                        options: _pageOptions(index, _draft.edition),
                      );
                      if (picked != null) setState(() => _startPage = picked);
                    },
                  ),
                _note('تُحسب النهاية من الورد × المدة، وتظهر في الملخص.'),
              ],
            ],
          ),
        ),
        const PlanSectionTitle('المراجعة'),
        PlanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _dropdown<bool>(
                label: 'المراجعة اليومية',
                value: _draft.reviewEnabled,
                items: const <DropdownMenuItem<bool>>[
                  DropdownMenuItem<bool>(
                    value: true,
                    child: Text('نطاق المراجعة مقسوم على مدة الخطة'),
                  ),
                  DropdownMenuItem<bool>(
                    value: false,
                    child: Text('بدون مراجعة'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _draft = _draft.copyWith(reviewEnabled: value));
                },
              ),
              if (_draft.reviewEnabled) ...<Widget>[
                _dropdown<PlanDirection>(
                  label: 'اتجاه المراجعة',
                  value: _draft.reviewDirection,
                  items: const <DropdownMenuItem<PlanDirection>>[
                    DropdownMenuItem<PlanDirection>(
                      value: PlanDirection.asc,
                      child: Text('تصاعدي، من أول النطاق لآخره'),
                    ),
                    DropdownMenuItem<PlanDirection>(
                      value: PlanDirection.desc,
                      child: Text('تنازلي، من آخر النطاق لأوله'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(
                      () => _draft = _draft.copyWith(reviewDirection: value),
                    );
                  },
                ),
                if (_draft.unit == PlanUnit.cst || !_usePage) ...<Widget>[
                  _versePicker(
                    index: index,
                    label: 'المراجعة من',
                    sura: _rvStartSura,
                    ayah: _rvStartAyah,
                    onSura: (value) => setState(() {
                      _rvStartSura = value;
                      _rvStartAyah = math.min(
                        _rvStartAyah,
                        index.suraCounts[value],
                      );
                    }),
                    onAyah: (value) => setState(() => _rvStartAyah = value),
                  ),
                  _versePicker(
                    index: index,
                    label: 'المراجعة إلى',
                    sura: _rvEndSura,
                    ayah: _rvEndAyah,
                    onSura: (value) => setState(() {
                      _rvEndSura = value;
                      _rvEndAyah = math.min(
                        _rvEndAyah,
                        index.suraCounts[value],
                      );
                    }),
                    onAyah: (value) => setState(() => _rvEndAyah = value),
                  ),
                ] else ...<Widget>[
                  PickerField<int>(
                    label: 'المراجعة من صفحة',
                    valueLabel: _pageLabel(index, _draft.edition, _rvStartPage),
                    onTap: () async {
                      final picked = await showPickerSheet<int>(
                        context,
                        title: 'اختار صفحة المراجعة',
                        selected: _rvStartPage,
                        options: _pageOptions(index, _draft.edition),
                      );
                      if (picked != null) setState(() => _rvStartPage = picked);
                    },
                  ),
                  PickerField<int>(
                    label: 'المراجعة إلى صفحة',
                    valueLabel: _pageLabel(index, _draft.edition, _rvEndPage),
                    onTap: () async {
                      final picked = await showPickerSheet<int>(
                        context,
                        title: 'اختار صفحة المراجعة',
                        selected: _rvEndPage,
                        options: _pageOptions(index, _draft.edition),
                      );
                      if (picked != null) setState(() => _rvEndPage = picked);
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PlanCard(
          child: _dropdown<MissedPolicy>(
            label: 'لو فات يوم',
            value: _draft.missedPolicy,
            items: <DropdownMenuItem<MissedPolicy>>[
              for (final policy in MissedPolicy.values)
                DropdownMenuItem<MissedPolicy>(
                  value: policy,
                  child: Text(policy.optionTitle),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _draft = _draft.copyWith(missedPolicy: value));
            },
          ),
        ),
        const PlanSectionTitle('التذكيرات'),
        PlanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var i = 0; i < 3; i++)
                PickerField<String>(
                  label: const <String>[
                    'أول اليوم، ملخص الورد',
                    'نص اليوم، إذا لم يكن الورد قد اكتمل',
                    'ميعاد الورد',
                  ][i],
                  valueLabel: _draft.reminders[i].enabled
                      ? text.time(
                          _draft.reminders[i].hour,
                          _draft.reminders[i].minute,
                        )
                      : 'إيقاف',
                  onTap: () async {
                    final picked = await showPickerSheet<String>(
                      context,
                      title: 'اختار الميعاد',
                      selected: _draft.reminders[i].enabled
                          ? _timeValue(_draft.reminders[i])
                          : 'off',
                      options: _timeOptions(text),
                    );
                    if (picked == null) return;
                    setState(() {
                      final reminders = <PlanReminder>[..._draft.reminders];
                      reminders[i] = picked == 'off'
                          ? reminders[i].copyWith(enabled: false)
                          : PlanReminder(
                              hour: int.parse(picked.split(':').first),
                              minute: int.parse(picked.split(':').last),
                            );
                      _draft = _draft.copyWith(reminders: reminders);
                    });
                  },
                ),
              _note('لا يوجد إشعار لورد أُتمّ.'),
            ],
          ),
        ),
        const PlanSectionTitle('ملخص الخطة'),
        PlanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                text.paceLabel(derived.unit, derived.direction),
                style: themeText.labelLarge?.copyWith(color: palette.textMuted),
              ),
              const SizedBox(height: 4),
              Text(
                text.days(pieces.length),
                style: themeText.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (pieces.isNotEmpty) ...<Widget>[
                Text(
                  'أول ورد: ${text.segments(pieces.first)}، '
                  '${text.pages(derived.edition, pieces.first)}',
                  style: themeText.bodyMedium,
                ),
                const SizedBox(height: 6),
                if (derived.unit == PlanUnit.cst)
                  Text(
                    'نطاق الحفظ: ${text.rangeByDirection(derived.direction, engine.readStart(derived), engine.readEnd(derived))}',
                    style: themeText.bodyMedium,
                  )
                else if (derived.direction == PlanDirection.desc) ...<Widget>[
                  Text(
                    'تبدأ من: ${text.suraAyah(engine.readStart(derived))}، '
                    'صفحة ${PlanText.ad('${index.pageOf(derived.edition, engine.readStart(derived))}')}',
                    style: themeText.bodyMedium,
                  ),
                  Text(
                    'وتنتهي عند: ${text.suraAyah(engine.readEnd(derived))}، '
                    'صفحة ${PlanText.ad('${index.pageOf(derived.edition, engine.readEnd(derived))}')}',
                    style: themeText.bodyMedium,
                  ),
                ] else
                  Text(
                    'المقرر حتى: ${text.suraAyah(engine.readEnd(derived))}، '
                    'صفحة ${PlanText.ad('${index.pageOf(derived.edition, engine.readEnd(derived))}')}',
                    style: themeText.bodyMedium,
                  ),
                const SizedBox(height: 6),
                Text(
                  'تخلص يوم ${text.date(PlanEngine.addDays(_date, pieces.length - 1))}',
                  style: themeText.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                if (derived.reviewEnabled) ...<Widget>[
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final review = engine.reviewFor(derived, 0);
                      if (review == null) return const SizedBox.shrink();
                      return Text(
                        'مراجعة اليوم: ${text.count(review)}، '
                        '${text.pages(derived.edition, review)}',
                        style: themeText.bodySmall,
                      );
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _saving ? null : () => _save(derived),
          child: Text(widget.isEdit && state.plan.active ? 'حفظ التعديلات' : 'ابدأ الخطة'),
        ),
        if (widget.isEdit && state.plan.active) ...<Widget>[
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _saving ? null : () => _endPlan(),
            child: const Text('حذف الخطة'),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          'كله بيتسجل على جهازك، من غير سيرفر ولا حساب.',
          textAlign: TextAlign.center,
          style: themeText.bodySmall?.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }

  Future<void> _save(MemorizationPlan plan) async {
    if (_saving) return;
    setState(() => _saving = true);
    final notifier = ref.read(planProvider.notifier);
    final editing = widget.isEdit;
    try {
      if (editing) {
        await notifier.editPlan(plan, keepVerse: _keepVerse);
      } else {
        await notifier.startPlan(plan);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (editing) {
      if (context.canPop()) context.pop();
      messenger?.showSnackBar(
        const SnackBar(content: Text('تم حفظ التعديلات')),
      );
      return;
    }
    // خطة جديدة: نروح لشاشة الخطة ونأكد للمستخدم إن الحفظ حصل.
    messenger?.showSnackBar(
      const SnackBar(content: Text('تم بدء الخطة')),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/memorization');
    }
  }

  Future<void> _endPlan() async {
    final confirmed = await confirmDeletePlan(
      context,
      message: 'هيتشال تقدمك في الخطة وسجل الأيام اللي أتممتها. مفيش رجوع.',
    );
    if (!confirmed) return;
    await ref.read(planProvider.notifier).endPlan();
    if (!mounted) return;
    if (context.canPop()) context.pop();
  }

  static String _timeValue(PlanReminder reminder) =>
      '${reminder.hour.toString().padLeft(2, '0')}:'
      '${reminder.minute.toString().padLeft(2, '0')}';

  List<PickerOption<String>> _timeOptions(PlanText text) {
    final items = <PickerOption<String>>[
      const PickerOption<String>(
        value: 'off',
        label: 'إيقاف',
        search: 'off ايقاف',
      ),
    ];
    for (var hour = 0; hour < 24; hour++) {
      for (var minute = 0; minute < 60; minute += 30) {
        final value =
            '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
        items.add(
          PickerOption<String>(
            value: value,
            label: text.time(hour, minute),
            search: value,
          ),
        );
      }
    }
    return items;
  }

  String _pageLabel(QuranIndex index, MushafEdition edition, int page) {
    final pages = edition == MushafEdition.madinah
        ? index.madinahPages
        : index.shamerliPages;
    return 'صفحة ${PlanText.ad('$page')}، '
        '${index.suraName(index.suraOf(pages[page]))}';
  }

  List<PickerOption<int>> _pageOptions(
    QuranIndex index,
    MushafEdition edition,
  ) {
    return <PickerOption<int>>[
      for (var page = edition.firstPage; page <= edition.pageCount; page++)
        PickerOption<int>(
          value: page,
          label: _pageLabel(index, edition, page),
          search: '$page',
        ),
    ];
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    final text = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(label, style: text.bodySmall?.copyWith(color: palette.textMuted)),
          const SizedBox(height: 4),
          DropdownButton<T>(
            value: value,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            items: items,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _field({required String label, required Widget child}) {
    final text = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(label, style: text.bodySmall?.copyWith(color: palette.textMuted)),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }

  Widget _versePicker({
    required QuranIndex index,
    required String label,
    required int sura,
    required int ayah,
    required ValueChanged<int> onSura,
    required ValueChanged<int> onAyah,
  }) {
    final text = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(label, style: text.bodySmall?.copyWith(color: palette.textMuted)),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 3,
              child: PickerField<int>(
                label: 'السورة',
                valueLabel: '${sura + 1}. ${index.suraName(sura)}',
                onTap: () async {
                  final picked = await showPickerSheet<int>(
                    context,
                    title: 'اختار السورة',
                    selected: sura,
                    options: <PickerOption<int>>[
                      for (var s = 0; s < 114; s++)
                        PickerOption<int>(
                          value: s,
                          label:
                              '${PlanText.ad('${s + 1}')}. ${index.suraName(s)}',
                          search: '${s + 1}',
                        ),
                    ],
                  );
                  if (picked != null) onSura(picked);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: PickerField<int>(
                label: 'الآية',
                valueLabel: PlanText.ad('$ayah'),
                onTap: () async {
                  final picked = await showPickerSheet<int>(
                    context,
                    title: 'اختار الآية',
                    selected: ayah,
                    options: <PickerOption<int>>[
                      for (var a = 1; a <= index.suraCounts[sura]; a++)
                        PickerOption<int>(
                          value: a,
                          label: PlanText.ad('$a'),
                          search: '$a',
                        ),
                    ],
                  );
                  if (picked != null) onAyah(picked);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _note(String value) {
    final text = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        value,
        style: text.bodySmall?.copyWith(color: palette.textMuted),
      ),
    );
  }
}
