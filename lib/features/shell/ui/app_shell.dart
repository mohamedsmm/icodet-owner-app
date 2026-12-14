import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../api/call_bridge_api.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../home/controllers/overview_controller.dart';
import '../../tour/tour_controller.dart';
import '../../tour/tour_overlay.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final overview = ref.watch(overviewControllerProvider).value?.overview;
    final pendingApprovals = overview?.alerts.pendingApprovals ?? 0;
    final pendingDevices = overview?.alerts.devicesPending ?? 0;

    // Drains the call bridge's queue as soon as the app is open and signed in.
    ref.watch(bridgeFlushProvider);
    final cashier = !(ref.watch(sessionProvider)?.isOwner ?? true);
    if (cashier) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: p.raised,
            border: Border(top: BorderSide(color: p.line)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
              child: Row(
                children: [
                  Expanded(
                    child: _TabButton(
                      icon: Icons.phone_in_talk_outlined,
                      activeIcon: Icons.phone_in_talk_rounded,
                      label: 'المكالمات',
                      badge: 0,
                      active: true,
                      onTap: () => context.go('/more/calls'),
                    ),
                  ),
                  Expanded(
                    child: _TabButton(
                      icon: Icons.settings_phone_outlined,
                      activeIcon: Icons.settings_phone_rounded,
                      label: 'الجسر',
                      badge: 0,
                      active: false,
                      onTap: () => context.go('/more/calls/bridge'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final items = <({IconData icon, IconData activeIcon, String label, int badge})>[
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: l10n.tabToday,
        badge: 0,
      ),
      (
        icon: Icons.check_circle_outline,
        activeIcon: Icons.check_circle_rounded,
        label: l10n.tabApprovals,
        badge: pendingApprovals,
      ),
      (
        icon: Icons.bar_chart_outlined,
        activeIcon: Icons.bar_chart_rounded,
        label: l10n.tabReports,
        badge: 0,
      ),
      (
        icon: Icons.restaurant_menu_outlined,
        activeIcon: Icons.restaurant_menu_rounded,
        label: l10n.tabMenu,
        badge: 0,
      ),
      (
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
        label: l10n.tabMore,
        badge: pendingDevices,
      ),
    ];

    return Scaffold(
      body: Stack(
        children: [
          navigationShell,
          // The tour lives here so it can spotlight the bottom bar too.
          const TourOverlay(),
        ],
      ),
      bottomNavigationBar: Container(
        key: TourKeys.navigationKey,
        decoration: BoxDecoration(
          color: p.raised,
          border: Border(top: BorderSide(color: p.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
            child: Row(
              children: [
                for (var index = 0; index < items.length; index++)
                  Expanded(
                    child: _TabButton(
                      icon: items[index].icon,
                      activeIcon: items[index].activeIcon,
                      label: items[index].label,
                      badge: items[index].badge,
                      active: navigationShell.currentIndex == index,
                      onTap: () => navigationShell.goBranch(
                        index,
                        initialLocation: index == navigationShell.currentIndex,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.badge,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = active ? p.brand : p.t2;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: badge > 0,
              label: Text('$badge'),
              backgroundColor: p.bad,
              child: Icon(active ? activeIcon : icon, size: 23, color: color),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.texts.labelSmall?.copyWith(
                color: color,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
