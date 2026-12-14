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
import '../../../core/native/device_actions.dart';
import '../../../core/notifications/notification_bootstrap.dart';
import '../../../core/notifications/notifications_service.dart';
import '../../../api/alerts_api.dart';
import '../../../api/reports_api.dart';
import 'package:owner/api/models/sales_report.dart';
import 'package:owner/api/models/owner_alert.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/branches_controller.dart';
import '../../tour/tour_controller.dart';
import '../controllers/overview_controller.dart';
import '../data/widget_refresh.dart';
import 'package:owner/api/models/overview.dart';


/// Today's best sellers for the home screen.
///
/// A failure here must never disturb the home screen, so the card simply does
/// not appear when the section is unavailable.
/// Whether the assistant's brief is still on the home screen. The design gives
/// it an X, and the choice lasts for the session.
final assistantBriefOpenProvider =
    NotifierProvider<AssistantBriefOpen, bool>(AssistantBriefOpen.new);

class AssistantBriefOpen extends Notifier<bool> {
  @override
  bool build() => true;

  void close() => state = false;
}

final homeTopItemsProvider = FutureProvider<List<ItemRow>>((ref) async {
  final session = await ref.watch(authControllerProvider.future);
  if (session == null) return const [];
  final branchId = ref.watch(selectedBranchProvider);
  try {
    final result =
        await ref.read(reportsApiProvider).items(period: 'today', branchId: branchId);
    return result.report.items.take(3).toList(growable: false);
  } on Object catch (error) {
    debugPrint('home top items unavailable: $error');
    return const [];
  }
});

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

  /// The first run after sign-in starts the tour once the session is in and
  /// every card has a box. Guarded on `active` so a rebuild never rewinds it.
  void _startTourOnce() {
    final session = ref.watch(sessionProvider);
    if (session == null || !session.isOwner) return;
    if (ref.watch(tourSeenProvider)) return;
    if (ref.watch(tourControllerProvider).active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(tourControllerProvider).active) return;
      ref.read(tourControllerProvider.notifier).start();
    });
  }

  @override
  Widget build(BuildContext context) {
    _startTourOnce();
    final session = ref.watch(sessionProvider);
    final selectedBranch = ref.watch(selectedBranchProvider);
    final async = ref.watch(overviewControllerProvider);

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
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
          // The design's floating assistant button, bottom-start, above the bar.
          PositionedDirectional(
            start: 16,
            bottom: 16,
            child: _AssistantFab(onTap: () => context.push('/assistant')),
          ),
        ],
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
      _AssistantBrief(overview: overview),
      _HeroSalesCard(
        key: TourKeys.salesKey,
        overview: overview,
      ),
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
          onTap: () => context.go('/more/alerts'),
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
          onTap: () => context.go('/more/shifts'),
        ),
      if (alerts.stockLow > 0)
        AlertCard(
          background: p.warnBg,
          foreground: p.warnText,
          icon: Icons.inventory_2_outlined,
          title: l10n.alertStockLow(alerts.stockLow),
          onTap: () => context.go('/menu'),
        ),
      if (alerts.devicesPending > 0)
        AlertCard(
          background: p.warnBg,
          foreground: p.warnText,
          icon: Icons.desktop_windows_outlined,
          title: l10n.alertDevicesPending(alerts.devicesPending),
          onTap: () => context.go('/more/devices'),
        ),
      for (final device in alerts.devicesOffline)
        AlertCard(
          background: p.soft,
          foreground: p.t1,
          icon: Icons.wifi_off_rounded,
          title: l10n.alertDeviceOffline(device.branch),
          subtitle: l10n.alertDeviceOfflineSub(
              _formatAgo(context, device.lastSyncAt)),
          onTap: () => context.go('/more/devices'),
        ),
      const _NotificationPermissionNotice(),
      _RecentAlertsCard(key: TourKeys.alertsKey),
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


/// Every hour of the day from midnight to the hour it has reached, so a gap in
/// the server's series is a visible zero rather than a missing slot.
List<double> _dayHours(Overview overview) {
  final stamp = overview.generatedAt?.hour ?? DateTime.now().hour;
  final newest = overview.hourly.isEmpty
      ? -1
      : overview.hourly.map((point) => point.hour).reduce((a, b) => a > b ? a : b);
  final last = (stamp > newest ? stamp : newest).clamp(0, 23);
  final byHour = <int, double>{
    for (final point in overview.hourly) point.hour: point.sales.piastres.toDouble(),
  };
  return [for (var hour = 0; hour <= last; hour++) byHour[hour] ?? 0.0];
}

/// Says plainly that notifications are off, and offers the settings page.
class _NotificationPermissionNotice extends ConsumerWidget {
  const _NotificationPermissionNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permission = ref.watch(notificationPermissionProvider);
    if (permission != NotificationPermission.denied) {
      return const SizedBox.shrink();
    }
    final p = context.palette;
    return AppCard(
      margin: const EdgeInsets.only(top: AppSizes.cardGap),
      child: Row(
        children: [
          Icon(Icons.notifications_off_outlined, size: 22, color: p.warnText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الإشعارات مقفولة',
                    style: context.texts.titleSmall),
                Text(
                  'مش هتوصلك تنبيهات الموافقات لحد ما تفتحها من إعدادات التطبيق.',
                  style: context.texts.bodySmall?.copyWith(color: p.t2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => DeviceActions.openNotificationSettings(),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.soft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.line),
              ),
              child: Text('افتح الإعدادات', style: context.texts.labelSmall),
            ),
          ),
        ],
      ),
    );
  }
}

/// The newest alerts, so a quiet day still shows what the app is watching.
class _RecentAlertsCard extends ConsumerWidget {
  const _RecentAlertsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final async = ref.watch(alertsControllerProvider);
    final alerts = async.value?.alerts ?? const <OwnerAlert>[];
    final newest = alerts.take(3).toList(growable: false);
    // A failed request is not «no alerts»: that would tell the owner his
    // restaurant is quiet while the app simply could not ask.
    if (async.hasError && newest.isEmpty) {
      return AppCard(
        margin: const EdgeInsets.only(top: AppSizes.cardGap),
        child: Row(
          children: [
            Icon(Icons.cloud_off_rounded, size: 18, color: p.warnText),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'مقدرناش نجيب التنبيهات. دي مش معناها إن مفيش تنبيهات.',
                style: context.texts.bodySmall?.copyWith(color: p.warnText),
              ),
            ),
            GestureDetector(
              onTap: () => ref.read(alertsControllerProvider.notifier).refresh(),
              behavior: HitTestBehavior.opaque,
              child: Text('جرّب تاني', style: context.texts.labelSmall),
            ),
          ],
        ),
      );
    }
    // Nothing to show and nothing loading: the card leaves the screen.
    if (!async.isLoading && newest.isEmpty) return const SizedBox.shrink();

    return AppCard(
      margin: const EdgeInsets.only(top: AppSizes.cardGap),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 2),
            child: Row(
              children: [
                Icon(Icons.notifications_none_rounded,
                    size: 18, color: p.brand),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('آخر التنبيهات',
                      style: context.texts.titleMedium),
                ),
                if (alerts.isNotEmpty)
                  GestureDetector(
                    onTap: () => context.go('/more/alerts'),
                    behavior: HitTestBehavior.opaque,
                    child: Text('الكل', style: context.texts.labelSmall),
                  ),
              ],
            ),
          ),
          if (async.isLoading && alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: SkeletonBox(height: 16),
            )
          else if (newest.isEmpty)
            // Nothing to say: the card leaves the screen instead of printing an
            // empty state the design does not have.
            const SizedBox.shrink()
          else
            for (final alert in newest) ...[
              InkWell(
                onTap: () => context.go('/more/alerts'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsetsDirectional.only(end: 8),
                        decoration: BoxDecoration(
                          color: alert.read ? p.line : p.brand,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alert.displayTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.titleSmall,
                            ),
                            if (alert.displayBody.isNotEmpty)
                              Text(
                                alert.displayBody,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (alert != newest.last) Divider(height: 1, color: p.line),
            ],
        ],
      ),
    );
  }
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

    // The picker loads the branches, so the name comes from the loaded list
    // rather than from the session copy.
    final selectedName =
        ref.watch(selectedBranchNameProvider) ?? l10n.allBranches;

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
            // The sheet loads the branches itself, so a tap always answers:
            // a list, a spinner, or an error with retry. It used to return
            // silently when the session carried no branches.
            final result = await showBranchSheet(
              context: context,
              ref: ref,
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
            key: TourKeys.branchKey,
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
          onTap: () => context.go('/more/alerts'),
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
  const _HeroSalesCard({super.key, required this.overview});

  final Overview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final delta = overview.vsYesterdayPct;
    // A zero or a missing comparison means the server had nothing to compare
    // with, not that today matches yesterday to the piastre. The chip says what
    // is true instead of claiming «0% عن أمس».
    final hasComparison = delta != null && delta != 0;
    final positive = (delta ?? 0) >= 0;
    // Today measured against an ordinary same weekday. A restaurant without
    // four weeks behind it has no such average, and then neither the line nor
    // the bar is drawn: a zero would read as a real comparison.
    final baseline = overview.sameWeekdayAvg?.piastres ?? 0;
    final hasBaseline = baseline > 0;
    final progress =
        !hasBaseline ? 0.0 : overview.sales.piastres / baseline;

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
                child: !hasComparison
                    ? Text(
                        'مفيش بيانات امبارح',
                        style: context.texts.labelSmall?.copyWith(
                          color: const Color(0xFF51696F),
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : Row(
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
          if (overview.hourly.any((point) => point.sales.piastres > 0)) ...[
            const SizedBox(height: 12),
            // The design keeps the day's shape inside the hero instead of a
            // separate chart card: one bar per hour from midnight to now, so the
            // empty morning shows as a floor instead of disappearing.
            MiniBars(
              values: _dayHours(overview),
              height: 46,
              gap: 4,
              color: Colors.white,
              highlightLast: false,
              dimColor: Colors.white.withValues(alpha: .5),
              zeroColor: Colors.white.withValues(alpha: .22),
            ),
          ],
          if (hasBaseline) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.event_repeat_outlined,
                    size: 14, color: Colors.white),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    l10n.sameWeekdayAvg(
                        '${overview.sameWeekdayAvg!.formatted} ${l10n.currency}'),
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


/// The design's assistant brief: two sentences the owner reads at a glance,
/// with an X and a way into the assistant.
class _AssistantBrief extends ConsumerWidget {
  const _AssistantBrief({required this.overview});

  final Overview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    if (!ref.watch(assistantBriefOpenProvider)) return const SizedBox.shrink();
    final lines = <String>[];
    if (overview.sales.piastres > 0) {
      lines.add('مبيعات النهاردة ${overview.sales.formatted} ج.م على ${overview.orders} طلب.');
    }
    final delta = overview.vsYesterdayPct;
    if (delta != null && delta != 0) {
      lines.add(delta > 0
          ? 'أعلى من نفس الوقت امبارح بـ${delta.abs().toStringAsFixed(0)}%.'
          : 'أقل من نفس الوقت امبارح بـ${delta.abs().toStringAsFixed(0)}%.');
    }
    final baseline = overview.sameWeekdayAvg;
    if (baseline != null && baseline.piastres > 0) {
      lines.add('النهاردة عند ${_shareOfUsual(overview)} من يوم عادي زي النهاردة.');
    }
    if (lines.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: AppSizes.cardGap),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: p.violetBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 18, color: p.violet),
              const SizedBox(width: 6),
              Expanded(
                child: Text('ملخصك من المساعد',
                    style: context.texts.titleSmall?.copyWith(
                        color: p.violet, fontWeight: FontWeight.w600)),
              ),
              GestureDetector(
                onTap: () =>
                    ref.read(assistantBriefOpenProvider.notifier).close(),
                behavior: HitTestBehavior.opaque,
                child: Icon(Icons.close_rounded, size: 18, color: p.t2),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(lines.join(' '), style: context.texts.bodySmall),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: GestureDetector(
              onTap: () => context.push('/assistant'),
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('اسأل المساعد',
                      style: context.texts.labelSmall?.copyWith(
                          color: p.violet, fontWeight: FontWeight.w600)),
                  Icon(Icons.chevron_left_rounded, size: 16, color: p.violet),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The floating button the design puts at the bottom-start of the home screen.
class _AssistantFab extends StatelessWidget {
  const _AssistantFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          gradient: AppPalette.heroGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF087E8B).withValues(alpha: .35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(Icons.auto_awesome, color: Colors.white, size: 24),
      ),
    );
  }
}


/// «69%» — today's sales as a share of the same weekday's four-week average.
/// Empty when the server sent no average.
String _shareOfUsual(Overview overview) {
  final baseline = overview.sameWeekdayAvg?.piastres ?? 0;
  if (baseline <= 0) return '';
  final pct = (overview.sales.piastres / baseline * 100).clamp(0, 999).round();
  return '\u2066$pct%\u2069';
}
