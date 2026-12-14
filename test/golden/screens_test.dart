@Tags(['golden'])
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/mocks/mock_owner_api.dart';
import 'package:owner/api/owner_api.dart';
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
import 'package:owner/api/alerts_api.dart';
import 'package:owner/api/calls_api.dart';
import 'package:owner/api/models/calls_report.dart';
import 'package:owner/api/models/owner_alert.dart';
import 'package:owner/api/result.dart';
import 'package:owner/features/calls/controllers/calls_controller.dart';
import 'package:owner/features/calls/ui/calls_day_chart.dart';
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

/// A report whose period matches the range, the way the server answers: days
/// with no calls are simply absent from `series`.
CallsReport _rangeSample({
  required DateTime from,
  required DateTime to,
  required List<int> pattern,
}) {
  final series = <CallsDay>[];
  var cursor = from;
  var i = 0;
  while (!cursor.isAfter(to)) {
    final value = pattern[i % pattern.length];
    if (value > 0) {
      series.add(CallsDay(
        date: cursor,
        incoming: value,
        answered: (value * .84).round(),
        missed: value ~/ 8,
      ));
    }
    cursor = cursor.add(const Duration(days: 1));
    i++;
  }
  final incoming = series.fold(0, (sum, day) => sum + day.incoming);
  final answered = series.fold(0, (sum, day) => sum + day.answered);
  final missed = series.fold(0, (sum, day) => sum + day.missed);
  return CallsReport(
    period: CallsPeriodRange(from: from, to: to, label: 'custom'),
    branch: const CallsBranch(id: 27, name: 'مطعم الريف'),
    summary: CallsSummary(
      incoming: incoming,
      answered: answered,
      missed: missed,
      unknown: 0,
      outgoing: (incoming * .15).round(),
      knownCustomers: (incoming * .6).round(),
      newNumbers: (incoming * .35).round(),
      becameOrders: (incoming * .2).round(),
      avgAnsweredSeconds: 63,
      missedNotCalledBack: missed ~/ 3,
    ),
    series: series,
    hours: const [],
    staff: const [],
    missed: const [],
  );
}

class _FixedBranch extends SelectedBranch {
  _FixedBranch(this.branchId);

  final int? branchId;

  @override
  int? build() => branchId;
}

class _FixedPeriod extends CallsPeriod {
  _FixedPeriod(this.period);

  final String period;

  @override
  String build() => period;
}

class _FixedRange extends CallsRange {
  _FixedRange(this.range);

  final CallsCustomRange? range;

  @override
  CallsCustomRange? build() => range;
}

final _customRange = CallsCustomRange(
  from: DateTime(2026, 11, 15),
  to: DateTime(2026, 12, 14),
);

/// Serves one fixed body, so a captured server response can travel the real
/// client path: Dio → OwnerApi (unwrap `data`) → CallsReport.fromJson.
class _StaticAdapter implements HttpClientAdapter {
  _StaticAdapter(this.body);

  final String body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromString(
        body,
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

class _FakeAlertsApi extends AlertsApi {
  _FakeAlertsApi(this.alerts) : super(OwnerApi(ApiClient(), null));

  final List<OwnerAlert> alerts;

  @override
  Future<AlertsResult> list({int page = 1}) async =>
      AlertsResult(alerts: alerts, mocked: false);
}

/// Fixed timestamps: the screen prints a clock time for today and a date for
/// older alerts, so relative times would make the golden drift on every run.
final _alertsSample = <OwnerAlert>[
  OwnerAlert(
    id: 'n1',
    type: 'approval',
    title: 'طلب موافقة · خصم 15%',
    body: 'سارة أحمد طلبت خصم 15% على فاتورة 420 ج.م',
    branch: 'المعادي',
    createdAt: DateTime(2026, 12, 1, 9, 12),
    read: false,
    url: null,
  ),
  OwnerAlert(
    id: 'n2',
    type: 'device',
    title: 'جهاز فصل · كاشير 2',
    body: 'كاشير 2 في فرع مدينة نصر مش متصل من 12 دقيقة',
    branch: 'مدينة نصر',
    createdAt: DateTime(2026, 12, 1, 8, 47),
    read: false,
    url: null,
  ),
  OwnerAlert(
    id: 'n3',
    type: 'sales_drop',
    title: 'المبيعات أقل من المتوسط',
    body: 'مبيعات النهارده أقل من متوسط آخر 4 أسابيع بنسبة 18%',
    branch: 'المعادي',
    createdAt: DateTime(2026, 12, 1, 8, 2),
    read: true,
    url: null,
  ),
  OwnerAlert(
    id: 'n4',
    type: 'shift',
    title: 'وردية اتقفلت',
    body: 'محمود علي قفل وردية الصبح بفرق 12 ج.م',
    branch: 'المعادي',
    createdAt: DateTime(2026, 11, 30, 16, 30),
    read: true,
    url: null,
  ),
];

class _FakeCallsApi extends CallsApi {
  _FakeCallsApi(this.report) : super(OwnerApi(ApiClient(), null));

  final CallsReport report;

  @override
  Future<ApiResult<CallsReport>> load({
    required String period,
    DateTime? from,
    DateTime? to,
    int? branchId,
  }) async =>
      ApiOk(report);
}

final _callsSample = CallsReport(
  period: CallsPeriodRange(
    from: DateTime(2026, 12, 8),
    to: DateTime(2026, 12, 14),
    label: 'week',
  ),
  branch: const CallsBranch(id: 27, name: 'مطعم الريف'),
  summary: const CallsSummary(
    incoming: 140,
    answered: 118,
    missed: 17,
    unknown: 5,
    outgoing: 22,
    knownCustomers: 96,
    newNumbers: 44,
    becameOrders: 81,
    avgAnsweredSeconds: 63,
    missedNotCalledBack: 6,
  ),
  series: [
    CallsDay(date: DateTime(2026, 12, 12), incoming: 18, answered: 15, missed: 3),
    CallsDay(date: DateTime(2026, 12, 13), incoming: 24, answered: 21, missed: 3),
    CallsDay(date: DateTime(2026, 12, 14), incoming: 31, answered: 27, missed: 4),
  ],
  hours: const [
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 4, 9, 12, 15, 11, 8, 10, 19, 22, 17, 9, 3, 0,
  ],
  staff: const [
    CallsStaffRow(id: 12, name: 'أحمد محمود', handled: 44, becameOrders: 31),
    CallsStaffRow(id: 13, name: 'سارة علي', handled: 28, becameOrders: 19),
  ],
  missed: [
    MissedCall(
      id: 905,
      number: '01001234567',
      startedAt: DateTime(2026, 12, 14, 17, 2),
      customerName: 'أحمد',
      calledBack: false,
    ),
    MissedCall(
      id: 904,
      number: '01112223344',
      startedAt: DateTime(2026, 12, 14, 15, 40),
      customerName: null,
      calledBack: true,
    ),
  ],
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

/// The session the captured body was produced under: one branch, الفرع
/// الرئيسي (id 3), so the picker and the report agree.
class _RealAuthController extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 'real-token',
        userName: 'مالك',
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
      // A production build ships without the mock layer, so a golden cannot
      // rely on a 404 falling back to sample data. The fake below answers from
      // the same sample payloads the mock used, and is injected here only.
      ownerApiProvider.overrideWithValue(_SampleOwnerApi()),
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
    await pumpScreen(
      tester,
      const AlertsScreen(),
      dark: false,
      overrides: [
        alertsApiProvider.overrideWithValue(_FakeAlertsApi(_alertsSample)),
      ],
    );
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/notification_preview.png'),
    );
  });

  testWidgets('alerts light', (tester) async {
    await pumpScreen(
      tester,
      const AlertsScreen(),
      dark: false,
      overrides: [
        alertsApiProvider.overrideWithValue(_FakeAlertsApi(_alertsSample)),
      ],
    );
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
          _FakeCallsApi(CallsReport(
            period: const CallsPeriodRange(label: 'week'),
            branch: null,
            summary: const CallsSummary(
              incoming: 0,
              answered: 0,
              missed: 0,
              unknown: 0,
              outgoing: 0,
              knownCustomers: 0,
              newNumbers: 0,
              becameOrders: 0,
              avgAnsweredSeconds: 0,
              missedNotCalledBack: 0,
            ),
            series: const [],
            hours: const [],
            staff: const [],
            missed: const [],
          )),
        ),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_empty.png'),
    );
  });

  testWidgets('calls custom range', (tester) async {
    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      overrides: [
        callsApiProvider.overrideWithValue(_FakeCallsApi(_callsSample)),
        callsPeriodProvider.overrideWith(() => _FixedPeriod('custom')),
        callsRangeProvider.overrideWith(() => _FixedRange(_customRange)),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_custom.png'),
    );
  });

  testWidgets('calls range sheet', (tester) async {
    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      overrides: [
        callsApiProvider.overrideWithValue(_FakeCallsApi(_callsSample)),
        callsRangeProvider.overrideWith(() => _FixedRange(_customRange)),
      ],
    );
    await tester.tap(find.text('مخصص'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_range_sheet.png'),
    );
  });

  testWidgets('calls range sheet over the cap', (tester) async {
    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      overrides: [
        callsApiProvider.overrideWithValue(_FakeCallsApi(_callsSample)),
        callsRangeProvider.overrideWith(
          () => _FixedRange(CallsCustomRange(
            from: DateTime(2026, 8, 1),
            to: DateTime(2026, 12, 14),
          )),
        ),
      ],
    );
    await tester.tap(find.text('مخصص'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_range_sheet_long.png'),
    );
  });

  testWidgets('calls custom 30 days', (tester) async {
    final from = DateTime(2026, 11, 15);
    final to = DateTime(2026, 12, 14);
    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      overrides: [
        callsApiProvider.overrideWithValue(_FakeCallsApi(_rangeSample(
          from: from,
          to: to,
          pattern: const [31, 24, 18, 0, 0, 22, 17, 11, 9, 0, 5, 14, 12, 0],
        ))),
        callsPeriodProvider.overrideWith(() => _FixedPeriod('custom')),
        callsRangeProvider.overrideWith(
          () => _FixedRange(CallsCustomRange(from: from, to: to)),
        ),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_custom_30.png'),
    );
  });

  testWidgets('calls custom 14 days', (tester) async {
    final from = DateTime(2026, 12, 1);
    final to = DateTime(2026, 12, 14);
    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      overrides: [
        callsApiProvider.overrideWithValue(_FakeCallsApi(_rangeSample(
          from: from,
          to: to,
          pattern: const [12, 0, 8, 21, 17, 0, 9, 14, 6, 0, 3, 11, 19, 5],
        ))),
        callsPeriodProvider.overrideWith(() => _FixedPeriod('custom')),
        callsRangeProvider.overrideWith(
          () => _FixedRange(CallsCustomRange(from: from, to: to)),
        ),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_custom_14.png'),
    );
  });

  testWidgets('calls custom 90 days', (tester) async {
    final from = DateTime(2026, 9, 16);
    final to = DateTime(2026, 12, 14);
    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      overrides: [
        callsApiProvider.overrideWithValue(_FakeCallsApi(_rangeSample(
          from: from,
          to: to,
          pattern: const [
            28, 22, 17, 13, 11, 9, 6,
            0, 0, 0, 0, 0, 0, 0,
            34, 27, 21, 16, 12, 10, 7,
            25, 19, 15, 0, 0, 24, 18,
          ],
        ))),
        callsPeriodProvider.overrideWith(() => _FixedPeriod('custom')),
        callsRangeProvider.overrideWith(
          () => _FixedRange(CallsCustomRange(from: from, to: to)),
        ),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_custom_90.png'),
    );
  });

  // Renders the screen from a real response body once one is captured into
  // test/fixtures/calls_real.json; skipped until then so the suite stays green.
  testWidgets('calls real payload', (tester) async {
    final file = File('test/fixtures/calls_real.json');
    if (!file.existsSync()) {
      markTestSkipped('no real payload yet');
      return;
    }
    final body = file.readAsStringSync();
    final dio = Dio(BaseOptions(
      baseUrl: 'https://pos.example.test/api/application-integration',
      validateStatus: (_) => true,
    ))
      ..httpClientAdapter = _StaticAdapter(body);
    final api = CallsApi(OwnerApi(
      ApiClient(dio: dio),
      const Session(
        token: 'real-token',
        userName: 'مالك',
        restaurantName: 'مطعم الريف',
        branchId: 3,
      ),
    ));

    await pumpScreen(
      tester,
      const CallsReportScreen(),
      dark: false,
      // The captured body is for الفرع الرئيسي, so the session and the picker
      // are that branch too; signedIn stays false because the session is
      // supplied by the override below.
      signedIn: false,
      overrides: [
        callsApiProvider.overrideWithValue(api),
        authControllerProvider.overrideWith(_RealAuthController.new),
        selectedBranchProvider.overrideWith(() => _FixedBranch(3)),
      ],
    );

    // Real zeros, and nothing that reads as a broken number.
    expect(find.text('مفيش مكالمات في الفترة دي'), findsOneWidget);
    expect(find.byType(CallsDayChart), findsNothing);
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((widget) => widget.data ?? '')
        .toList();
    for (final text in texts) {
      expect(text.contains('NaN'), isFalse, reason: 'NaN rendered: $text');
      expect(text.contains('Infinity'), isFalse,
          reason: 'Infinity rendered: $text');
    }

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calls_real.png'),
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


/// Answers every owner endpoint from the app's sample payloads.
///
/// The mock fallback was removed from the shipped app (mockOnMissingRoute), so
/// a golden that wants the sample screens asks for them here instead.
class _SampleOwnerApi extends OwnerApi {
  _SampleOwnerApi() : super(ApiClient(), null);

  OwnerResult _answer(String path, Map<String, dynamic>? query) {
    final mock = MockOwnerApi.handle(path, query);
    if (mock == null) {
      throw ApiError(message: 'no_sample_for_$path', status: 404);
    }
    return OwnerResult(mock, mocked: true);
  }

  @override
  Future<OwnerResult> get(
    String path, {
    Map<String, dynamic>? query,
    bool allowMock = true,
  }) async =>
      _answer(path, query);

  @override
  Future<OwnerResult> put(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async =>
      _answer(path, query);

  @override
  Future<OwnerResult> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) async =>
      _answer(path, query);

  @override
  Future<OwnerResult> delete(String path) async => _answer(path, null);
}
