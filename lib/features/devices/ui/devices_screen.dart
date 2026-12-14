import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';

import 'package:owner/api/models/session.dart';
import 'package:owner/features/home/controllers/branches_controller.dart';

import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/device_usage.dart';
import '../controllers/devices_controller.dart';

import 'package:owner/api/models/pos_device.dart';

class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(devicesControllerProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(devicesControllerProvider.notifier).refresh(),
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
                    onTap: () => context.go('/more'),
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
                      l10n.devicesTitle,
                      style: context.texts.headlineSmall,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _addDevice(context, ref),
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: p.brand,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add, size: 16, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            l10n.devicesAdd,
                            style: context.texts.labelSmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              ...switch (async) {
                AsyncData(:final value) => _body(context, ref, value),
                AsyncError() => [
                  AppErrorCard(
                    title: l10n.devicesLoadFailed,
                    retryLabel: l10n.retry,
                    onRetry: () =>
                        ref.read(devicesControllerProvider.notifier).refresh(),
                  ),
                ],
                _ => [
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: SkeletonBox(height: 220),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, WidgetRef ref, DevicesState state) {
    final l10n = context.l10n;
    final p = context.palette;
    final controller = ref.read(devicesControllerProvider.notifier);

    Future<void> act(Future<bool> Function() action, String success) async {
      final ok = await action();
      if (!context.mounted) return;
      AppToast.show(context, ok ? success : l10n.toastFailed);
    }

    return [
      // The count and the cap come from GET /owner/license. Until they arrive
      // the card is absent rather than showing an invented number.
      ...switch (ref.watch(deviceUsageProvider)) {
        AsyncData(:final value) => [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'أجهزة الباقة ${value.label}',
                          style: context.texts.titleMedium,
                        ),
                      ),
                      if (value.atLimit)
                        AppChip(
                          label: l10n.planLimitReached,
                          background: p.badBg,
                          foreground: p.badText,
                        ),
                    ],
                  ),
                  if (value.hasLimit) ...[
                    const SizedBox(height: 6),
                    AppProgressBar(
                      value: value.ratio,
                      color: value.atLimit ? p.bad : p.brand,
                    ),
                  ] else ...[
                    const SizedBox(height: 4),
                    Text(
                      'الباقة مالهاش حد أجهزة، تقدر تقترن زي ما تحب.',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        _ => const <Widget>[],
      },
      if (state.pending.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 2),
          child: Text(l10n.devicesPending, style: context.texts.titleMedium),
        ),
        for (final device in state.pending)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.desktop_windows_outlined,
                      size: 22,
                      color: p.warn,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        device.name,
                        style: context.texts.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (device.os != null) device.os!,
                    if (device.requestedBy != null) device.requestedBy!,
                    device.branch,
                    if (device.city != null) device.city!,
                  ].join(' · '),
                  style: context.texts.bodySmall,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: AppSizes.heightButton,
                        child: OutlinedButton(
                          onPressed: () => act(
                            () => controller.decline(device),
                            l10n.toastFailed,
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: p.line),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusField,
                              ),
                            ),
                          ),
                          child: Text(
                            l10n.deviceDecline,
                            style: context.texts.labelLarge?.copyWith(
                              color: p.t1,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: AppSizes.heightButton,
                        child: FilledButton(
                          onPressed: () => act(
                            () => controller.approve(device),
                            l10n.statusApproved,
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: p.brand,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusField,
                              ),
                            ),
                          ),
                          child: Text(
                            l10n.deviceApprove,
                            style: context.texts.labelLarge?.copyWith(
                              color: Colors.white,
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
      ],
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 2),
        child: Text(l10n.devicesList, style: context.texts.titleMedium),
      ),
      if (state.registered.isEmpty)
        EmptyState(
          icon: Icons.desktop_access_disabled_outlined,
          title: l10n.devicesEmpty,
          color: p.t2,
        ),
      for (final device in state.registered)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color:
                          !device.isAlive ||
                              device.status == DeviceStatus.suspended
                          ? p.t2
                          : device.isOnline
                          ? p.ok
                          : p.bad,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${device.name} · ${device.branch}',
                      style: context.texts.titleMedium,
                    ),
                  ),
                  AppChip(
                    label: !device.isAlive
                        ? 'ملغي'
                        : device.status == DeviceStatus.suspended
                        ? l10n.staffInactive
                        : device.isOnline
                        ? l10n.deviceOnline
                        : l10n.deviceOffline,
                    background: !device.isAlive
                        ? p.soft
                        : device.isOnline
                        ? p.okBg
                        : p.badBg,
                    foreground: !device.isAlive
                        ? p.t2
                        : device.isOnline
                        ? p.okText
                        : p.badText,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${l10n.deviceLastSync(_ago(context, device.lastSeenAt))}'
                '${device.pendingOrders > 0 ? ' · ${l10n.devicePendingOrders(device.pendingOrders)}' : ''}',
                style: context.texts.bodySmall,
              ),
              const SizedBox(height: 4),
              if (device.isAlive)
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          act(() => controller.sync(device), l10n.deviceSync),
                      icon: Icon(Icons.sync, size: 16, color: p.brandDark),
                      label: Text(
                        l10n.deviceSync,
                        style: context.texts.labelSmall?.copyWith(
                          color: p.brandDark,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (device.status == DeviceStatus.suspended)
                      TextButton(
                        onPressed: () => act(
                          () => controller.resume(device),
                          l10n.deviceResume,
                        ),
                        child: Text(
                          l10n.deviceResume,
                          style: context.texts.labelSmall?.copyWith(
                            color: p.ok,
                          ),
                        ),
                      )
                    else
                      TextButton(
                        onPressed: () async {
                          final confirmed = await showConfirmSheet(
                            context: context,
                            title: l10n.deviceSuspendTitle,
                            body: l10n.deviceSuspendBody,
                            confirmLabel: l10n.deviceSuspend,
                            cancelLabel: l10n.cancel,
                          );
                          if (confirmed) {
                            await act(
                              () => controller.suspend(device),
                              l10n.deviceSuspend,
                            );
                          }
                        },
                        child: Text(
                          l10n.deviceSuspend,
                          style: context.texts.labelSmall?.copyWith(
                            color: p.bad,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
    ];
  }

  String _ago(BuildContext context, DateTime? at) {
    if (at == null) return '—';
    final diff = DateTime.now().difference(at);
    if (diff.inSeconds < 60) return context.l10n.timeSeconds(diff.inSeconds);
    if (diff.inMinutes < 60) return context.l10n.timeMinutes(diff.inMinutes);
    if (diff.inHours < 24) return context.l10n.timeHours(diff.inHours);
    return context.l10n.timeDays(diff.inDays);
  }

  Future<void> _addDevice(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final p = context.palette;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: p.raised,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.devicesAdd, style: context.texts.titleMedium),
              const SizedBox(height: 8),
              ListRow(
                icon: Icons.qr_code_scanner,
                title: l10n.addByQr,
                onTap: () => Navigator.of(context).pop('qr'),
              ),
              ListRow(
                icon: Icons.pin_outlined,
                title: l10n.addByCode,
                onTap: () => Navigator.of(context).pop('code'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || chosen == null) return;
    if (chosen == 'qr') {
      context.go('/more/devices/pair');
      return;
    }
    await _showActivationCode(context, ref);
  }

  Future<void> _showActivationCode(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final p = context.palette;
    // A restored session can carry no branches, and this used to return here
    // without a word: the tap did nothing at all.
    var branches = ref.read(sessionProvider)?.branches ?? const <Branch>[];
    if (branches.isEmpty) {
      try {
        branches = await ref.read(branchesProvider.future);
      } on Object {
        branches = const <Branch>[];
      }
      if (!context.mounted) return;
      if (branches.isEmpty) {
        AppToast.show(context, 'مفيش فروع متاحة للحساب ده');
        return;
      }
    }
    final branch = branches.first;
    try {
      final code = await ref
          .read(devicesControllerProvider.notifier)
          .activationCode(branch.id);
      if (!context.mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: p.raised,
        builder: (context) => _ActivationSheet(code: code, branch: branch.name),
      );
    } on Object {
      if (context.mounted) AppToast.show(context, l10n.toastFailed);
    }
  }
}

class _ActivationSheet extends StatefulWidget {
  const _ActivationSheet({required this.code, required this.branch});

  final DeviceActivationCode code;
  final String branch;

  @override
  State<_ActivationSheet> createState() => _ActivationSheetState();
}

class _ActivationSheetState extends State<_ActivationSheet> {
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
    final l10n = context.l10n;
    final p = context.palette;
    final expires = widget.code.expiresAt;
    final remaining = expires == null
        ? Duration.zero
        : expires.difference(DateTime.now());
    final seconds = remaining.isNegative ? 0 : remaining.inSeconds;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.activationCodeTitle, style: context.texts.titleMedium),
            Text(widget.branch, style: context.texts.bodySmall),
            const SizedBox(height: 12),
            Center(
              child: Text(
                widget.code.formatted,
                style: context.texts.displayLarge?.copyWith(letterSpacing: 4),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                style: context.texts.bodySmall?.copyWith(
                  color: seconds < 60 ? p.bad : p.t2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: AppSizes.heightButton,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: widget.code.formatted),
                        );
                        if (context.mounted) {
                          AppToast.show(context, l10n.toastCopied);
                        }
                      },
                      icon: Icon(Icons.copy_rounded, size: 18, color: p.t1),
                      label: Text(
                        l10n.copyAction,
                        style: context.texts.labelLarge?.copyWith(color: p.t1),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusField,
                          ),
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
                      onPressed: () => SharePlus.instance.share(
                        ShareParams(
                          text:
                              widget.code.shareText ?? l10n.activationCodeTitle,
                        ),
                      ),
                      icon: const Icon(
                        Icons.share_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      label: Text(
                        l10n.shareAction,
                        style: context.texts.labelLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: p.brand,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusField,
                          ),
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
