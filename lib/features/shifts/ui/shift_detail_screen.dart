import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:owner/api/api_error.dart';
import 'package:owner/api/result.dart';
import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/money.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import 'package:owner/api/shifts_api.dart';
import 'package:owner/api/models/shift_session.dart';

class ShiftDetailScreen extends ConsumerStatefulWidget {
  const ShiftDetailScreen({super.key, required this.id});

  final int id;

  @override
  ConsumerState<ShiftDetailScreen> createState() => _ShiftDetailScreenState();
}

class _ShiftDetailScreenState extends ConsumerState<ShiftDetailScreen> {
  late Future<ShiftSession> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<ShiftSession> _load() async {
    // Wait for the session so the request carries the owner token.
    await ref.read(authControllerProvider.future);
    final result = (await ref.read(shiftsApiProvider).detail(widget.id)).unwrap();
    return result.shift;
  }

  void _reload() {
    setState(() => _future = _load());
  }

  Future<void> _approve() async {
    final l10n = context.l10n;
    final confirmed = await showConfirmSheet(
      context: context,
      title: l10n.shiftApproveTitle,
      body: l10n.shiftApproveBody,
      confirmLabel: l10n.actionApproveShift,
      cancelLabel: l10n.cancel,
      danger: false,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      (await ref.read(shiftsApiProvider).approve(widget.id)).unwrap();
      if (!mounted) return;
      AppToast.show(context, l10n.toastShiftApproved);
      _reload();
    } on ApiError {
      if (mounted) AppToast.show(context, l10n.toastFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestExplanation() async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      (await ref.read(shiftsApiProvider).requestExplanation(widget.id)).unwrap();
      if (mounted) AppToast.show(context, l10n.toastExplanationSent);
    } on ApiError {
      if (mounted) AppToast.show(context, l10n.toastFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestClose() async {
    final l10n = context.l10n;
    final confirmed = await showConfirmSheet(
      context: context,
      title: l10n.shiftCloseTitle,
      body: l10n.shiftCloseBody,
      confirmLabel: l10n.actionRequestClose,
      cancelLabel: l10n.cancel,
      danger: false,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      (await ref.read(shiftsApiProvider).requestClose(widget.id)).unwrap();
      if (mounted) AppToast.show(context, l10n.toastCloseRequested);
    } on ApiError {
      if (mounted) AppToast.show(context, l10n.toastFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<ShiftSession>(
          future: _future,
          builder: (context, snapshot) {
            final shift = snapshot.data;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding, 6, AppSizes.pagePadding, 24),
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.go('/more/shifts'),
                      child: Container(
                        width: 38,
                        height: 38,
                        margin: const EdgeInsetsDirectional.only(end: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: p.line),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child:
                            Icon(Icons.arrow_forward, size: 19, color: p.t1, textDirection: TextDirection.ltr),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        shift?.cashier ?? l10n.shiftsTitle,
                        style: context.texts.headlineSmall,
                      ),
                    ),
                  ],
                ),
                if (snapshot.hasError)
                  AppErrorCard(
                    title: l10n.shiftsLoadFailed,
                    retryLabel: l10n.retry,
                    onRetry: () => setState(() {}),
                  )
                else if (shift == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: SkeletonBox(height: 200),
                  )
                else ...[
                  _DifferenceCard(shift: shift),
                  AppCard(
                    child: Column(
                      children: [
                        _Row(
                          label: l10n.shiftCashIn,
                          value: shift.cashIn,
                          currency: l10n.currency,
                        ),
                        _Row(
                          label: l10n.shiftCashSales,
                          value: shift.cashSales,
                          currency: l10n.currency,
                        ),
                        _Row(
                          label: l10n.shiftCashOut,
                          value: shift.cashOut,
                          currency: l10n.currency,
                          negative: true,
                        ),
                        const Divider(height: 16),
                        _Row(
                          label: l10n.shiftExpected,
                          value: shift.expected,
                          currency: l10n.currency,
                          bold: true,
                        ),
                        if (shift.counted != null)
                          _Row(
                            label: l10n.shiftCounted,
                            value: shift.counted!,
                            currency: l10n.currency,
                            bold: true,
                          ),
                        _Row(
                          label: l10n.shiftOrders,
                          text: '${shift.orders}',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (!shift.isOpen && !shift.approved)
                    SizedBox(
                      height: AppSizes.heightButton,
                      child: FilledButton(
                        onPressed: _busy ? null : _approve,
                        style: FilledButton.styleFrom(
                          backgroundColor: p.brand,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSizes.radiusField),
                          ),
                        ),
                        child: Text(
                          l10n.actionApproveShift,
                          style: context.texts.labelLarge
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: AppSizes.heightButton,
                          child: OutlinedButton(
                            onPressed: _busy ? null : _requestExplanation,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: p.line),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    AppSizes.radiusField),
                              ),
                            ),
                            child: Text(
                              l10n.actionRequestExplanation,
                              style: context.texts.labelLarge
                                  ?.copyWith(color: p.t1),
                            ),
                          ),
                        ),
                      ),
                      if (shift.isOpen) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: AppSizes.heightButton,
                            child: OutlinedButton(
                              onPressed: _busy ? null : _requestClose,
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: p.line),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      AppSizes.radiusField),
                                ),
                              ),
                              child: Text(
                                l10n.actionRequestClose,
                                style: context.texts.labelLarge
                                    ?.copyWith(color: p.t1),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DifferenceCard extends StatelessWidget {
  const _DifferenceCard({required this.shift});

  final ShiftSession shift;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final difference = shift.difference;

    if (difference == null) {
      return AppCard(
        child: Row(
          children: [
            Icon(Icons.timelapse, size: 22, color: p.brand),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${l10n.shiftsOpen} · ${l10n.shiftExpected} '
                '${shift.expected.formatted} ${l10n.currency}',
                style: context.texts.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }

    final shortage = difference.piastres > 0;
    final matched = difference.piastres == 0;
    final color = matched
        ? p.okText
        : shortage
            ? p.badText
            : p.okText;
    final background = matched
        ? p.okBg
        : shortage
            ? p.badBg
            : p.okBg;

    return AppCard(
      color: background,
      borderColor: background,
      child: Row(
        children: [
          Icon(
            matched
                ? Icons.check_circle_outline
                : shortage
                    ? Icons.error_outline
                    : Icons.trending_up,
            size: 24,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  matched
                      ? l10n.shiftMatch
                      : shortage
                          ? l10n.shiftShortage(
                              '${difference.formatted} ${l10n.currency}')
                          : l10n.shiftSurplus(
                              '${Money(-difference.piastres).formatted} ${l10n.currency}'),
                  style: context.texts.titleMedium?.copyWith(color: color),
                ),
                if (shift.withinTolerance && shortage)
                  Text(
                    l10n.withinTolerance,
                    style: context.texts.bodySmall?.copyWith(color: color),
                  ),
              ],
            ),
          ),
          if (shift.approved)
            AppChip(
              label: l10n.statusApproved,
              background: p.okBg,
              foreground: p.okText,
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    this.value,
    this.text,
    this.currency,
    this.negative = false,
    this.bold = false,
  });

  final String label;
  final Money? value;
  final String? text;
  final String? currency;
  final bool negative;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold ? context.texts.titleMedium : context.texts.bodyMedium;
    final display = text ??
        '${negative ? '-' : ''}${value?.formatted ?? '—'}'
            '${currency == null ? '' : ' $currency'}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(display, style: style),
          ),
        ],
      ),
    );
  }
}
