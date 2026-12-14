@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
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
import 'package:owner/features/tour/tour_controller.dart';
import 'package:owner/features/tour/tour_overlay.dart';

class _MemoryCache implements OfflineCache {
  _MemoryCache({bool seen = false}) {
    if (seen) {
      _entries['tour_seen:محمد عبده'] =
          CachedEntry(json: const {'seen': true}, fetchedAt: DateTime(2026));
    }
  }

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

class _OverviewApi implements HomeApi {
  @override
  Future<ApiResult<OverviewResult>> fetch({int? branchId}) async =>
      ApiOk(OverviewResult(
        overview: Overview(
          sales: const Money(450484),
          orders: 4,
          avgTicket: const Money(112621),
          tablesBusy: 2,
          tablesTotal: 20,
          vsYesterdayPct: 12,
          forecast: const Money(0),
          hourly: const [],
          branches: const [],
          alerts: OverviewAlerts.empty,
          unreadNotifications: 0,
          generatedAt: DateTime(2026, 12, 14, 7, 20),
        ),
        mocked: false,
        raw: const {},
      ));
}

class _ReportsApi extends ReportsApi {
  _ReportsApi() : super(OwnerApi(ApiClient(), null));

  @override
  Future<ItemsReportResult> items({required String period, int? branchId}) async =>
      ItemsReportResult(
        report: ItemsReport(
          period: ReportPeriod(
            from: DateTime(2026, 12, 14),
            to: DateTime(2026, 12, 14),
            label: 'today',
          ),
          items: const [
            ItemRow(
              id: 1,
              name: 'شاورما لحم',
              qty: 6,
              sales: Money(90000),
              profit: null,
              marginPct: null,
            ),
          ],
        ),
        mocked: false,
      );
}

class _AlertsApi extends AlertsApi {
  _AlertsApi() : super(OwnerApi(ApiClient(), null));

  @override
  Future<AlertsResult> list({int page = 1}) async =>
      const AlertsResult(alerts: <OwnerAlert>[], mocked: false);
}

class _Branches extends BranchesController {
  @override
  Future<List<Branch>> build() async =>
      const [Branch(id: 3, name: 'الفرع الرئيسي')];
}

class _Owner extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 't',
        userName: 'محمد عبده',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
        branchId: 3,
        branches: [Branch(id: 3, name: 'الفرع الرئيسي')],
      );
}

class _Cashier extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 't',
        userName: 'محمود',
        restaurantName: 'مطعم الريف',
        role: 'Cashier',
        branchId: 3,
      );
}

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
  setUpAll(_loadFonts);

  Future<ProviderContainer> pumpHome(
    WidgetTester tester, {
    bool seen = false,
    bool owner = true,
  }) async {
    final container = ProviderContainer(overrides: [
      offlineCacheProvider.overrideWithValue(_MemoryCache(seen: seen)),
      ownerOverviewRepositoryProvider.overrideWithValue(_OverviewApi()),
      reportsApiProvider.overrideWithValue(_ReportsApi()),
      alertsApiProvider.overrideWithValue(_AlertsApi()),
      branchesProvider.overrideWith(() => _Branches()),
      authControllerProvider.overrideWith(owner ? _Owner.new : _Cashier.new),
    ]);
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
          home: const Stack(children: [HomeScreen(), TourOverlay()]),
        ),
      ),
    );
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return container;
  }

  testWidgets('the tour starts on the first run and walks the steps',
      (tester) async {
    final container = await pumpHome(tester);

    expect(container.read(tourControllerProvider).active, isTrue);
    expect(find.text('الفرع'), findsWidgets);
    final counter = find.byKey(const ValueKey('tour_counter'));
    expect(counter, findsOneWidget);
    expect(tester.widget<Text>(counter).data, startsWith('1 من '));

    // Next: the sales card, then the alerts card, then the top items.
    await tester.tap(find.text('التالي'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('مبيعات اليوم'), findsOneWidget);

    await tester.tap(find.text('التالي'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('التنبيهات'), findsWidgets);

    await tester.tap(find.text('التالي'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('الأكثر مبيعاً'), findsWidgets);

    // Last step: the button reads «تمام» and closes the tour for good.
    expect(find.text('تمام'), findsOneWidget);
    await tester.tap(find.text('تمام'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(container.read(tourControllerProvider).active, isFalse);
    expect(container.read(tourSeenProvider), isTrue);
  });

  testWidgets('skipping closes the tour for good', (tester) async {
    final container = await pumpHome(tester);
    await tester.tap(find.text('إلغاء').last);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(container.read(tourControllerProvider).active, isFalse);
    expect(container.read(tourSeenProvider), isTrue);
  });

  testWidgets('a cashier never sees the tour', (tester) async {
    final container = await pumpHome(tester, owner: false);
    expect(container.read(tourControllerProvider).active, isFalse);
  });

  testWidgets('a tour already seen does not start again', (tester) async {
    final container = await pumpHome(tester, seen: true);
    expect(container.read(tourControllerProvider).active, isFalse);
  });

  testWidgets('the tour layer', (tester) async {
    await pumpHome(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/tour_first_step.png'),
    );
  });
}
