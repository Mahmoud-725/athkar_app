import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/arabic_digits.dart';

/// اختيار واحد في شيت الاختيار.
class PickerOption<T> {
  const PickerOption({
    required this.value,
    required this.label,
    this.search,
  });

  final T value;
  final String label;

  /// نص البحث (بالإنجليزي كمان) لو مختلف عن اللابل.
  final String? search;
}

/// شيت اختيار بنص الشاشة وبحث، بدل القوايم المنسدلة الطويلة.
///
/// بيستخدم في أي قائمة طويلة (السور، الآيات، الصفحات، المواعيد).
Future<T?> showPickerSheet<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> options,
  T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.5,
    ),
    builder: (context) => _PickerSheet<T>(
      title: title,
      options: options,
      selected: selected,
    ),
  );
}

class _PickerSheet<T> extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<PickerOption<T>> options;
  final T? selected;

  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _normalize(String value) => ArabicDigits.parse(value).trim();

  List<PickerOption<T>> get _filtered {
    if (_query.trim().isEmpty) return widget.options;
    final query = _query.trim();
    final queryNumber = _normalize(query);
    return widget.options.where((option) {
      if (option.label.contains(query)) return true;
      final haystack = '${option.search ?? ''} ${_normalize(option.label)}';
      if (queryNumber.isNotEmpty && haystack.contains(queryNumber)) return true;
      return false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final text = Theme.of(context).textTheme;
    final filtered = _filtered;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: <Widget>[
                Text(widget.title, style: text.titleMedium),
                const Spacer(),
                Text(
                  '${ArabicDigits.format('${filtered.length}')} من '
                  '${ArabicDigits.format('${widget.options.length}')}',
                  style: text.labelSmall?.copyWith(color: palette.textMuted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _controller,
              autofocus: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'ابحث بالاسم أو الرقم',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          const SizedBox(height: 6),
          Flexible(
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'مفيش نتيجة',
                      style: text.bodyMedium?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    // الشيت بيتفتح على navigator التبويب، يعني تحت الشريط العائم
                    // مش فوقه، فلازم نحسب مساحة الشريط + inset النظام هنا.
                    padding: EdgeInsets.only(
                      bottom: AppLayout.navBarSpace(context) + AppSpacing.sm,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final option = filtered[index];
                      final isSelected = option.value == widget.selected;
                      return ListTile(
                        dense: true,
                        selected: isSelected,
                        title: Text(option.label),
                        trailing: isSelected
                            ? Icon(Icons.check, size: 18, color: palette.gold)
                            : null,
                        onTap: () => Navigator.of(context).pop(option.value),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// خانة اختيار: بتعرض القيمة الحالية وتفتح الشيت لما تتضغط.
class PickerField<T> extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.onTap,
  });

  final String label;
  final String valueLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(label, style: text.bodySmall?.copyWith(color: palette.textMuted)),
          const SizedBox(height: 4),
          Material(
            color: palette.cardHigh,
            borderRadius: BorderRadius.circular(AppRadius.button),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.button),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        valueLabel,
                        style: text.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.expand_more,
                      size: 20,
                      color: palette.textMuted,
                    ),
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
