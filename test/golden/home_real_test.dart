@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/alerts_api.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/overview.dart';
import 'package:owner/api/models/owner_alert.dart';
import 'package:owner/api/models/sales_report.dart';
import 'package:owner/api/reports_api.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/money.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/features/home/controllers/branches_controller.dart';
import 'package:owner/features/home/controllers/overview_controller.dart';
import 'package:owner/features/home/ui/home_screen.dart';


const _sampleItems = <ItemRow>[
  ItemRow(
    id: 1,
    name: 'شاورما لحم',
    qty: 12,
    sales: Money(216000),
    profit: null,
    marginPct: null,
  ),
  ItemRow(
    id: 2,
    name: 'برجر دجاج',
    qty: 9,
    sales: Money(148500),
    profit: null,
    marginPct: null,
  ),
  ItemRow(
    id: 3,
    name: 'عصير مانجو',
    qty: 7,
    sales: Money(52500),
    profit: null,
    marginPct: null,
  ),
];

class _FakeReportsApi extends ReportsApi {
  _FakeReportsApi(this.rows) : super(OwnerApi(ApiClient(), null));

  final List<ItemRow> rows;

  @override
  Future<ItemsReportResult> items({required String period, int? branchId}) async =>
      ItemsReportResult(
        report: ItemsReport(
          period: ReportPeriod(
            from: DateTime(2026, 12, 14),
            to: DateTime(2026, 12, 14),
            label: 'today',
          ),
          items: rows,
        ),
        mocked: false,
      );
}

class _FakeAlertsApi extends AlertsApi {
  _FakeAlertsApi(this.alerts) : super(OwnerApi(ApiClient(), null));

  final List<OwnerAlert> alerts;

  @override
  Future<AlertsResult> list({int page = 1}) async =>
      AlertsResult(alerts: alerts, mocked: false);
}

class _FixedBranch extends SelectedBranch {
  _FixedBranch(this.branchId);

  final int? branchId;

  @override
  int? build() => branchId;
}

class _FixedBranches extends BranchesController {
  _FixedBranches(this.rows);

  final List<Branch> rows;

  @override
  Future<List<Branch>> build() async => rows;
}

class _FixedOverview extends OverviewController {
  _FixedOverview(this.state0);

  final OverviewState state0;

  @override
  Future<OverviewState> build() async => state0;
}

class _RealSession extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 'real-token',
        userName: 'محمد عبده',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
        branchId: 3,
        branches: [Branch(id: 3, name: 'الفرع الرئيسي')],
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
  final icons = File(
      '/downloads/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await iconLoader.load();
  }
}

void main() {
  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('owner_golden_home');
    Hive.init(dir.path);
    cache = await OfflineCache.open();
    await _loadFonts();
  });

  Future<void> pumpHome(WidgetTester tester, Overview overview,
      {List<Override> overrides = const [],
      List<OwnerAlert> alerts = const [],
      List<ItemRow> items = _sampleItems}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineCacheProvider.overrideWithValue(cache),
          alertsApiProvider.overrideWithValue(_FakeAlertsApi(alerts)),
          reportsApiProvider.overrideWithValue(_FakeReportsApi(items)),
          authControllerProvider.overrideWith(_RealSession.new),
          overviewControllerProvider.overrideWith(
            () => _FixedOverview(OverviewState(
              overview: overview,
              mocked: false,
              fetchedAt: DateTime(2026, 12, 14, 7, 20),
              fromCache: false,
            )),
          ),
          ...overrides,
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: AppL10n.localizationsDelegates,
          theme: buildTheme(AppPalette.light),
          home: const HomeScreen(),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('home with real zeros', (tester) async {
    final overview = Overview(
      sales: const Money(450484),
      orders: 4,
      avgTicket: const Money(112621),
      tablesBusy: 0,
      tablesTotal: 20,
      vsYesterdayPct: 0,
      forecast: const Money(0),
      hourly: const [],
      branches: const [],
      alerts: OverviewAlerts.empty,
      unreadNotifications: 0,
      generatedAt: DateTime(2026, 12, 14, 7, 20),
    );
    await pumpHome(tester, overview);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_real_zeros.png'),
    );
  });

  testWidgets('home with zeroed hours', (tester) async {
    final overview = Overview(
      sales: const Money(450484),
      orders: 4,
      avgTicket: const Money(112621),
      tablesBusy: 0,
      tablesTotal: 20,
      vsYesterdayPct: 0,
      forecast: const Money(0),
      hourly: [
        for (var hour = 0; hour < 24; hour++)
          HourPoint(hour: hour, sales: const Money(0)),
      ],
      branches: const [],
      alerts: OverviewAlerts.empty,
      unreadNotifications: 0,
      generatedAt: DateTime(2026, 12, 14, 7, 20),
    );
    await pumpHome(tester, overview);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_real_zero_hours.png'),
    );
  });

  testWidgets('home with a real hour series and a forecast', (tester) async {
    final overview = Overview(
      sales: const Money(450484),
      orders: 4,
      avgTicket: const Money(112621),
      tablesBusy: 2,
      tablesTotal: 20,
      vsYesterdayPct: 12,
      forecast: const Money(650000),
      hourly: [
        for (var hour = 9; hour < 15; hour++)
          HourPoint(
            hour: hour,
            sales: Money(450484 ~/ 6 * (hour - 8)),
          ),
      ],
      branches: const [
        BranchOverview(
          id: 3,
          name: 'الفرع الرئيسي',
          sales: Money(450484),
          deltaPct: 12,
          shiftOpen: true,
          online: true,
        ),
      ],
      alerts: OverviewAlerts.empty,
      unreadNotifications: 0,
      generatedAt: DateTime(2026, 12, 14, 7, 20),
    );
    await pumpHome(tester, overview);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_real_hours.png'),
    );
  });

  testWidgets('branch sheet lists the branches', (tester) async {
    final overview = Overview(
      sales: const Money(450484),
      orders: 4,
      avgTicket: const Money(112621),
      tablesBusy: 0,
      tablesTotal: 20,
      vsYesterdayPct: 0,
      forecast: const Money(0),
      hourly: const [],
      branches: const [],
      alerts: OverviewAlerts.empty,
      unreadNotifications: 0,
      generatedAt: DateTime(2026, 12, 14, 7, 20),
    );
    await pumpHome(
      tester,
      overview,
      overrides: [
        branchesProvider.overrideWith(() => _FixedBranches(const [
              Branch(id: 3, name: 'الفرع الرئيسي'),
            ])),
      ],
    );
    await tester.tap(find.byIcon(Icons.storefront_outlined));
    // The live dot animates forever, so fixed pumps instead of pumpAndSettle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_branch_sheet.png'),
    );
  });

  testWidgets('a picked branch names itself in the header', (tester) async {
    final overview = Overview(
      sales: const Money(128400),
      orders: 2,
      avgTicket: const Money(64200),
      tablesBusy: 1,
      tablesTotal: 12,
      vsYesterdayPct: -4,
      forecast: const Money(0),
      hourly: const [],
      branches: const [],
      alerts: OverviewAlerts.empty,
      unreadNotifications: 0,
      generatedAt: DateTime(2026, 12, 14, 7, 20),
    );
    await pumpHome(
      tester,
      overview,
      overrides: [
        branchesProvider.overrideWith(() => _FixedBranches(const [
              Branch(id: 3, name: 'الفرع الرئيسي'),
            ])),
        selectedBranchProvider.overrideWith(() => _FixedBranch(3)),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_branch_selected.png'),
    );
  });
}
