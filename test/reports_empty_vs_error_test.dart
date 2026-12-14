import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/models/sales_report.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/reports/controllers/report_sections_controller.dart';
import 'package:owner/features/reports/ui/report_sections.dart';

final _period = ReportPeriod.fromJson(const {'label': 'الأسبوع'});

class _ItemsController extends ItemsReportController {
  _ItemsController({required this.fails});

  final bool fails;

  @override
  Future<ItemsState> build() async {
    if (fails) throw const ApiError(message: 'down', status: 500);
    return ItemsState(
      report: ItemsReport(period: _period, items: const []),
      mocked: false,
      fetchedAt: DateTime(2026, 12, 14),
    );
  }
}

class _StaffController extends StaffReportController {
  _StaffController({required this.fails});

  final bool fails;

  @override
  Future<StaffState> build() async {
    if (fails) throw const ApiError(message: 'down', status: 500);
    return StaffState(
      report: StaffReport(period: _period, staff: const []),
      mocked: false,
      fetchedAt: DateTime(2026, 12, 14),
    );
  }
}

Future<void> _pump(
    WidgetTester tester, Widget child, ProviderContainer container) async {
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
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('an empty items list says there is no data', (tester) async {
    await _pump(
        tester,
        const ItemsSection(),
        ProviderContainer(overrides: [
          itemsReportControllerProvider
              .overrideWith(() => _ItemsController(fails: false)),
        ]));
    expect(find.text('لا توجد بيانات'), findsOneWidget);
    expect(find.text('تعذّر تحميل التقرير'), findsNothing);
  });

  testWidgets('a failed items request shows the error, not "no data"',
      (tester) async {
    await _pump(
        tester,
        const ItemsSection(),
        ProviderContainer(overrides: [
          itemsReportControllerProvider
              .overrideWith(() => _ItemsController(fails: true)),
        ]));
    expect(find.text('تعذّر تحميل التقرير'), findsOneWidget);
    expect(find.text('لا توجد بيانات'), findsNothing);
  });

  testWidgets('an empty staff list says there is no data', (tester) async {
    await _pump(
        tester,
        const StaffSection(),
        ProviderContainer(overrides: [
          staffReportControllerProvider
              .overrideWith(() => _StaffController(fails: false)),
        ]));
    expect(find.text('لا توجد بيانات'), findsOneWidget);
    expect(find.text('تعذّر تحميل التقرير'), findsNothing);
  });

  testWidgets('a failed staff request shows the error, not "no data"',
      (tester) async {
    await _pump(
        tester,
        const StaffSection(),
        ProviderContainer(overrides: [
          staffReportControllerProvider
              .overrideWith(() => _StaffController(fails: true)),
        ]));
    expect(find.text('تعذّر تحميل التقرير'), findsOneWidget);
    expect(find.text('لا توجد بيانات'), findsNothing);
  });
}
