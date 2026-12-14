import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import '../../../core/providers.dart';
import 'package:owner/api/reports_api.dart';
import 'package:owner/api/models/sales_report.dart';

class ReportPeriodOption {
  const ReportPeriodOption(this.value);
  final String value;
}

/// day | week | month — shared by every reports section.
class SelectedPeriod extends Notifier<String> {
  @override
  String build() => 'week';

  void select(String period) => state = period;
}

final selectedPeriodProvider =
    NotifierProvider<SelectedPeriod, String>(SelectedPeriod.new);

class SalesReportState {
  const SalesReportState({
    required this.report,
    required this.mocked,
    required this.fetchedAt,
  });

  final SalesReport report;
  final bool mocked;
  final DateTime fetchedAt;
}

final salesReportControllerProvider =
    AsyncNotifierProvider<SalesReportController, SalesReportState>(
        SalesReportController.new);

class SalesReportController extends AsyncNotifier<SalesReportState> {
  @override
  Future<SalesReportState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final period = ref.watch(selectedPeriodProvider);
    final branchId = ref.watch(selectedBranchProvider);
    return _load(period, branchId);
  }

  Future<SalesReportState> _load(String period, int? branchId) async {
    final result = await ref
        .read(reportsApiProvider)
        .sales(period: period, branchId: branchId);
    return SalesReportState(
      report: result.report,
      mocked: result.mocked,
      fetchedAt: DateTime.now(),
    );
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await _load(
        ref.read(selectedPeriodProvider),
        ref.read(selectedBranchProvider),
      ));
    } on ApiError catch (error, stack) {
      if (state.value == null) state = AsyncError(error, stack);
    }
  }
}
