import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:owner/api/api_error.dart';
import 'package:owner/api/result.dart';
import '../../../core/biometrics.dart';
import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import 'package:owner/api/settings_api.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/approvals_controller.dart';
import 'package:owner/api/models/approval_request.dart';

class ApprovalsScreen extends ConsumerStatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  ConsumerState<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends ConsumerState<ApprovalsScreen> {
  Timer? _poll;

  /// Requests already being decided, so a double tap cannot send twice.
  final Set<String> _deciding = {};

  /// The owner's `biometric_for_big` setting. Defaults to on (fail closed)
  /// until the setting loads.
  bool _biometricForBig = true;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) ref.read(approvalsControllerProvider.notifier).refresh();
    });
    _loadBiometricSetting();
  }

  Future<void> _loadBiometricSetting() async {
    try {
      await ref.read(authControllerProvider.future);
      final data =
          (await ref.read(settingsApiProvider).load('approvals')).unwrap();
      if (!mounted) return;
      setState(() => _biometricForBig = asBool(data['biometric_for_big'], fallback: true));
    } on Object catch (error) {
      debugPrint('biometric setting load failed: $error');
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _decide(ApprovalRequest request, {required bool approve}) async {
    if (_deciding.contains(request.uuid)) return;
    final l10n = context.l10n;
    setState(() => _deciding.add(request.uuid));
    try {
      await _runDecision(request, approve: approve, l10n: l10n);
    } finally {
      if (mounted) setState(() => _deciding.remove(request.uuid));
    }
  }

  Future<void> _runDecision(
    ApprovalRequest request, {
    required bool approve,
    required AppL10n l10n,
  }) async {
    var biometric = false;
    if (request.needsBiometric && _biometricForBig) {
      // Ask the device first; fall back to a plain confirmation only when the
      // phone has no biometrics enrolled or no credentials at all.
      final outcome = await Biometrics.confirm(l10n.confirmBiometricBody);
      if (!mounted) return;
      switch (outcome) {
        case BiometricOutcome.confirmed:
          biometric = true;
        case BiometricOutcome.rejected:
          return;
        case BiometricOutcome.unavailable:
          final confirmed = await showConfirmSheet(
            context: context,
            title: l10n.confirmBiometricTitle,
            body: l10n.confirmBiometricBody,
            confirmLabel: l10n.confirmAction,
            cancelLabel: l10n.cancel,
            danger: false,
          );
          if (!confirmed) return;
          biometric = true;
      }
    }
    await HapticFeedback.lightImpact();
    final result = await ref
        .read(approvalsControllerProvider.notifier)
        .decide(request, approve: approve, biometricConfirmed: biometric);
    if (!mounted) return;
    final message = switch (result) {
      ApprovalDecisionResult.approved => l10n.toastApproved,
      ApprovalDecisionResult.rejected => l10n.toastRejected,
      ApprovalDecisionResult.alreadyDecided => l10n.toastAlreadyDecided,
      ApprovalDecisionResult.expired => l10n.toastExpired,
      ApprovalDecisionResult.failed => l10n.toastFailed,
    };
    AppToast.show(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(approvalsControllerProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(approvalsControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding, 6, AppSizes.pagePadding, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.tabApprovals,
                        style: context.texts.headlineSmall),
                  ),
                  AppChip(
                    label: switch (async.value?.pendingCount) {
                      null => '—',
                      0 => l10n.approvalsNone,
                      final count => l10n.approvalsWaiting(count),
                    },
                    background: (async.value?.pendingCount ?? 0) > 0
                        ? p.badBg
                        : p.okBg,
                    foreground: (async.value?.pendingCount ?? 0) > 0
                        ? p.badText
                        : p.okText,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(l10n.approvalsSubtitle, style: context.texts.bodySmall),
              ...switch (async) {
                AsyncData(:final value) => _body(context, value),
                AsyncError(:final error) => [
                    _errorCard(context, error),
                  ],
                _ => [
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: SkeletonBox(height: 150),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: SkeletonBox(height: 150),
                    ),
                  ],
              },
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorCard(BuildContext context, Object error) {
    final l10n = context.l10n;
    final p = context.palette;
    final message = error is ApiError
        ? (error.isNetwork || error.isTimeout ? l10n.errNetwork : l10n.errGeneric)
        : null;
    return AppCard(
      margin: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 40, color: p.bad),
          const SizedBox(height: 8),
          Text(l10n.approvalsLoadFailed, style: context.texts.titleMedium),
          if (message != null) ...[
            const SizedBox(height: 2),
            Text(message, style: context.texts.bodySmall),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: AppSizes.heightButton,
            child: FilledButton(
              onPressed: () =>
                  ref.read(approvalsControllerProvider.notifier).refresh(),
              style: FilledButton.styleFrom(backgroundColor: p.brand),
              child: Text(l10n.retry),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, ApprovalsState state) {
    final l10n = context.l10n;
    final p = context.palette;
    return [
      if (state.mocked)
        Padding(
          padding: const EdgeInsets.only(top: 8),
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
      if (state.pending.isEmpty)
        EmptyState(
          icon: Icons.check_circle_outline,
          title: l10n.approvalsEmptyTitle,
          subtitle: l10n.approvalsEmptySub,
        )
      else
        for (final request in state.pending)
          _ApprovalCard(
            key: ValueKey(request.uuid),
            request: request,
            onApprove: () => _decide(request, approve: true),
            onReject: () => _decide(request, approve: false),
          ),
      // The decided list failed while the pending one loaded: say it, rather
      // than an empty list that reads as «nothing was decided».
      if (state.decidedUnavailable)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Row(
            children: [
              Icon(Icons.cloud_off_rounded, size: 16, color: p.warnText),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'مقدرناش نقرا الطلبات اللي اتبت فيها. دي مش معناها إن مفيش حاجة اتبت فيها.',
                  style: context.texts.bodySmall?.copyWith(color: p.warnText),
                ),
              ),
            ],
          ),
        ),
      if (state.decided.isNotEmpty)
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.decidedToday, style: context.texts.titleMedium),
              for (final request in state.decided)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(
                        switch (request.status) {
                          'approved' => Icons.check_circle_outline,
                          'rejected' => Icons.cancel_outlined,
                          _ => Icons.timer_off_outlined,
                        },
                        size: 18,
                        color: switch (request.status) {
                          'approved' => p.ok,
                          'rejected' => p.bad,
                          _ => p.t2,
                        },
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          request.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodyMedium,
                        ),
                      ),
                      Text(
                        switch (request.status) {
                          'approved' => l10n.statusApproved,
                          'rejected' => l10n.statusRejected,
                          _ => l10n.statusExpired,
                        },
                        style: context.texts.bodySmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
    ];
  }
}

class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({
    super.key,
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  final ApprovalRequest request;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final (label, icon, bg, fg) = switch (request.type) {
      ApprovalRequestType.discount => (
          l10n.typeDiscount,
          Icons.local_offer_outlined,
          p.warnBg,
          p.warnText
        ),
      ApprovalRequestType.cancelPaid => (
          l10n.typeCancelPaid,
          Icons.delete_outline,
          p.badBg,
          p.badText
        ),
      ApprovalRequestType.refund => (
          l10n.typeRefund,
          Icons.receipt_long_outlined,
          p.violetBg,
          p.violet
        ),
      ApprovalRequestType.other => (
          l10n.typeOther,
          Icons.fact_check_outlined,
          p.soft,
          p.t2
        ),
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 250),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(scale: 0.98 + 0.02 * value, child: child),
      ),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppChip(
                  label: label,
                  background: bg,
                  foreground: fg,
                  icon: icon,
                ),
                const Spacer(),
                _Countdown(expiresAt: request.expiresAt),
              ],
            ),
            const SizedBox(height: 8),
            _CountdownBar(expiresAt: request.expiresAt),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(request.title, style: context.texts.titleMedium),
                      Text(
                        [
                          if (request.cashier != null) request.cashier!,
                          if (request.branch != null) request.branch!,
                          if (request.table != null) request.table!,
                        ].join(' · '),
                        style: context.texts.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                MoneyText(
                  amount: request.amount,
                  currency: l10n.currency,
                  style: context.texts.headlineMedium,
                  currencyStyle: context.texts.bodySmall,
                ),
              ],
            ),
            if (request.reason != null)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.soft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.chat_bubble_outline, size: 14, color: p.t2),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        request.reason!,
                        style: context.texts.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: AppSizes.heightButton,
                    child: OutlinedButton.icon(
                      onPressed: onReject,
                      icon: Icon(Icons.close_rounded, size: 18, color: p.t1),
                      label: Text(
                        l10n.actionReject,
                        style: context.texts.labelLarge?.copyWith(color: p.t1),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.line),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusField),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: AppSizes.heightButton,
                    child: FilledButton.icon(
                      onPressed: onApprove,
                      icon: Icon(
                        request.needsBiometric
                            ? Icons.fingerprint
                            : Icons.check_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      label: Text(
                        l10n.actionApprove,
                        style: context.texts.labelLarge
                            ?.copyWith(color: Colors.white),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: p.brand,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusField),
                        ),
                      ),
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

class _Countdown extends ConsumerStatefulWidget {
  const _Countdown({required this.expiresAt});

  final DateTime? expiresAt;

  @override
  ConsumerState<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<_Countdown> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final expires = widget.expiresAt;
    if (expires == null) return const SizedBox.shrink();
    // Server clock: the request expiry is server time, not device time.
    final remaining = expires.difference(ref.read(apiClientProvider).serverNow);
    final seconds = remaining.isNegative ? 0 : remaining.inSeconds;
    final urgent = seconds < 60;
    final text = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Row(
      children: [
        Icon(Icons.schedule, size: 14, color: urgent ? p.bad : p.t2),
        const SizedBox(width: 3),
        Text(
          text,
          style: context.texts.bodySmall?.copyWith(
            color: urgent ? p.bad : p.t2,
            fontWeight: urgent ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _CountdownBar extends ConsumerWidget {
  const _CountdownBar({required this.expiresAt});

  final DateTime? expiresAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final expires = expiresAt;
    if (expires == null) return const SizedBox.shrink();
    final remaining = expires.difference(ref.read(apiClientProvider).serverNow);
    final total = const Duration(minutes: 5).inSeconds;
    final ratio = (remaining.inSeconds / total).clamp(0.0, 1.0);
    return AppProgressBar(
      value: ratio,
      height: 3,
      color: remaining.inSeconds < 60 ? p.bad : p.brand,
    );
  }
}
