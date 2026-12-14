import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import 'package:owner/api/alerts_api.dart';
import 'package:owner/api/models/owner_alert.dart';
import 'notification_preview_card.dart';

/// The alerts list: newest first, unread marked, same wording as the pushes.
class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(alertsControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: p.brand,
          onRefresh: () => ref.read(alertsControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding, 6, AppSizes.pagePadding, 24),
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
                      child: Icon(Icons.arrow_forward, size: 19, color: p.t1, textDirection: TextDirection.ltr),
                    ),
                  ),
                  Expanded(
                    child: Text(l10n.alertsTitle,
                        style: context.texts.headlineSmall),
                  ),
                  GestureDetector(
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: p.raised,
                      builder: (context) => SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l10n.alertsPreviewTitle,
                                  style: context.texts.titleMedium),
                              const SizedBox(height: 10),
                              NotificationPreviewCard(
                                title: l10n.alertsPreviewNotifTitle,
                                body: l10n.alertsPreviewNotifBody,
                                branch: l10n.alertsPreviewBranch,
                                time: 'الآن',
                              ),
                              const SizedBox(height: 10),
                              Text(l10n.alertsPreviewHint,
                                  style: context.texts.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ),
                    child: Container(
                      width: 34,
                      height: 34,
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      decoration: BoxDecoration(
                        color: p.raised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.line),
                      ),
                      child: Icon(Icons.visibility_outlined,
                          size: 17, color: p.t2),
                    ),
                  ),
                  if ((async.value?.unread ?? 0) > 0)
                    AppChip(
                      label: l10n.alertsUnread(async.value!.unread),
                      background: p.brandLight,
                      foreground: p.brandDark,
                    ),
                ],
              ),
              ...switch (async) {
                AsyncData(:final value) => _list(context, ref, value),
                AsyncError(:final error) => [_error(context, ref, error)],
                _ => [
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: SkeletonBox(height: 90),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: SkeletonBox(height: 90),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: SkeletonBox(height: 90),
                    ),
                  ],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _list(BuildContext context, WidgetRef ref, AlertsState state) {
    final l10n = context.l10n;
    final p = context.palette;
    if (state.alerts.isEmpty) {
      return [
        EmptyState(
          icon: Icons.notifications_none_rounded,
          title: l10n.alertsEmpty,
          subtitle: l10n.alertsEmptyHint,
          color: p.brand,
        ),
      ];
    }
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
      for (final alert in state.alerts)
        _AlertTile(
          alert: alert,
          onTap: () async {
            await ref.read(alertsControllerProvider.notifier).markRead(alert);
            if (context.mounted) context.go(alert.location);
          },
        ),
    ];
  }

  Widget _error(BuildContext context, WidgetRef ref, Object error) {
    final l10n = context.l10n;
    final p = context.palette;
    debugPrint('alerts load failed: $error');
    return AppCard(
      margin: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 40, color: p.bad),
          const SizedBox(height: 8),
          Text(l10n.alertsLoadFailed, style: context.texts.titleMedium),
          const SizedBox(height: 12),
          SizedBox(
            height: AppSizes.heightButton,
            child: FilledButton(
              onPressed: () =>
                  ref.read(alertsControllerProvider.notifier).refresh(),
              style: FilledButton.styleFrom(backgroundColor: p.brand),
              child: Text(l10n.retry),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.alert, required this.onTap});

  final OwnerAlert alert;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final icon = switch (alert.type) {
      'approval' || 'approval_request' => Icons.fact_check_outlined,
      'cashier_request' => Icons.point_of_sale_outlined,
      'device' || 'device_offline' => Icons.desktop_windows_outlined,
      'shift' || 'shift_close' => Icons.payments_outlined,
      'sales_drop' || 'trend' => Icons.trending_down_rounded,
      'daily_report' || 'report' => Icons.bar_chart_rounded,
      'license' || 'plan_expired' || 'account_suspended' =>
        Icons.workspace_premium_outlined,
      _ => Icons.notifications_none_rounded,
    };
    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        margin: const EdgeInsets.only(top: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: alert.needsAnswer ? p.brandLight : p.soft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  size: 18,
                  color: alert.needsAnswer ? p.brandDark : p.t2),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!alert.read) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: p.brand,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                      ],
                      Expanded(
                        child: Text(
                          alert.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.titleMedium?.copyWith(
                            fontWeight:
                                alert.read ? FontWeight.w400 : FontWeight.w600,
                          ),
                        ),
                      ),
                      if (alert.createdAt != null)
                        Text(_time(alert.createdAt!),
                            style: context.texts.labelSmall),
                    ],
                  ),
                  if (alert.body.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      alert.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ],
                  if (alert.branch != null) ...[
                    const SizedBox(height: 6),
                    AppChip(label: alert.branch!, background: p.soft),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Time for today's alerts, date for older ones.
  static String _time(DateTime value) {
    final at = value.toLocal();
    final now = DateTime.now();
    final sameDay = at.year == now.year &&
        at.month == now.month &&
        at.day == now.day;
    final hm = '${at.hour.toString().padLeft(2, '0')}:'
        '${at.minute.toString().padLeft(2, '0')}';
    return sameDay ? hm : '${at.day}/${at.month}';
  }
}
