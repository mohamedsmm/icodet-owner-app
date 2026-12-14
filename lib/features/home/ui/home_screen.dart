import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:owner/api/models/session.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/result.dart';
import '../../../core/l10n.dart';
import '../../../core/money.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/overview_controller.dart';
import '../data/widget_refresh.dart';
import 'package:owner/api/models/overview.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _poll;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle == AppLifecycleState.resumed) {
        ref.read(overviewControllerProvider.notifier).refresh();
      }
    });
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) ref.read(overviewControllerProvider.notifier).refresh();
      },
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final selectedBranch = ref.watch(selectedBranchProvider);
    final async = ref.watch(overviewControllerProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(overviewControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              6,
              AppSizes.pagePadding,
              24,
            ),
            children: [
              _Header(
                session: session,
                selectedBranchId: selectedBranch,
                unread: async.value?.overview.unreadNotifications ?? 0,
              ),
              ...switch (async) {
                AsyncData(:final value) => _content(context, value),
                AsyncError(:final error) => [
                    _errorCard(context, error),
                  ],
                _ => [_HomeSkeleton()],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, OverviewState state) {
    final l10n = context.l10n;
    final overview = state.overview;
    // Keep the home-screen widget on the same numbers this screen shows.
    refreshOwnerWidget(
      overview: overview,
      branch: state.mocked
          ? l10n.mockDataBadge
          : ref.read(sessionProvider)?.restaurantName ?? '',
    );
    final alerts = overview.alerts;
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
      _HeroSalesCard(overview: overview),
      Padding(
        padding: const EdgeInsets.only(top: AppSizes.cardGap),
        child: Row(
          children: [
            Expanded(
              child: StatTile(
                label: l10n.statOrders,
                value: '${overview.orders}',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: l10n.statAvgTicket,
                value: overview.avgTicket.formatted,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: l10n.statBusyTables,
                value: l10n.statBusyTablesValue(
                    overview.tablesBusy, overview.tablesTotal),
              ),
            ),
          ],
        ),
      ),
      if (alerts.pendingApprovals > 0)
        AlertCard(
          background: p.badBg,
          foreground: p.badText,
          icon: Icons.front_hand_outlined,
          title: l10n.alertPendingApprovals(alerts.pendingApprovals),
          subtitle: alerts.nearestExpirySeconds == null
              ? null
              : l10n.alertPendingSub(
                  _formatSeconds(context, alerts.nearestExpirySeconds!)),
          onTap: () => context.go('/approvals'),
        ),
      if (alerts.fraudHighOpen > 0)
        AlertCard(
          background: p.badBg,
          foreground: p.badText,
          icon: Icons.shield_outlined,
          title: l10n.alertFraud(alerts.fraudHighOpen),
          onTap: () => _comingSoon(context),
        ),
      for (final shortage in alerts.shortages)
        AlertCard(
          background: p.warnBg,
          foreground: p.warnText,
          icon: Icons.warning_amber_rounded,
          title: l10n.alertShortage(
            '${shortage.amount.formatted} ${l10n.currency}',
            shortage.branch,
          ),
          subtitle: l10n.alertShortageSub(shortage.cashier),
          onTap: () => _comingSoon(context),
        ),
      if (alerts.stockLow > 0)
        AlertCard(
          background: p.warnBg,
          foreground: p.warnText,
          icon: Icons.inventory_2_outlined,
          title: l10n.alertStockLow(alerts.stockLow),
          onTap: () => _comingSoon(context),
        ),
      if (alerts.devicesPending > 0)
        AlertCard(
          background: p.warnBg,
          foreground: p.warnText,
          icon: Icons.desktop_windows_outlined,
          title: l10n.alertDevicesPending(alerts.devicesPending),
          onTap: () => _comingSoon(context),
        ),
      for (final device in alerts.devicesOffline)
        AlertCard(
          background: p.soft,
          foreground: p.t1,
          icon: Icons.wifi_off_rounded,
          title: l10n.alertDeviceOffline(device.branch),
          subtitle: l10n.alertDeviceOfflineSub(
              _formatAgo(context, device.lastSyncAt)),
          onTap: () => _comingSoon(context),
        ),
      if (ref.watch(selectedBranchProvider) == null && overview.branches.isNotEmpty)
        _BranchesCard(branches: overview.branches),
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.schedule, size: 14, color: p.t2),
            const SizedBox(width: 4),
            Text(
              state.fromCache
                  ? l10n.updatedAgo(_formatAgo(context, state.fetchedAt))
                  : l10n.updatedNow,
              style: context.texts.labelSmall,
            ),
          ],
        ),
      ),
    ];
  }

  Widget _errorCard(BuildContext context, Object error) {
    final l10n = context.l10n;
    final p = context.palette;
    final message = switch (error) {
      ApiMessage(:final message) => message,
      ApiError() =>
        error.isNetwork || error.isTimeout ? l10n.errNetwork : l10n.errGeneric,
      _ => null,
    };
    return AppCard(
      margin: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 40, color: p.bad),
          const SizedBox(height: 8),
          Text(l10n.todayLoadFailed, style: context.texts.titleMedium),
          if (message != null) ...[
            const SizedBox(height: 2),
            Text(message, style: context.texts.bodySmall),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: AppSizes.heightButton,
            child: FilledButton(
              onPressed: () =>
                  ref.read(overviewControllerProvider.notifier).refresh(),
              style: FilledButton.styleFrom(backgroundColor: p.brand),
              child: Text(l10n.retry),
            ),
          ),
        ],
      ),
    );
  }

  void _comingSoon(BuildContext context) {
    AppToast.show(context, context.l10n.comingSoon);
  }
}

String _formatSeconds(BuildContext context, int seconds) {
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  if (minutes == 0) return '0:${rest.toString().padLeft(2, '0')}';
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}

String _formatAgo(BuildContext context, DateTime? at) {
  if (at == null) return '—';
  final l10n = context.l10n;
  final diff = DateTime.now().difference(at);
  if (diff.inSeconds < 45) return l10n.timeSeconds(diff.inSeconds.clamp(0, 45));
  if (diff.inMinutes < 60) return l10n.timeMinutes(diff.inMinutes);
  if (diff.inHours < 24) return l10n.timeHours(diff.inHours);
  return l10n.timeDays(diff.inDays);
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.session,
    required this.selectedBranchId,
    required this.unread,
  });

  final Session? session;
  final int? selectedBranchId;
  final int unread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final hour = DateTime.now().hour;
    final name = session?.userName.split(' ').first ?? '';
    final greeting = hour < 12
        ? l10n.greetingMorning(name)
        : l10n.greetingEvening(name);

    final branches = session?.branches ?? const <Branch>[];
    final selectedName = selectedBranchId == null
        ? l10n.allBranches
        : branches
            .where((b) => b.id == selectedBranchId)
            .map((b) => b.name)
            .firstOrNull ??
            l10n.allBranches;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting, style: context.texts.bodySmall),
              Text(
                session?.restaurantName.isNotEmpty == true
                    ? session!.restaurantName
                    : (session?.userName ?? ''),
                style: context.texts.headlineSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () async {
            if (branches.isEmpty) return;
            final result = await showBranchPicker(
              context: context,
              branches: branches,
              selectedId: selectedBranchId,
              allLabel: l10n.allBranches,
              title: l10n.switchBranch,
              cancelLabel: l10n.cancel,
            );
            if (result == null) return;
            await ref
                .read(selectedBranchProvider.notifier)
                .select(result == -1 ? null : result);
          },
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: p.soft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Icon(Icons.storefront_outlined, size: 15, color: p.t2),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 92),
                  child: Text(
                    selectedName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelMedium?.copyWith(color: p.t1),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down, size: 16, color: p.t2),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: () => AppToast.show(context, l10n.comingSoon),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              backgroundColor: p.bad,
              child: Icon(Icons.notifications_none_rounded,
                  size: 23, color: p.t1),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroSalesCard extends StatelessWidget {
  const _HeroSalesCard({required this.overview});

  final Overview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final delta = overview.vsYesterdayPct;
    final positive = delta >= 0;
    final forecast = overview.forecast.piastres;
    final progress =
        forecast <= 0 ? 0.0 : overview.sales.piastres / forecast;

    return Container(
      margin: const EdgeInsets.only(top: AppSizes.cardGap),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppPalette.heroGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _LiveDot(),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.liveSales,
                  style: context.texts.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: .9),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .95),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Icon(
                      positive
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      size: 14,
                      color: positive
                          ? const Color(0xFF065F69)
                          : const Color(0xFFDC2626),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      l10n.deltaVsYesterday(formatPercent(delta.abs())),
                      style: context.texts.labelSmall?.copyWith(
                        color: positive
                            ? const Color(0xFF065F69)
                            : const Color(0xFFDC2626),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FlashText(
                text: overview.sales.formatted,
                style: context.texts.displayLarge?.copyWith(color: Colors.white),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  l10n.currency,
                  style: context.texts.bodyMedium
                      ?.copyWith(color: Colors.white.withValues(alpha: .8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          MiniBars(
            values: overview.hourly
                .map((h) => h.sales.piastres.toDouble())
                .toList(growable: false),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.flag_outlined, size: 14, color: Colors.white),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l10n.forecastEndOfDay(
                      '${overview.forecast.formatted} ${l10n.currency}'),
                  style: context.texts.bodySmall
                      ?.copyWith(color: Colors.white.withValues(alpha: .9)),
                ),
              ),
              Text(
                '${(progress * 100).clamp(0, 999).round()}%',
                style: context.texts.labelSmall
                    ?.copyWith(color: Colors.white.withValues(alpha: .9)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AppProgressBar(
            value: progress,
            height: 5,
            background: Colors.white.withValues(alpha: .25),
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot();

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: .35, end: 1).animate(_controller),
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: Color(0xFF86EFAC),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _BranchesCard extends ConsumerWidget {
  const _BranchesCard({required this.branches});

  final List<BranchOverview> branches;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final maxSales = branches
        .map((b) => b.sales.piastres)
        .reduce((a, b) => a > b ? a : b);

    return AppCard(
      raised: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.branchesNow, style: context.texts.titleMedium),
              ),
              Text(l10n.branchesNowHint, style: context.texts.bodySmall),
            ],
          ),
          for (final branch in branches)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => ref
                  .read(selectedBranchProvider.notifier)
                  .select(branch.id),
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: branch.online ? p.ok : p.warn,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(branch.name,
                              style: context.texts.bodyMedium),
                        ),
                        Text(
                          '${branch.sales.formatted} ${l10n.currency} · ',
                          style: context.texts.bodySmall,
                        ),
                        Text(
                          formatPercent(branch.deltaPct),
                          style: context.texts.bodySmall?.copyWith(
                            color: branch.deltaPct >= 0 ? p.ok : p.bad,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text('%',
                            style: context.texts.bodySmall?.copyWith(
                              color: branch.deltaPct >= 0 ? p.ok : p.bad,
                              fontWeight: FontWeight.w600,
                            )),
                      ],
                    ),
                    const SizedBox(height: 4),
                    AppProgressBar(
                      value: maxSales == 0
                          ? 0
                          : branch.sales.piastres / maxSales,
                      height: 6,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSizes.cardGap),
        SkeletonBox(height: 196, radius: 22),
        const SizedBox(height: AppSizes.cardGap),
        Row(
          children: const [
            Expanded(child: SkeletonBox(height: 62, radius: 14)),
            SizedBox(width: 8),
            Expanded(child: SkeletonBox(height: 62, radius: 14)),
            SizedBox(width: 8),
            Expanded(child: SkeletonBox(height: 62, radius: 14)),
          ],
        ),
        const SizedBox(height: AppSizes.cardGap),
        const SkeletonBox(height: 64),
        const SizedBox(height: AppSizes.cardGap),
        const SkeletonBox(height: 64),
        const SizedBox(height: AppSizes.cardGap),
        const SkeletonBox(height: 140),
      ],
    );
  }
}
