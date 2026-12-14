import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/alerts_api.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/home_api.dart';
import 'package:owner/api/models/overview.dart';
import 'package:owner/api/models/owner_alert.dart';
import 'package:owner/api/models/sales_report.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/reports_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/money.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/home/controllers/branches_controller.dart';
import 'package:owner/features/home/ui/home_screen.dart';

/// Every number on the home screen has to be the number of the branch the
/// header names. The screen reads the overview and the top-items report from
/// two endpoints, so both requests must carry the selected branch.
void main() {
  // An in-memory cache keeps the test off Hive: a real box write never settles
  // inside the widget-test zone, and the notifier awaits it.
  late OfflineCache cache;

  setUp(() {
    cache = _MemoryCache();
  });

  testWidgets('the selected branch reaches both home requests', (tester) async {
    final overviewApi = _RecordingHomeApi();
    final reportsApi = _RecordingReportsApi();

    final container = ProviderContainer(
      overrides: [
        offlineCacheProvider.overrideWithValue(cache),
        ownerOverviewRepositoryProvider.overrideWithValue(overviewApi),
        reportsApiProvider.overrideWithValue(reportsApi),
        alertsApiProvider.overrideWithValue(_EmptyAlertsApi()),
        authControllerProvider.overrideWith(_BranchSession.new),
        branchesProvider.overrideWith(() => _FixedBranches()),
      ],
    );
    addTearDown(container.dispose);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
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
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    // No branch picked yet: both calls ask for all branches.
    expect(overviewApi.calls, [null]);
    expect(reportsApi.calls, [null]);

    // The notifier sets its state before it writes the cache, and a Hive write
    // does not settle inside the widget-test zone, so this is not awaited.
    unawaited(container.read(selectedBranchProvider.notifier).select(3));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    // Picking branch 3 re-asks both endpoints with the branch.
    expect(overviewApi.calls, [null, 3]);
    expect(reportsApi.calls, [null, 3]);

    // And the numbers on screen are that branch's, not the all-branch answer.
    expect(find.text('الفرع الرئيسي'), findsOneWidget);
    expect(find.textContaining('1,284'), findsWidgets);
    expect(find.textContaining('2,160'), findsNothing);
  });

  testWidgets('a restored session without branches still switches branch',
      (tester) async {
    final overviewApi = _RecordingHomeApi();
    final reportsApi = _RecordingReportsApi();

    final container = ProviderContainer(
      overrides: [
        offlineCacheProvider.overrideWithValue(cache),
        ownerOverviewRepositoryProvider.overrideWithValue(overviewApi),
        reportsApiProvider.overrideWithValue(reportsApi),
        alertsApiProvider.overrideWithValue(_EmptyAlertsApi()),
        authControllerProvider.overrideWith(_NoBranchesSession.new),
        branchesProvider.overrideWith(() => _FixedBranches()),
      ],
    );
    addTearDown(container.dispose);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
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
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    await tester.tap(find.byIcon(Icons.storefront_outlined));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // The sheet loads the branches itself, so the tap answers even though the
    // session carried none.
    // The chip and the sheet's first row both read «كل الفروع».
    expect(find.text('كل الفروع'), findsNWidgets(2));
    expect(find.text('الفرع الرئيسي'), findsWidgets);

    await tester.tap(find.text('الفرع الرئيسي').last);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(container.read(selectedBranchProvider), 3);
    expect(overviewApi.calls.last, 3);
    expect(reportsApi.calls.last, 3);
  });
}

class _RecordingHomeApi implements HomeApi {
  final List<int?> calls = [];

  @override
  Future<ApiResult<OverviewResult>> fetch({int? branchId}) async {
    calls.add(branchId);
    final branch = branchId != null;
    final overview = Overview(
      sales: Money(branch ? 128400 : 450484),
      orders: branch ? 2 : 4,
      avgTicket: Money(branch ? 64200 : 112621),
      tablesBusy: branch ? 1 : 2,
      tablesTotal: branch ? 12 : 20,
      vsYesterdayPct: branch ? -4 : 12,
      forecast: const Money(0),
      hourly: const [],
      branches: const [],
      alerts: OverviewAlerts.empty,
      unreadNotifications: 0,
      generatedAt: DateTime(2026, 12, 14, 7, 20),
    );
    return ApiOk(OverviewResult(
      overview: overview,
      mocked: false,
      raw: const {},
    ));
  }
}

class _RecordingReportsApi extends ReportsApi {
  _RecordingReportsApi() : super(OwnerApi(ApiClient(), null));

  final List<int?> calls = [];

  static const _allRows = <ItemRow>[
    ItemRow(
      id: 1,
      name: 'شاورما لحم',
      qty: 6,
      sales: Money(90000),
      profit: null,
      marginPct: null,
    ),
  ];

  static const _branchRows = <ItemRow>[
    ItemRow(
      id: 1,
      name: 'شاورما لحم',
      qty: 2,
      sales: Money(72000),
      profit: null,
      marginPct: null,
    ),
  ];

  @override
  Future<ItemsReportResult> items({required String period, int? branchId}) async {
    calls.add(branchId);
    return ItemsReportResult(
      report: ItemsReport(
        period: ReportPeriod(
          from: DateTime(2026, 12, 14),
          to: DateTime(2026, 12, 14),
          label: 'today',
        ),
        items: branchId == null ? _allRows : _branchRows,
      ),
      mocked: false,
    );
  }
}

class _EmptyAlertsApi extends AlertsApi {
  _EmptyAlertsApi() : super(OwnerApi(ApiClient(), null));

  @override
  Future<AlertsResult> list({int page = 1}) async =>
      const AlertsResult(alerts: <OwnerAlert>[], mocked: false);
}

class _FixedBranches extends BranchesController {
  @override
  Future<List<Branch>> build() async => const [Branch(id: 3, name: 'الفرع الرئيسي')];
}

class _BranchSession extends AuthController {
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

class _NoBranchesSession extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 'real-token',
        userName: 'محمد عبده',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
        branchId: 3,
      );
}

class _MemoryCache implements OfflineCache {
  final Map<String, CachedEntry> _entries = {};

  @override
  CachedEntry? read(String key) => _entries[key];

  @override
  Future<void> write(String key, Map<String, dynamic> json, DateTime at) async {
    _entries[key] = CachedEntry(json: json, fetchedAt: at);
  }

  @override
  Future<void> clear() async => _entries.clear();
}
