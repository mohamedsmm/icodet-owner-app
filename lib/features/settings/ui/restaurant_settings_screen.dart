import 'package:flutter/services.dart' show HapticFeedback;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/models/session.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';

import 'package:owner/api/settings_api.dart';

/// Restaurant, tax, receipt and branch settings.
///
/// Each tab is one endpoint (`/pos/restaurant`, `/pos/tax-settings`,
/// `/receipt-settings`, `/pos/branches`) with its own draft and save button.
class RestaurantSettingsScreen extends ConsumerStatefulWidget {
  const RestaurantSettingsScreen({super.key});

  @override
  ConsumerState<RestaurantSettingsScreen> createState() =>
      _RestaurantSettingsScreenState();
}

class _RestaurantSettingsScreenState
    extends ConsumerState<RestaurantSettingsScreen> {
  // The receipt has its own screen now (/more/settings/receipt); editing it in
  // two places let one save overwrite the other.
  static const _tabs = ['info', 'tax', 'branches'];

  int _tab = 0;
  bool _busy = false;
  final Map<String, Map<String, dynamic>> _draft = {};
  final Map<String, Map<String, dynamic>> _saved = {};
  final Map<String, bool> _mocked = {};
  final Set<String> _loading = {};
  final Map<String, String> _errors = {};
  List<Branch> _branches = const [];

  String get _current => _tabs[_tab];

  @override
  void initState() {
    super.initState();
    _load(_current);
  }

  Future<void> _load(String tab, {bool force = false}) async {
    if (_loading.contains(tab)) return;
    if (!force && tab != 'branches' && _draft.containsKey(tab)) return;
    setState(() {
      _loading.add(tab);
      _errors.remove(tab);
    });
    try {
      // Wait for the session so the request carries the token.
      await ref.read(authControllerProvider.future);
      final api = ref.read(settingsApiProvider);
      if (tab == 'branches') {
        final list = (await api.branches()).unwrap();
        if (!mounted) return;
        setState(() {
          _branches = list;
          _loading.remove(tab);
        });
        return;
      }
      final OwnerResult result;
      if (tab == 'info') {
        result = (await api.restaurant()).unwrap();
      } else if (tab == 'tax') {
        result = (await api.taxSettings()).unwrap();
      } else {
        result = (await api.receiptSettings()).unwrap();
      }
      var data = result.data;
      if (tab == 'info' && data['restaurant'] is Map) {
        data = Map<String, dynamic>.from(data['restaurant'] as Map);
      }
      if (!mounted) return;
      setState(() {
        _draft[tab] = Map<String, dynamic>.from(data);
        _saved[tab] = Map<String, dynamic>.from(data);
        _mocked[tab] = result.mocked;
        _loading.remove(tab);
      });
    } on Object catch (error, stack) {
      debugPrint('restaurant settings load failed: $error\n$stack');
      if (!mounted) return;
      setState(() {
        _loading.remove(tab);
        _errors[tab] = context.l10n.settingsLoadFailed;
      });
    }
  }

  static Object? _sort(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()..sort();
      return {for (final key in keys) key: _sort(value[key])};
    }
    if (value is List) return value.map(_sort).toList();
    return value;
  }

  /// Any tab with unsaved edits counts: the back arrow leaves the whole screen.
  bool get _anyDirty => _tabs.any(_dirty);

  /// Leaving with unsaved edits asks first. The back arrow used to drop every
  /// draft on this screen without a word.
  Future<void> _leave() async {
    if (_anyDirty) {
      final l10n = context.l10n;
      final leave = await showConfirmSheet(
        context: context,
        title: l10n.unsavedTitle,
        body: l10n.unsavedBody,
        confirmLabel: l10n.discard,
        cancelLabel: l10n.cancel,
      );
      if (!leave || !mounted) return;
    }
    if (mounted) context.go('/more/settings');
  }

  bool _dirty(String tab) {
    final draft = _draft[tab];
    final saved = _saved[tab];
    if (draft == null || saved == null) return false;
    return jsonEncode(_sort(draft)) != jsonEncode(_sort(saved));
  }

  /// Only the fields the endpoint accepts; anything else comes back 422.
  Map<String, dynamic> _payload(String tab, Map<String, dynamic> draft) {
    if (tab == 'info') {
      const keys = [
        'name',
        'address',
        'phone_number',
        'phone_code',
        'email',
        'timezone',
        'date_format',
        'time_format',
        'show_veg',
        'show_halal',
      ];
      return {
        for (final key in keys)
          if (draft.containsKey(key)) key: draft[key],
      };
    }
    if (tab == 'tax') {
      const keys = ['tax_mode', 'tax_inclusive', 'include_charges_in_tax_base'];
      return {
        for (final key in keys)
          if (draft.containsKey(key)) key: draft[key],
      };
    }
    return {
      for (final entry in draft.entries)
        if (entry.key.startsWith('show_') ||
            entry.key == 'footer_text' ||
            entry.key == 'receipt_languages' ||
            entry.key == 'receipt_extras')
          entry.key: entry.value,
    };
  }

  Future<void> _save() async {
    final tab = _current;
    final draft = _draft[tab];
    if (draft == null) return;
    await HapticFeedback.lightImpact();
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.future);
      final api = ref.read(settingsApiProvider);
      final body = _payload(tab, draft);
      switch (tab) {
        case 'info':
          (await api.saveRestaurant(body)).unwrap();
        case 'tax':
          (await api.saveTaxSettings(body)).unwrap();
        default:
          (await api.saveReceiptSettings(body)).unwrap();
      }
      if (!mounted) return;
      setState(() => _saved[tab] = Map<String, dynamic>.from(draft));
      AppToast.show(context, context.l10n.savedToDevices);
    } on Object catch (error) {
      debugPrint('restaurant settings save failed: $error');
      if (mounted) AppToast.show(context, context.l10n.toastFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _set(String key, Object? value) {
    final draft = _draft[_current];
    if (draft == null) return;
    setState(() => draft[key] = value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final tab = _current;
    final draft = _draft[tab];
    final labels = [l10n.rsTabInfo, l10n.rsTabTax, l10n.rsTabBranches];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              6,
              AppSizes.pagePadding,
              24,
            ),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: _leave,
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
                      l10n.settingsRestaurant,
                      style: context.texts.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ChipsRow(
                labels: labels,
                selected: labels[_tab],
                onSelected: (value) {
                  final index = labels.indexOf(value);
                  if (index == _tab) return;
                  setState(() => _tab = index);
                  _load(_tabs[index]);
                },
              ),
              const SizedBox(height: 12),
              // One editor for the receipt: this row opens it instead of a tab.
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: ListRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'إعدادات الشيك',
                  meta: 'شكل الإيصال والرسائل المطبوعة',
                  onTap: () => context.go('/more/settings/receipt'),
                ),
              ),
              const SizedBox(height: 12),
              if (_loading.contains(tab))
                const SkeletonBox(height: 240)
              else if (_errors[tab] != null)
                AppErrorCard(
                  title: _errors[tab]!,
                  retryLabel: l10n.retry,
                  onRetry: () => _load(tab, force: true),
                )
              else if (tab == 'branches')
                ..._branchesBody(context)
              else if (draft != null) ...[
                if (_mocked[tab] ?? false)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AppChip(
                        label: l10n.mockDataBadge,
                        background: p.warnBg,
                        foreground: p.warnText,
                        icon: Icons.science_outlined,
                      ),
                    ),
                  ),
                ..._form(context, tab, draft),
                const SizedBox(height: 16),
                SizedBox(
                  height: AppSizes.heightButton,
                  child: FilledButton(
                    onPressed: _busy || !_dirty(tab) ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.brand,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusField,
                        ),
                      ),
                    ),
                    child: Text(
                      l10n.saveAction,
                      style: context.texts.labelLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- forms

  Widget _label(String text) => Text(text, style: context.texts.bodySmall);

  Widget _text({
    required String label,
    required String key,
    required Map<String, dynamic> draft,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboard,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(label),
        const SizedBox(height: 6),
        _Field(
          initialValue: asString(draft[key]),
          hint: hint,
          maxLines: maxLines,
          keyboard: keyboard,
          onChanged: (value) => _set(key, value),
        ),
      ],
    );
  }

  Widget _toggle(
    String label,
    String key,
    Map<String, dynamic> draft, {
    ValueChanged<bool>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.texts.titleMedium)),
          AppSwitch(
            value: asBool(draft[key]),
            onChanged: onChanged ?? (value) => _set(key, value),
          ),
        ],
      ),
    );
  }

  Widget _readOnly(String label, String value) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.texts.bodyMedium)),
          AppChip(label: value, background: p.soft),
        ],
      ),
    );
  }

  List<Widget> _form(
    BuildContext context,
    String tab,
    Map<String, dynamic> draft,
  ) {
    final l10n = context.l10n;
    if (tab == 'info') {
      return [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _text(
                label: l10n.rsName,
                key: 'name',
                draft: draft,
                keyboard: TextInputType.name,
              ),
              const SizedBox(height: 12),
              _text(
                label: l10n.rsAddress,
                key: 'address',
                draft: draft,
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              _label(l10n.rsPhone),
              const SizedBox(height: 6),
              Row(
                children: [
                  SizedBox(
                    width: 74,
                    child: _Field(
                      initialValue: asString(draft['phone_code']),
                      keyboard: TextInputType.number,
                      onChanged: (value) => _set('phone_code', value),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Field(
                      initialValue: asString(draft['phone_number']),
                      keyboard: TextInputType.phone,
                      onChanged: (value) => _set('phone_number', value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _text(
                label: l10n.rsEmail,
                key: 'email',
                draft: draft,
                keyboard: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _text(label: l10n.rsTimezone, key: 'timezone', draft: draft),
            ],
          ),
        ),
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _label(l10n.rsDateFormat),
              const SizedBox(height: 6),
              SegmentedPicker<String>(
                options: _choices(draft['date_format'], const [
                  'd/m/Y',
                  'Y-m-d',
                  'd M Y',
                ]).map((value) => (value: value, label: value)).toList(),
                value: asString(draft['date_format'], fallback: 'd/m/Y'),
                onChanged: (value) => _set('date_format', value),
              ),
              const SizedBox(height: 12),
              _label(l10n.rsTimeFormat),
              const SizedBox(height: 6),
              SegmentedPicker<String>(
                options: _choices(draft['time_format'], const ['12', '24']).map(
                  (value) {
                    return (value: value, label: value == '24' ? '24h' : '12h');
                  },
                ).toList(),
                value: asString(draft['time_format'], fallback: '12'),
                onChanged: (value) => _set('time_format', value),
              ),
            ],
          ),
        ),
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              _toggle(l10n.rsShowVeg, 'show_veg', draft),
              _toggle(l10n.rsShowHalal, 'show_halal', draft),
            ],
          ),
        ),
      ];
    }

    if (tab == 'tax') {
      final p = context.palette;
      return [
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              _readOnly(l10n.rsTaxPercent, '${_num(draft['tax_percent'])}%'),
              _readOnly(
                l10n.rsServicePercent,
                '${_num(draft['service_charge_percent'])}%',
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l10n.rsReadOnly,
                    style: context.texts.bodySmall?.copyWith(color: p.t2),
                  ),
                ),
              ),
            ],
          ),
        ),
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _label(l10n.rsTaxMode),
              const SizedBox(height: 6),
              SegmentedPicker<String>(
                options:
                    _choices(draft['tax_mode'], const [
                          'inclusive',
                          'exclusive',
                        ])
                        .map(
                          (value) => (
                            value: value,
                            label: switch (value) {
                              'inclusive' => l10n.rsTaxModeInclusive,
                              'exclusive' => l10n.rsTaxModeExclusive,
                              _ => value,
                            },
                          ),
                        )
                        .toList(),
                value: asString(draft['tax_mode'], fallback: 'inclusive'),
                onChanged: (value) => _set('tax_mode', value),
              ),
            ],
          ),
        ),
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              _toggle(l10n.rsTaxInclusive, 'tax_inclusive', draft),
              _toggle(
                l10n.rsIncludeCharges,
                'include_charges_in_tax_base',
                draft,
              ),
            ],
          ),
        ),
      ];
    }

    // Receipt: the endpoint returns show_* flags plus a nested extras object,
    // so the form is rendered from the payload instead of a fixed field list.
    final extras = draft['receipt_extras'];
    return [
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            for (final entry in draft.entries)
              if (entry.key.startsWith('show_') && entry.value is bool)
                _toggle(_receiptLabel(context, entry.key), entry.key, draft),
          ],
        ),
      ),
      AppCard(
        margin: const EdgeInsets.only(top: AppSizes.cardGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text(
              label: l10n.rsFooter,
              key: 'footer_text',
              draft: draft,
              maxLines: 4,
            ),
            const SizedBox(height: 12),
            _text(
              label: l10n.rsLanguages,
              key: 'receipt_languages',
              draft: draft,
              hint: 'ar, en',
            ),
          ],
        ),
      ),
      if (extras is Map)
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(l10n.rsExtras, style: context.texts.titleMedium),
              ),
              for (final entry in extras.entries)
                if (entry.value is bool)
                  _toggle(
                    _receiptLabel(context, entry.key.toString()),
                    'receipt_extras',
                    draft,
                    onChanged: (value) => setState(
                      () => (draft['receipt_extras'] as Map)[entry.key] = value,
                    ),
                  )
                else if (entry.key.toString() == 'qr')
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _label(l10n.rsQr),
                        const SizedBox(height: 6),
                        SegmentedPicker<String>(
                          options: [
                            (value: 'none', label: l10n.rsQrNone),
                            (value: 'menu', label: l10n.rsQrMenu),
                            (value: 'payment', label: l10n.rsQrPayment),
                          ],
                          value: asString(entry.value, fallback: 'none'),
                          onChanged: (value) => setState(
                            () => (draft['receipt_extras'] as Map)[entry.key] =
                                value,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _label(_receiptLabel(context, entry.key.toString())),
                        const SizedBox(height: 6),
                        _Field(
                          initialValue: entry.value is List
                              ? (entry.value as List).join('، ')
                              : asString(entry.value),
                          onChanged: (value) => setState(
                            () => (draft['receipt_extras'] as Map)[entry.key] =
                                entry.value is List
                                ? value
                                      .split('،')
                                      .map((part) => part.trim())
                                      .where((part) => part.isNotEmpty)
                                      .toList()
                                : value,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _branchesBody(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final session = ref.watch(authControllerProvider).value;
    return [
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            for (final branch in _branches)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Icon(Icons.storefront_outlined, size: 18, color: p.t2),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        branch.name,
                        style: context.texts.titleMedium,
                      ),
                    ),
                    if (session?.branchId == branch.id) ...[
                      AppChip(
                        label: l10n.branchCurrent,
                        background: p.brandLight,
                        foreground: p.brandDark,
                      ),
                      const SizedBox(width: 6),
                      // PUT /platform/branch has no id: it edits the signed-in
                      // user's own branch, so only that row is editable.
                      TextButton(
                        onPressed: () => _editBranch(branch),
                        child: Text(
                          l10n.branchEditCurrent,
                          style: context.texts.labelSmall?.copyWith(
                            color: p.brandDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (_branches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  l10n.branchesEmpty,
                  style: context.texts.bodyMedium,
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Future<void> _editBranch(Branch branch) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BranchEditSheet(branch: branch),
    );
    if (saved == true) await _load('branches');
  }

  // -------------------------------------------------------------- helpers

  static List<String> _choices(Object? current, List<String> options) {
    final value = current?.toString();
    if (value == null || value.isEmpty || options.contains(value)) {
      return options;
    }
    return [value, ...options];
  }

  static String _num(Object? value) {
    if (value is num) {
      return value == value.roundToDouble()
          ? value.round().toString()
          : value.toString();
    }
    return value?.toString() ?? '0';
  }

  static const Map<String, String> _arLabels = {
    'show_logo': 'إظهار الشعار',
    'show_qr': 'إظهار كود QR',
    'show_cashier': 'إظهار اسم الكاشير',
    'show_table': 'إظهار رقم الترابيزة',
    'show_tax_number': 'إظهار الرقم الضريبي',
    'show_address': 'إظهار عنوان المطعم',
    'show_phone': 'إظهار رقم الهاتف',
    'show_order_number': 'إظهار رقم الطلب',
    'show_time': 'إظهار وقت الطلب',
    'show_customer': 'إظهار اسم العميل',
    'show_order_type': 'إظهار نوع الطلب',
    'show_discount': 'إظهار الخصم',
    'show_total': 'إظهار الإجمالي',
    'greeting': 'سطر ترحيبي',
    'savings': 'إظهار التوفير',
    'best_seller': 'الأكثر مبيعًا',
    'signature': 'توقيع الكاشير',
    'daily_lines': 'سطور اليوم',
    'coupon': 'كوبون الخصم',
    'loyalty': 'برنامج النقاط',
    'qr': 'كود QR على الإيصال',
  };

  static String _receiptLabel(BuildContext context, String key) {
    if (Localizations.localeOf(context).languageCode == 'ar') {
      final label = _arLabels[key];
      if (label != null) return label;
    }
    return _humanize(key);
  }

  static String _humanize(String key) {
    final text = key.replaceAll('_', ' ').trim();
    return text.isEmpty ? key : text[0].toUpperCase() + text.substring(1);
  }
}

/// A text field that keeps its own controller, so a loaded draft seeds it once.
class _Field extends StatefulWidget {
  const _Field({
    required this.initialValue,
    required this.onChanged,
    this.hint,
    this.maxLines = 1,
    this.keyboard,
  });

  final String initialValue;
  final ValueChanged<String> onChanged;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboard;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboard,
      onChanged: widget.onChanged,
      style: context.texts.bodyLarge,
      decoration: InputDecoration(hintText: widget.hint),
    );
  }
}

/// Edits the signed-in user's branch through `PUT /platform/branch`.
///
/// The branch list only carries id/name, so address, CR and VAT start empty and
/// are sent only when filled in.
class _BranchEditSheet extends ConsumerStatefulWidget {
  const _BranchEditSheet({required this.branch});

  final Branch branch;

  @override
  ConsumerState<_BranchEditSheet> createState() => _BranchEditSheetState();
}

class _BranchEditSheetState extends ConsumerState<_BranchEditSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.branch.name,
  );
  final TextEditingController _address = TextEditingController();
  final TextEditingController _cr = TextEditingController();
  final TextEditingController _vat = TextEditingController();
  bool _busy = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  /// `GET /platform/config` answers with the object itself (no data wrapper):
  /// branch.name/address plus restaurant.cr_number/vat_number fill the sheet.
  Future<void> _loadConfig() async {
    try {
      await ref.read(authControllerProvider.future);
      final data = (await ref.read(settingsApiProvider).platformConfig())
          .unwrap();
      final branch = data['branch'] is Map
          ? Map<String, dynamic>.from(data['branch'] as Map)
          : const <String, dynamic>{};
      final restaurant = data['restaurant'] is Map
          ? Map<String, dynamic>.from(data['restaurant'] as Map)
          : const <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        if (_name.text.trim().isEmpty) {
          _name.text = asString(branch['name'], fallback: widget.branch.name);
        }
        if (_address.text.trim().isEmpty) {
          _address.text = asString(branch['address']);
        }
        if (_cr.text.trim().isEmpty) {
          _cr.text = asString(restaurant['cr_number']);
        }
        if (_vat.text.trim().isEmpty) {
          _vat.text = asString(
            restaurant['vat_number'] ?? restaurant['tax_number'],
          );
        }
        _loading = false;
      });
    } on Object catch (error) {
      debugPrint('branch config load failed: $error');
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _cr.dispose();
    _vat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    if (name.isEmpty) {
      AppToast.show(context, l10n.branchNameLabel);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.future);
      final body = <String, dynamic>{
        'name': name,
        if (_address.text.trim().isNotEmpty) 'address': _address.text.trim(),
        if (_cr.text.trim().isNotEmpty) 'cr_number': _cr.text.trim(),
        if (_vat.text.trim().isNotEmpty) 'vat_number': _vat.text.trim(),
      };
      (await ref.read(settingsApiProvider).saveBranch(body)).unwrap();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      AppToast.show(context, l10n.savedToDevices);
    } on Object catch (error) {
      debugPrint('branch save failed: $error');
      if (mounted) {
        setState(() => _busy = false);
        AppToast.show(context, l10n.toastFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusSheet),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            20 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.branchEditTitle,
                      style: context.texts.titleMedium,
                    ),
                  ),
                  if (_loading)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.t2,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(l10n.branchNameLabel, style: context.texts.bodySmall),
              const SizedBox(height: 6),
              TextField(
                controller: _name,
                style: context.texts.bodyLarge,
                decoration: const InputDecoration(),
              ),
              const SizedBox(height: 12),
              Text(l10n.branchAddressLabel, style: context.texts.bodySmall),
              const SizedBox(height: 6),
              TextField(
                controller: _address,
                style: context.texts.bodyLarge,
                maxLines: 2,
                decoration: const InputDecoration(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.branchCrLabel,
                          style: context.texts.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _cr,
                          keyboardType: TextInputType.number,
                          style: context.texts.bodyLarge,
                          decoration: const InputDecoration(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.branchVatLabel,
                          style: context.texts.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _vat,
                          keyboardType: TextInputType.number,
                          style: context.texts.bodyLarge,
                          decoration: const InputDecoration(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: AppSizes.heightButton,
                child: FilledButton(
                  onPressed: _busy ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusField),
                    ),
                  ),
                  child: Text(
                    l10n.saveAction,
                    style: context.texts.labelLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
