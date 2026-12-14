import 'package:material_ui/material_ui.dart';

import '../../../core/ui/tokens.dart';
import '../controllers/calls_controller.dart';

/// The custom period sheet: two dates, a day count, and an apply button that
/// stays disabled until the range is valid.
///
/// The endpoint takes one request per range and caps it at 92 days, so the cap
/// is checked here instead of letting the server reject it.
Future<CallsCustomRange?> showCallsRangeSheet({
  required BuildContext context,
  CallsCustomRange? initial,
}) {
  return showModalBottomSheet<CallsCustomRange>(
    context: context,
    backgroundColor: context.palette.raised,
    isScrollControlled: true,
    builder: (context) => _CallsRangeSheet(initial: initial),
  );
}

class _CallsRangeSheet extends StatefulWidget {
  const _CallsRangeSheet({this.initial});

  final CallsCustomRange? initial;

  @override
  State<_CallsRangeSheet> createState() => _CallsRangeSheetState();
}

class _CallsRangeSheetState extends State<_CallsRangeSheet> {
  DateTime? _from;
  DateTime? _to;

  @override
  void initState() {
    super.initState();
    _from = widget.initial?.from;
    _to = widget.initial?.to;
  }

  static DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _pick({required bool isFrom}) async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? today,
      firstDate: DateTime(today.year - 2, today.month, today.day),
      lastDate: today,
      helpText: isFrom ? 'من تاريخ' : 'إلى تاريخ',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _from = picked;
        // Keep the range valid: a start after the end moves the end with it.
        if (_to != null && _to!.isBefore(picked)) _to = picked;
      } else {
        _to = picked;
        if (_from != null && _from!.isAfter(picked)) _from = picked;
      }
    });
  }

  int? get _days {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return null;
    return to.difference(from).inDays + 1;
  }

  CallsCustomRange? get _range {
    final from = _from;
    final to = _to;
    final days = _days;
    if (from == null || to == null || days == null) return null;
    if (days < 1 || days > CallsCustomRange.maxDays) return null;
    return CallsCustomRange(from: from, to: to);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final days = _days;
    final tooLong = days != null && days > CallsCustomRange.maxDays;
    final range = _range;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('فترة مخصصة', style: context.texts.titleMedium),
            const SizedBox(height: 4),
            Text(
              'اختار يوم البداية ويوم النهاية، بحد أقصى ${CallsCustomRange.maxDays} يوم في المرة الواحدة.',
              style: context.texts.bodySmall?.copyWith(color: p.t2),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _DateField(
                    label: 'من',
                    value: _from,
                    onTap: () => _pick(isFrom: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateField(
                    label: 'إلى',
                    value: _to,
                    onTap: () => _pick(isFrom: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (days == null)
              Text(
                'لسه مختارش التاريخين',
                style: context.texts.bodySmall?.copyWith(color: p.t2),
              )
            else if (tooLong)
              Text(
                'المدى $days يوم، والحد الأقصى ${CallsCustomRange.maxDays} يوم',
                style: context.texts.bodySmall?.copyWith(color: p.bad),
              )
            else
              Text(
                '$days يوم',
                style: context.texts.bodySmall?.copyWith(color: p.t2),
              ),
            const SizedBox(height: 16),
            SizedBox(
              height: AppSizes.heightButton,
              child: FilledButton(
                onPressed: range == null
                    ? null
                    : () => Navigator.of(context).pop(range),
                style: FilledButton.styleFrom(
                  backgroundColor: p.brand,
                  disabledBackgroundColor: p.soft,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusField),
                  ),
                ),
                child: Text(
                  'تطبيق',
                  style: context.texts.labelLarge?.copyWith(
                    color: range == null ? p.t2 : Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _shortDate(DateTime value) => '${value.day}/${value.month}';

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: p.soft,
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.texts.labelSmall?.copyWith(color: p.t2)),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.event_outlined, size: 15, color: p.t2),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value == null
                        ? 'اختار تاريخ'
                        : '\u2066${value!.day}/${value!.month}/${value!.year}\u2069',
                    style: context.texts.bodyMedium?.copyWith(
                      color: value == null ? p.t2 : p.t1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The chip that shows the active custom range under the period picker.
class CallsRangeChip extends StatelessWidget {
  const CallsRangeChip({
    super.key,
    required this.range,
    required this.onEdit,
    required this.onClear,
  });

  final CallsCustomRange range;
  final VoidCallback onEdit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onEdit,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: p.soft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.event_outlined, size: 15, color: p.t2),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '\u2066${_shortDate(range.from)}\u2069 – \u2066${_shortDate(range.to)}\u2069',
                      style: context.texts.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.expand_more_rounded, size: 16, color: p.t2),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onClear,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.soft,
              shape: BoxShape.circle,
              border: Border.all(color: p.line),
            ),
            child: Icon(Icons.close_rounded, size: 16, color: p.t2),
          ),
        ),
      ],
    );
  }
}
