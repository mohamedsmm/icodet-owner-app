@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/alerts/ui/alerts_screen.dart';
import 'package:owner/features/approvals/ui/approvals_screen.dart';
import 'package:owner/features/auth/ui/login_screen.dart';
import 'package:owner/features/reports/controllers/report_sections_controller.dart';
import 'package:owner/api/models/pair_payload.dart';
import 'package:owner/features/devices/ui/devices_screen.dart';
import 'package:owner/features/devices/ui/pair_scan_screen.dart';
import 'package:owner/features/license/ui/license_screen.dart';
import 'package:owner/features/menu/ui/menu_screen.dart';
import 'package:owner/features/reports/ui/reports_screen.dart';
import 'package:owner/features/settings/ui/settings_screen.dart';
import 'package:owner/features/settings/ui/restaurant_settings_screen.dart';
import 'package:owner/features/settings/ui/settings_section_screen.dart';
import 'package:owner/features/shifts/ui/shifts_screen.dart';
import 'package:owner/features/staff/ui/staff_screen.dart';
import 'package:owner/features/home/ui/home_screen.dart';
import 'package:owner/features/home/ui/owner_widget_sheet.dart';
import 'package:owner/features/home/controllers/widget_data_controller.dart';
import 'package:owner/features/home/ui/widget_variants.dart';
import 'package:owner/api/calls_api.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/calls_report.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/features/calls/ui/calls_report_screen.dart';
import 'package:owner/features/shell/ui/more_screen.dart';

const _widgetData = OwnerWidgetData(
  branch: 'مطعم الريف',
  amount: '48,250',
  currency: 'ج.م',
  orders: 186,
  deltaPct: 12,
  spark: [41, 52, 47, 63, 58, 71, 86],
  updatedLabel: 'آخر تحديث 9:20 ص',
  targetPct: 0.68,
);

/// Serves fixed call numbers so the golden never touches the network.
class _FakeCallsApi extends CallsApi {
  _FakeCallsApi(this.report) : super(OwnerApi(ApiClient(), null));

  final CallsReport report;

  @override
  Future<ApiResult<CallsReport>> load({
    required DateTime from,
    required DateTime to,
    int? branchId,
  }) async =>
      ApiOk(report);
}

const _callsSample = CallsReport(
  cashiers: [
    CashierCalls(userId: 1, name: 'أحمد محمود', answered: 41, missed: 3),
    CashierCalls(userId: 2, name: 'سارة علي', answered: 28, missed: 6),
  ],
  unanswered: 7,
);

class _ItemsSection extends SelectedSection {
  @override
  String build() => 'items';
}

class _StaffSection extends SelectedSection {
  @override
  String build() => 'staff';
}

class _HoursSection extends SelectedSection {
  @override
  String build() => 'hours';
}

class _DemoAuthController extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 'demo',
        userName: 'أحمد محمود',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
        branchId: 1,
        branches: [
          Branch(id: 1, name: 'المعادي'),
          Branch(id: 2, name: 'مدينة نصر'),
          Branch(id: 3, name: 'الشيخ زايد'),
        ],
        isDemo: true,
      );
}

late OfflineCache cache;

Future<void> _loadFonts() async {
  final loader = FontLoader('IBMPlexSansArabic');
  for (final file in [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]) {
    loader.addFont(Future.value(ByteData.sublistView(File(file).readAsBytesSync())));
  }
  await loader.load();
  // Material icons live in the SDK; without them goldens show empty boxes.
  final icons = File(
      '/downloads/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await iconLoader.load();
  }
}

Widget _wrap(
  Widget child, {
  required bool dark,
  bool signedIn = true,
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: [
      offlineCacheProvider.overrideWithValue(cache),
      if (signedIn) authControllerProvider.overrideWith(_DemoAuthController.new),
      ...overrides,
    ],
    child: Builder(
      builder: (context) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: AppL10n.localizationsDelegates,
          theme: buildTheme(dark ? AppPalette.dark : AppPalette.light),
          home: child,
        );
      },
    ),
  );
}

void main() {
  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('owner_golden');
    Hive.init(dir.path);
    cache = await OfflineCache.open();
    await _loadFonts();
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    required bool dark,
    bool signedIn = true,
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _wrap(screen, dark: dark, signedIn: signedIn, overrides: overrides),
    );
    // Fixed pumps: the live dot and skeletons animate forever.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('login light', (tester) async {
    await pumpScreen(tester, const LoginScreen(), dark: false, signedIn: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/login_light.png'),
    );
  });

  testWidgets('login dark', (tester) async {
    await pumpScreen(tester, const LoginScreen(), dark: true, signedIn: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/login_dark.png'),
    );
  });

  testWidgets('home light', (tester) async {
    await pumpScreen(tester, const HomeScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_light.png'),
    );
  });

  testWidgets('home dark', (tester) async {
    await pumpScreen(tester, const HomeScreen(), dark: true);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_dark.png'),
    );
  });

  testWidgets('approvals light', (tester) async {
    await pumpScreen(tester, const ApprovalsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/approvals_light.png'),
    );
  });

  testWidgets('reports light', (tester) async {
    await pumpScreen(tester, const ReportsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_light.png'),
    );
  });

  testWidgets('reports items light', (tester) async {
    await pumpScreen(
      tester,
      const ReportsScreen(),
      dark: false,
      overrides: [
        selectedSectionProvider.overrideWith(_ItemsSection.new),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_items_light.png'),
    );
  });

  testWidgets('reports staff light', (tester) async {
    await pumpScreen(
      tester,
      const ReportsScreen(),
      dark: false,
      overrides: [selectedSectionProvider.overrideWith(_StaffSection.new)],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_staff_light.png'),
    );
  });

  testWidgets('reports hours light', (tester) async {
    await pumpScreen(
      tester,
      const ReportsScreen(),
      dark: false,
      overrides: [selectedSectionProvider.overrideWith(_HoursSection.new)],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_hours_light.png'),
    );
  });

  testWidgets('menu light', (tester) async {
    await pumpScreen(tester, const MenuScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/menu_light.png'),
    );
  });

  testWidgets('shifts light', (tester) async {
    await pumpScreen(tester, const ShiftsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/shifts_light.png'),
    );
  });

  testWidgets('staff light', (tester) async {
    await pumpScreen(tester, const StaffScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/staff_light.png'),
    );
  });

  testWidgets('devices light', (tester) async {
    await pumpScreen(tester, const DevicesScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/devices_light.png'),
    );
  });

  testWidgets('report column detail light', (tester) async {
    await pumpScreen(tester, const ReportsScreen(), dark: false);
    // Tap the last column of the sales chart.
    await tester.tap(find.text('جمعة').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/report_column_detail.png'),
    );
  });

  testWidgets('reports branch picker light', (tester) async {
    await pumpScreen(tester, const ReportsScreen(), dark: false);
    await tester.tap(find.text('كل الفروع'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_branch_picker.png'),
    );
  });

  testWidgets('notification preview light', (tester) async {
    await pumpScreen(tester, const AlertsScreen(), dark: false);
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/notification_preview.png'),
    );
  });

  testWidgets('alerts light', (tester) async {
    await pumpScreen(tester, const AlertsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/alerts_light.png'),
    );
  });

  testWidgets('owner widget sheet light', (tester) async {
    // The sheet previews the real widget; feed it fixed numbers so the golden
    // does not depend on the network.
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => OwnerWidgetSheet.show(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      dark: false,
      overrides: [
        widgetDataProvider.overrideWith((ref) async => _widgetData),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/owner_widget_sheet.png'),
    );
  });

  testWidgets('calls light', (tester) async {
    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      overrides: [callsApiProvider.overrideWithValue(_FakeCallsApi(_callsSample))],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_light.png'),
    );
  });

  testWidgets('calls empty', (tester) async {
    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      overrides: [
        callsApiProvider.overrideWithValue(
          _FakeCallsApi(const CallsReport(cashiers: [], unanswered: 0)),
        ),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_empty.png'),
    );
  });

  testWidgets('settings light', (tester) async {
    await pumpScreen(tester, const SettingsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/settings_light.png'),
    );
  });

  testWidgets('settings approvals light', (tester) async {
    await pumpScreen(
      tester,
      const SettingsSectionScreen(section: 'approvals'),
      dark: false,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/settings_approvals_light.png'),
    );
  });

  testWidgets('license light', (tester) async {
    await pumpScreen(tester, const LicenseScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/license_light.png'),
    );
  });

  testWidgets('restaurant settings light', (tester) async {
    await pumpScreen(tester, const RestaurantSettingsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/restaurant_settings_light.png'),
    );
    await tester.tap(find.text('الضرائب'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/restaurant_tax_light.png'),
    );
    await tester.tap(find.text('الإيصال'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/restaurant_receipt_light.png'),
    );
    await tester.tap(find.text('الفروع'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/restaurant_branches_light.png'),
    );
    await tester.tap(find.text('تعديل').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/branch_edit_light.png'),
    );
  });

  testWidgets('pair device sheet light', (tester) async {
    await pumpScreen(
      tester,
      const Scaffold(
        body: PairDeviceSheet(
          payload: PairPayload(requestUuid: 'r1', challenge: 'AB12CD34'),
        ),
      ),
      dark: false,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pair_device_light.png'),
    );
  });

  testWidgets('more light', (tester) async {
    await pumpScreen(tester, const MoreScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/more_light.png'),
    );
  });
}
