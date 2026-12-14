import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import 'package:owner/api/settings_api.dart';
import 'package:owner/api/result.dart';

/// One owner settings section: approvals, cash, notifications or security.
/// The draft is edited locally and saved with the single save button.
class SettingsSectionScreen extends ConsumerStatefulWidget {
  const SettingsSectionScreen({super.key, required this.section});

  final String section;

  @override
  ConsumerState<SettingsSectionScreen> createState() =>
      _SettingsSectionScreenState();
}

class _SettingsSectionScreenState extends ConsumerState<SettingsSectionScreen> {
  Map<String, dynamic>? _draft;
  Map<String, dynamic>? _saved;
  List<Map<String, dynamic>> _sessions = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  bool get _dirty =>
      _draft != null && _saved != null && !_same(_draft!, _saved!);

  static bool _same(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      final other = b[entry.key];
      if (entry.value is num && other is num) {
        if ((entry.value as num).toDouble() != other.toDouble()) return false;
      } else if (entry.value != other) {
        return false;
      }
    }
    return true;
  }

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
      // Wait for the session, then read the repository so it carries the token.
      await ref.read(authControllerProvider.future);
      final repo = ref.read(settingsApiProvider);
      final data = (await repo.load(widget.section)).unwrap();
      final sessions =
          widget.section == 'security'
              ? (await repo.sessions()).unwrap()
              : const <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _draft = Map<String, dynamic>.from(data);
        _saved = Map<String, dynamic>.from(data);
        _sessions = sessions;
        _loading = false;
      });
    } on Object catch (error, stack) {
      debugPrint('settings load failed: $error\n$stack');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.l10n.settingsLoadFailed;
      });
    }
  }

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null) return;
    await HapticFeedback.lightImpact();
    setState(() => _busy = true);
    try {
      await ref
          .read(settingsApiProvider)
          .save(widget.section, Map<String, dynamic>.from(draft));
      if (!mounted) return;
      setState(() => _saved = Map<String, dynamic>.from(draft));
      AppToast.show(context, context.l10n.savedToDevices);
    } on Object {
      if (mounted) AppToast.show(context, context.l10n.toastFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    final l10n = context.l10n;
    return showConfirmSheet(
      context: context,
      title: l10n.unsavedTitle,
      body: l10n.unsavedBody,
      confirmLabel: l10n.discard,
      cancelLabel: l10n.cancel,
    );
  }

  String get _title => switch (widget.section) {
        'approvals' => context.l10n.settingsApprovals,
        'cash' => context.l10n.settingsCash,
        'notifications' => context.l10n.settingsNotifications,
        'security' => context.l10n.settingsSecurity,
        _ => context.l10n.settingsTitle,
      };

  void _set(String key, Object? value) {
    final draft = _draft;
    if (draft == null) return;
    setState(() => draft[key] = value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final draft = _draft;

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          context.go('/more/settings');
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding, 6, AppSizes.pagePadding, 24),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () async {
                      if (await _confirmDiscard() && context.mounted) {
                        context.go('/more/settings');
                      }
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: p.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.arrow_forward, size: 19, color: p.t1, textDirection: TextDirection.ltr),
                    ),
                  ),
                  Expanded(
                    child: Text(_title, style: context.texts.headlineSmall),
                  ),
                ],
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: SkeletonBox(height: 220),
                )
              else if (_error != null)
                AppErrorCard(
                  title: _error!,
                  retryLabel: l10n.retry,
                  onRetry: _load,
                )
              else if (draft != null) ...[
                ..._rows(context, draft),
                const SizedBox(height: 16),
                SizedBox(
                  height: AppSizes.heightButton,
                  child: FilledButton(
                    onPressed: _busy || !_dirty ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.brand,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusField),
                      ),
                    ),
                    child: Text(
                      l10n.saveAction,
                      style: context.texts.labelLarge
                          ?.copyWith(color: Colors.white),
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

  List<Widget> _rows(BuildContext context, Map<String, dynamic> draft) {
    final l10n = context.l10n;
    final p = context.palette;

    Widget toggleRow(String key, String label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(child: Text(label, style: context.texts.titleMedium)),
              AppSwitch(
                value: asBool(draft[key]),
                onChanged: (value) => _set(key, value),
              ),
            ],
          ),
        );

    switch (widget.section) {
      case 'approvals':
        final threshold = asInt(draft['discount_threshold_percent'], fallback: 15);
        final wait = asInt(draft['approval_wait_minutes'], fallback: 5);
        return [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l10n.discountThreshold,
                          style: context.texts.titleMedium),
                    ),
                    AppChip(label: '$threshold%', background: p.brandLight),
                  ],
                ),
                Slider(
                  value: threshold.toDouble().clamp(0, 50),
                  min: 0,
                  max: 50,
                  divisions: 10,
                  label: '$threshold%',
                  activeColor: p.brand,
                  onChanged: (value) =>
                      _set('discount_threshold_percent', value.round()),
                ),
                Text(l10n.waitMinutes, style: context.texts.bodySmall),
                SegmentedPicker<int>(
                  options: [
                    (value: 3, label: '3'),
                    (value: 5, label: '5'),
                    (value: 10, label: '10'),
                  ],
                  value: wait,
                  onChanged: (value) => _set('approval_wait_minutes', value),
                ),
              ],
            ),
          ),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                toggleRow('cancel_paid_requires_approval',
                    l10n.cancelNeedsApproval),
                toggleRow('refund_requires_approval', l10n.refundNeedsApproval),
                toggleRow('biometric_for_big', l10n.biometricForBig),
              ],
            ),
          ),
        ];
      case 'cash':
        final tolerance = asDouble(draft['shortage_tolerance'], fallback: 200);
        return [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l10n.shortageTolerance,
                          style: context.texts.titleMedium),
                    ),
                    AppChip(
                      label: '${tolerance.round()} ${l10n.currency}',
                      background: p.brandLight,
                    ),
                  ],
                ),
                Slider(
                  value: tolerance.clamp(0, 200),
                  min: 0,
                  max: 200,
                  divisions: 40,
                  label: '${tolerance.round()}',
                  activeColor: p.brand,
                  onChanged: (value) => _set('shortage_tolerance', value),
                ),
              ],
            ),
          ),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                toggleRow('blind_count', l10n.blindCount),
                toggleRow('force_day_close', l10n.forceDayClose),
              ],
            ),
          ),
        ];
      case 'notifications':
        return [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                toggleRow('shortage', l10n.notifShortage),
                toggleRow('fraud', l10n.notifFraud),
                toggleRow('device_offline', l10n.notifDeviceOffline),
                toggleRow('stock', l10n.notifStock),
                toggleRow('daily_report', l10n.notifDailyReport),
              ],
            ),
          ),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                _TimeRow(
                  label: l10n.notifDailyReport,
                  value: asString(draft['daily_report_at'], fallback: '23:00'),
                  onChanged: (value) => _set('daily_report_at', value),
                ),
                toggleRow('quiet', l10n.quietHours),
                _TimeRow(
                  label: '${l10n.quietHours} · من',
                  value: asString(draft['quiet_from'], fallback: '01:00'),
                  onChanged: (value) => _set('quiet_from', value),
                ),
                _TimeRow(
                  label: '${l10n.quietHours} · إلى',
                  value: asString(draft['quiet_to'], fallback: '08:00'),
                  onChanged: (value) => _set('quiet_to', value),
                ),
              ],
            ),
          ),
        ];
      case 'security':
        return [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsSecurity,
                    style: context.texts.titleMedium),
                const SizedBox(height: 6),
                for (final session in _sessions)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.devices_other,
                            size: 18, color: p.t2),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            asString(session['name'] ?? session['hostname'],
                                fallback: '—'),
                            style: context.texts.bodyMedium,
                          ),
                        ),
                        if (asBool(session['current']))
                          AppChip(
                            label: 'الجهاز الحالي',
                            background: p.okBg,
                            foreground: p.okText,
                          )
                        else
                          TextButton(
                            onPressed: () async {
                              try {
                                await ref
                                    .read(settingsApiProvider)
                                    .revokeSession(asString(session['id']));
                                await _load();
                              } on Object {
                                if (context.mounted) {
                                  AppToast.show(context, l10n.toastFailed);
                                }
                              }
                            },
                            child: Text(
                              l10n.discard,
                              style: context.texts.labelSmall
                                  ?.copyWith(color: p.bad),
                            ),
                          ),
                      ],
                    ),
                  ),
                Text(
                  'البصمة والقفل التلقائي وتغيير كلمة السر هتيجي مع شريحة البصمة.',
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ),
        ];
      default:
        return const [];
    }
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final parts = value.split(':');
    final time = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 0,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.texts.titleMedium)),
          GestureDetector(
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: time,
              );
              if (picked != null) {
                onChanged(
                  '${picked.hour.toString().padLeft(2, '0')}:'
                  '${picked.minute.toString().padLeft(2, '0')}',
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: p.soft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.line),
              ),
              child: Text(value, style: context.texts.titleMedium),
            ),
          ),
        ],
      ),
    );
  }
}
