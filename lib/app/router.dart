import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import '../core/ui/tokens.dart';
import '../features/alerts/ui/alerts_screen.dart';
import '../features/assistant/ui/assistant_screen.dart';
import '../features/calls/ui/call_bridge_screen.dart';
import '../features/calls/ui/calls_report_screen.dart';
import '../features/approvals/ui/approvals_screen.dart';
import '../features/auth/ui/login_screen.dart';
import '../features/devices/ui/devices_screen.dart';
import '../features/devices/ui/pair_scan_screen.dart';
import '../features/home/ui/home_screen.dart';
import '../features/license/ui/license_screen.dart';
import '../features/menu/ui/menu_screen.dart';
import '../features/reports/ui/reports_screen.dart';
import '../features/shell/ui/app_shell.dart';
import '../features/settings/ui/settings_screen.dart';
import '../features/settings/ui/approvals_settings_screen.dart';
import '../features/settings/ui/receipt_settings_screen.dart';
import '../features/settings/ui/restaurant_settings_screen.dart';
import '../features/settings/ui/settings_section_screen.dart';
import '../features/shell/ui/more_screen.dart';
import '../features/shifts/ui/shift_detail_screen.dart';
import '../features/staff/ui/staff_screen.dart';
import '../features/shifts/ui/shifts_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (auth.isLoading && !auth.hasValue) {
        return location == '/splash' ? null : '/splash';
      }
      final signedIn = auth.value != null;
      if (!signedIn) return location == '/login' ? null : '/login';
      if (location == '/login' || location == '/splash') return '/today';
      // A cashier signs into the same app to feed the call bridge. Everything
      // that belongs to the owner stays out of reach.
      final session = auth.value;
      if (session != null && !session.isOwner) {
        const allowed = ['/more/calls', '/more/calls/bridge', '/more'];
        if (!allowed.any((path) => location == path || location.startsWith('$path/'))) {
          return '/more/calls';
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const _SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      // The assistant opens over the shell, so it is its own route, not a tab.
      GoRoute(
        path: '/assistant',
        builder: (context, state) => const AssistantScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/approvals',
                builder: (context, state) => const ApprovalsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/menu',
                builder: (context, state) => const MenuScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MoreScreen(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsScreen(),
                    routes: [
                      GoRoute(
                        path: 'restaurant',
                        builder: (context, state) =>
                            const RestaurantSettingsScreen(),
                      ),
                      GoRoute(
                        path: 'receipt',
                        builder: (context, state) =>
                            const ReceiptSettingsScreen(),
                      ),
                      GoRoute(
                        path: 'approvals',
                        builder: (context, state) =>
                            const ApprovalsSettingsScreen(),
                      ),
                      GoRoute(
                        path: ':section',
                        builder: (context, state) => SettingsSectionScreen(
                          section: state.pathParameters['section'] ?? 'approvals',
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'calls',
                    builder: (context, state) => const CallsReportScreen(),
                    routes: [
                      GoRoute(
                        path: 'bridge',
                        builder: (context, state) => const CallBridgeScreen(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'alerts',
                    builder: (context, state) => const AlertsScreen(),
                  ),
                  GoRoute(
                    path: 'license',
                    builder: (context, state) => const LicenseScreen(),
                  ),
                  GoRoute(
                    path: 'devices',
                    builder: (context, state) => const DevicesScreen(),
                    routes: [
                      GoRoute(
                        path: 'pair',
                        builder: (context, state) => const PairScanScreen(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'staff',
                    builder: (context, state) => const StaffScreen(),
                  ),
                  GoRoute(
                    path: 'shifts',
                    builder: (context, state) => const ShiftsScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => ShiftDetailScreen(
                          id: int.tryParse(
                                state.pathParameters['id'] ?? '',
                              ) ??
                              0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: AppPalette.heroGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.storefront_rounded,
                  color: Colors.white, size: 32),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: p.brand),
            ),
          ],
        ),
      ),
    );
  }
}
