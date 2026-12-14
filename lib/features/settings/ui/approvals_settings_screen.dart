import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:owner/api/models/approval_limits.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/settings_api.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';

/// «الموافقات»: what each role may do on its own, then how long an approval
/// waits for an answer, then the biometric gate.
///
/// Every cell shows the number the till actually enforces, not the number of
/// the scope being edited: «بلا حد» must never sit over a role that is really
/// capped. Three states stay apart: a number, a real zero, and no limit.
class ApprovalsSettingsScreen extends ConsumerStatefulWidget {
  const ApprovalsSettingsScreen({super.key});

  @override
  ConsumerState<ApprovalsSettingsScreen> createState() =>
      _ApprovalsSettingsScreenState();
}

class _ApprovalsSettingsScreenState
    extends ConsumerState<ApprovalsSettingsScreen> {
  ApprovalLimits? _limits;
  Map<String, dynamic>? _settings;
  Map<String, dynamic>? _savedSettings;
  final Map<int, LimitScope> _scope = {};

  /// Rows the owner changed in this session, and rows he asked to drop back to
  /// inheritance. Only these travel in the PUT besides the rows already set.
  final Set<String> _touched = {};
  final Set<String> _deleted = {};
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.future);
      final api = ref.read(settingsApiProvider);
      final limits = (await api.approvalLimits()).unwrap();
      final settings = (await api.load('approvals')).unwrap();
      if (!mounted) return;
      setState(() {
        _touched.clear();
        _deleted.clear();
        _limits = ApprovalLimits.fromJson(limits);
        _settings = Map<String, dynamic>.from(settings);
        _savedSettings = Map<String, dynamic>.from(settings);
        _loading = false;
      });
    } on Object catch (error, stack) {
      debugPrint('approvals load failed: $error\n$stack');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذر تحميل الموافقات';
      });
    }
  }

  /// Every limit change goes through [_edit] or [_resetToDefault], so the
  /// session's touched/deleted sets are the honest record of what is unsaved.
  bool get _limitsDirty => _touched.isNotEmpty || _deleted.isNotEmpty;

  bool get _settingsDirty {
    final draft = _settings;
    final saved = _savedSettings;
    if (draft == null || saved == null) return false;
    for (final key in draft.keys) {
      if (draft[key] != saved[key]) return true;
    }
    return false;
  }

  bool get _dirty => _limitsDirty || _settingsDirty;

  LimitScope _scopeOf(int roleId) => _scope[roleId] ?? LimitScope.branch;

  void _setSetting(String key, Object? value) {
    final settings = _settings;
    if (settings == null) return;
    setState(() => _settings = {...settings, key: value});
  }

  void _edit(int roleIndex, String operation, num? value) {
    final limits = _limits;
    if (limits == null) return;
    final role = limits.roles[roleIndex];
    final cell = role.limits[operation];
    if (cell == null) return;
    final scope = _scopeOf(role.roleId);
    final key = ApprovalLimits.rowKey(role.roleId, operation, scope);
    setState(() {
      _touched.add(key);
      _deleted.remove(key);
      _limits = limits.withRole(
        roleIndex,
        role.withCell(operation, cell.withValue(scope, value)),
      );
    });
  }

  /// Drops the row for the scope being edited: the cell goes back to whatever
  /// the other scope or the restaurant policy says, and the row is not sent.
  void _resetToDefault(int roleIndex, String operation) {
    final limits = _limits;
    if (limits == null) return;
    final role = limits.roles[roleIndex];
    final cell = role.limits[operation];
    if (cell == null) return;
    final scope = _scopeOf(role.roleId);
    final key = ApprovalLimits.rowKey(role.roleId, operation, scope);
    setState(() {
      _deleted.add(key);
      _touched.remove(key);
      _limits = limits.withRole(
        roleIndex,
        role.withCell(operation, cell.cleared(scope)),
      );
    });
  }

  Future<void> _save() async {
    final limits = _limits;
    final settings = _settings;
    if (limits == null || settings == null) return;
    await HapticFeedback.lightImpact();
    setState(() => _busy = true);
    try {
      final api = ref.read(settingsApiProvider);
      if (_limitsDirty) {
        final result = await api.saveApprovalLimits(
          limits.toSaveBody(touched: _touched, deleted: _deleted),
        );
        result.unwrap();
      }
      if (_settingsDirty) {
        // A key the server never set comes back null; sending it back is not
        // the same as clearing it, and this endpoint rejects null.
        final body = Map<String, dynamic>.from(settings)
          ..removeWhere((_, value) => value == null);
        final result = await api.save('approvals', body);
        result.unwrap();
      }
      if (!mounted) return;
      AppToast.show(context, 'تم حفظ الموافقات');
      await _load();
    } on Object {
      if (mounted) {
        AppToast.show(
          context,
          'مقدرناش نحفظ. اللي على الشاشة زي ما هو، جرّب تاني.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final limits = _limits;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                6,
                AppSizes.pagePadding,
                0,
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.go('/more/settings'),
                    child: Container(
                      width: 38,
                      height: 38,
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: p.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 19,
                        color: p.t1,
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'الموافقات',
                      style: context.texts.headlineSmall,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(AppSizes.pagePadding),
                      child: SkeletonBox(height: 260),
                    )
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.pagePadding),
                        child: AppErrorCard(
                          title: _error!,
                          message: 'تأكد من الاتصال وحاول تاني.',
                          retryLabel: context.l10n.retry,
                          onRetry: _load,
                        ),
                      ),
                    )
                  : limits == null
                  ? const SizedBox.shrink()
                  : _body(context, limits),
            ),
            if (!_loading && _error == null && limits != null && _dirty)
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding,
                  8,
                  AppSizes.pagePadding,
                  10,
                ),
                decoration: BoxDecoration(
                  color: p.raised,
                  border: Border(top: BorderSide(color: p.line)),
                ),
                child: SizedBox(
                  height: AppSizes.heightButton,
                  child: FilledButton(
                    onPressed: _busy ? null : _save,
                    style: FilledButton.styleFrom(backgroundColor: p.brand),
                    child: Text(
                      'حفظ',
                      style: context.texts.labelLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ApprovalLimits limits) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        10,
        AppSizes.pagePadding,
        24,
      ),
      children: [
        if (limits.roles.isEmpty)
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('مفيش أدوار لسه', style: context.texts.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'الأدوار بتيجي من إعدادات الموظفين. ضيف أدوار الأول وبعدها ترجع هنا تحدد كل دور يقدر يعمل إيه لوحده.',
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ),
        if (limits.roles.isNotEmpty)
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('حدود الأدوار', style: context.texts.titleMedium),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final operation in limits.operations)
                      Expanded(child: _columnHeader(context, operation)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'الخانة الفاضية معناها «بلا حد»: الدور مكشوف ويعمل العملية من غير موافقة. اكتب صفر لو عايز كل عملية تحتاج موافقة.',
                  style: context.texts.labelSmall,
                ),
              ],
            ),
          ),
        for (var i = 0; i < limits.roles.length; i++)
          _roleCard(context, limits, i, limits.roles[i]),
        _waitCard(context),
        _biometricCard(context),
      ],
    );
  }

  Widget _columnHeader(BuildContext context, ApprovalOperation operation) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _operationLabel(operation.operation),
            style: context.texts.titleSmall,
          ),
          const SizedBox(height: 2),
          Text(
            _operationHint(operation.operation),
            style: context.texts.labelSmall,
          ),
        ],
      ),
    );
  }

  Widget _roleCard(
    BuildContext context,
    ApprovalLimits limits,
    int index,
    RoleLimits role,
  ) {
    final p = context.palette;
    final scope = _scopeOf(role.roleId);
    final uncovered = role.limits.values.every(
      (cell) => cell.effective == null,
    );

    return AppCard(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(role.name, style: context.texts.titleMedium),
          SegmentedPicker<int>(
            margin: const EdgeInsets.only(top: 8),
            options: const [
              (value: 0, label: 'الفرع ده'),
              (value: 1, label: 'كل الفروع'),
            ],
            value: scope == LimitScope.branch ? 0 : 1,
            onChanged: (value) => setState(() {
              _scope[role.roleId] = value == 0
                  ? LimitScope.branch
                  : LimitScope.restaurant;
            }),
          ),
          if (uncovered)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'الدور ده مكشوف: مفيش أي حد متظبط، فكل العمليات بتعدي من غير موافقة.',
                style: context.texts.labelSmall?.copyWith(color: p.warnText),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final operation in limits.operations)
                Expanded(child: _cell(context, role, index, operation, scope)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    RoleLimits role,
    int index,
    ApprovalOperation operation,
    LimitScope scope,
  ) {
    final p = context.palette;
    final cell = role.limits[operation.operation];
    if (cell == null) return const SizedBox.shrink();

    final effective = cell.effective;
    final mine = cell.valueFor(scope);
    // Which scope holds the number that is in force, when it is not the one
    // being edited.
    final holder = effective == null
        ? null
        : (cell.branch.set && cell.branch.value == effective)
        ? LimitScope.branch
        : (cell.restaurant.set && cell.restaurant.value == effective)
        ? LimitScope.restaurant
        : null;
    final fromOther = holder != null && holder != scope;
    final sourceLabel = holder == LimitScope.restaurant
        ? 'من المطعم'
        : 'من الفرع';
    final explicitNone =
        (cell.branch.set && cell.branch.value == null) ||
        (cell.restaurant.set && cell.restaurant.value == null);

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CellField(
            value: effective,
            suffix: cell.unitLabel,
            hint: 'بلا حد',
            onChanged: (value) => _edit(index, operation.operation, value),
          ),
          if (fromOther)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                sourceLabel,
                style: context.texts.labelSmall?.copyWith(color: p.t2),
              ),
            )
          else if (effective == null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                explicitNone ? 'بلا حد صريح' : 'افتراضي',
                style: context.texts.labelSmall?.copyWith(color: p.t2),
              ),
            ),
          if (effective == 0)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'موافقة دايماً',
                style: context.texts.labelSmall?.copyWith(color: p.warnText),
              ),
            ),
          if (mine.set)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: GestureDetector(
                onTap: () => _resetToDefault(index, operation.operation),
                child: Text(
                  'إرجاع للافتراضي',
                  style: context.texts.labelSmall?.copyWith(
                    color: p.brand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _waitCard(BuildContext context) {
    final settings = _settings;
    if (settings == null) return const SizedBox.shrink();
    final wait = asInt(settings['approval_wait_minutes'], fallback: 5);
    return AppCard(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('مهلة الرد', style: context.texts.titleMedium),
          const SizedBox(height: 2),
          Text(
            'كام دقيقة الموافقة تستنى رد قبل ما تلغي.',
            style: context.texts.bodySmall,
          ),
          SegmentedPicker<int>(
            options: const [
              (value: 3, label: '3'),
              (value: 5, label: '5'),
              (value: 10, label: '10'),
            ],
            value: wait,
            onChanged: (value) => _setSetting('approval_wait_minutes', value),
          ),
        ],
      ),
    );
  }

  Widget _biometricCard(BuildContext context) {
    final settings = _settings;
    if (settings == null) return const SizedBox.shrink();
    final amount = asNumberOrNull(settings['biometric_threshold_amount']);
    // A biometric gate with no amount is a promise with nothing behind it: the
    // switch only reads as on when there is a real amount to gate on.
    final amountSet = amount != null && amount > 0;
    final on = asBool(settings['biometric_for_big']) && amountSet;

    return AppCard(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'البصمة للموافقات الكبيرة',
                  style: context.texts.titleMedium,
                ),
              ),
              AppSwitch(
                value: on,
                onChanged: (next) {
                  _setSetting('biometric_for_big', next);
                  if (next && !amountSet) {
                    _setSetting('biometric_threshold_amount', 500);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          _AmountRow(
            label: 'فوق مبلغ',
            value: amount,
            enabled: on,
            onChanged: (value) =>
                _setSetting('biometric_threshold_amount', value),
          ),
          Text(
            'الموافقات فوق المبلغ ده بتطلب بصمة. سيبها صفر لو مش عايزها.',
            style: context.texts.bodySmall,
          ),
        ],
      ),
    );
  }

  static String _operationLabel(String operation) => switch (operation) {
    'discount' => 'خصم',
    'void_item' => 'حذف صنف',
    'refund' => 'استرجاع',
    _ => operation,
  };

  static String _operationHint(String operation) => switch (operation) {
    'discount' => 'النسبة اللي الكاشير يخصمها لوحده',
    'void_item' => 'قيمة الأصناف اللي يشيلها بعد الكيتشن',
    'refund' => 'أكبر مبلغ يرجعه لوحده',
    _ => '',
  };
}

/// One number box. Empty means «no limit», which is not the same as zero, so
/// the box never fills itself with a 0 the owner did not type.
class _CellField extends StatefulWidget {
  const _CellField({
    required this.value,
    required this.suffix,
    required this.hint,
    required this.onChanged,
  });

  final num? value;
  final String suffix;
  final String hint;
  final ValueChanged<num?> onChanged;

  @override
  State<_CellField> createState() => _CellFieldState();
}

class _CellFieldState extends State<_CellField> {
  static String _text(num? value) {
    if (value == null) return '';
    if (value is int) return '$value';
    return value == value.roundToDouble() ? '${value.round()}' : '$value';
  }

  late final TextEditingController _controller = TextEditingController(
    text: _text(widget.value),
  );

  bool _focused = false;

  @override
  void didUpdateWidget(covariant _CellField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focused && _text(widget.value) != _controller.text) {
      _controller.text = _text(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) => _focused = focused,
      child: TextField(
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.end,
        style: context.texts.bodyMedium,
        onChanged: (text) {
          final cleaned = text.trim();
          widget.onChanged(cleaned.isEmpty ? null : num.tryParse(cleaned));
        },
        decoration: InputDecoration(
          hintText: widget.hint,
          suffixText: widget.suffix,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 10,
          ),
        ),
      ),
    );
  }
}

/// A money amount the server may not have set at all.
class _AmountRow extends StatefulWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final num? value;
  final bool enabled;
  final ValueChanged<num?> onChanged;

  @override
  State<_AmountRow> createState() => _AmountRowState();
}

class _AmountRowState extends State<_AmountRow> {
  static String _text(num? value) {
    if (value == null) return '';
    if (value is int) return '$value';
    return value.toString();
  }

  late final TextEditingController _controller = TextEditingController(
    text: _text(widget.value),
  );

  bool _focused = false;

  @override
  void didUpdateWidget(covariant _AmountRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focused && _text(widget.value) != _controller.text) {
      _controller.text = _text(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static num? _parse(String text) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return null;
    return num.tryParse(cleaned);
  }

  @override
  Widget build(BuildContext context) {
    final closed = widget.value == null || widget.value == 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.label, style: context.texts.bodyMedium),
                if (closed) Text('مقفول', style: context.texts.labelSmall),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Focus(
              onFocusChange: (focused) => _focused = focused,
              child: TextField(
                controller: _controller,
                enabled: widget.enabled,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.end,
                onChanged: (text) => widget.onChanged(_parse(text)),
                decoration: InputDecoration(
                  hintText: '0',
                  suffixText: context.l10n.currency,
                  isDense: true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
