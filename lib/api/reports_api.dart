import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/owner_api.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/api/models/sales_report.dart';

final reportsApiProvider = Provider<ReportsApi>(
  (ref) => ReportsApi(ref.watch(ownerApiProvider)),
);

class SalesReportResult {
  const SalesReportResult({required this.report, required this.mocked});

  final SalesReport report;
  final bool mocked;
}

class ItemsReportResult {
  const ItemsReportResult({required this.report, required this.mocked});

  final ItemsReport report;
  final bool mocked;
}

class StaffReportResult {
  const StaffReportResult({required this.report, required this.mocked});

  final StaffReport report;
  final bool mocked;
}

class HoursReportResult {
  const HoursReportResult({required this.report, required this.mocked});

  final HoursReport report;
  final bool mocked;
}

class ReportsApi {
  ReportsApi(this._api);

  final OwnerApi _api;

  /// The screen's chip reads `day`, but the endpoint validates `today`; sending
  /// `day` answered 422 and took the whole day report down with it.
  static String apiPeriod(String period) => period == 'day' ? 'today' : period;

  Future<OwnerResult> _section({
    required String section,
    required String period,
    int? branchId,
  }) =>
      _api.get(
        '/owner/reports/sales',
        query: {
          'period': apiPeriod(period),
          'section': section,
          'branch_id': ?branchId,
        },
      );

  /// GET /owner/reports/sales?section=sales
  Future<SalesReportResult> sales({
    required String period,
    int? branchId,
  }) async {
    final result =
        await _section(section: 'sales', period: period, branchId: branchId);
    return SalesReportResult(
      report: SalesReport.fromJson(result.data),
      mocked: result.mocked,
    );
  }

  Future<ItemsReportResult> items({
    required String period,
    int? branchId,
  }) async {
    final result =
        await _section(section: 'items', period: period, branchId: branchId);
    return ItemsReportResult(
      report: ItemsReport.fromJson(result.data),
      mocked: result.mocked,
    );
  }

  Future<StaffReportResult> staff({
    required String period,
    int? branchId,
  }) async {
    final result =
        await _section(section: 'staff', period: period, branchId: branchId);
    return StaffReportResult(
      report: StaffReport.fromJson(result.data),
      mocked: result.mocked,
    );
  }

  Future<HoursReportResult> hours({
    required String period,
    int? branchId,
  }) async {
    final result =
        await _section(section: 'hours', period: period, branchId: branchId);
    return HoursReportResult(
      report: HoursReport.fromJson(result.data),
      mocked: result.mocked,
    );
  }
}
