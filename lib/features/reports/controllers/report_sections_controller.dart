import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import '../../../core/providers.dart';
import 'package:owner/api/reports_api.dart';
import 'package:owner/api/models/sales_report.dart';
import 'sales_report_controller.dart';

/// Which reports section is open: sales | items | staff | hours.
class SelectedSection extends Notifier<String> {
  @override
  String build() => 'sales';

  void select(String section) => state = section;
}

final selectedSectionProvider =
    NotifierProvider<SelectedSection, String>(SelectedSection.new);

class ItemsState {
  const ItemsState({
    required this.report,
    required this.mocked,
    required this.fetchedAt,
  });

  final ItemsReport report;
  final bool mocked;
  final DateTime fetchedAt;
}

class StaffState {
  const StaffState({
    required this.report,
    required this.mocked,
    required this.fetchedAt,
  });

  final StaffReport report;
  final bool mocked;
  final DateTime fetchedAt;
}

class HoursState {
  const HoursState({
    required this.report,
    required this.mocked,
    required this.fetchedAt,
  });

  final HoursReport report;
  final bool mocked;
  final DateTime fetchedAt;
}

final itemsReportControllerProvider =
    AsyncNotifierProvider<ItemsReportController, ItemsState>(
        ItemsReportController.new);

final staffReportControllerProvider =
    AsyncNotifierProvider<StaffReportController, StaffState>(
        StaffReportController.new);

final hoursReportControllerProvider =
    AsyncNotifierProvider<HoursReportController, HoursState>(
        HoursReportController.new);

class ItemsReportController extends AsyncNotifier<ItemsState> {
  @override
  Future<ItemsState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final result = await ref.read(reportsApiProvider).items(
          period: ref.watch(selectedPeriodProvider),
          branchId: ref.watch(selectedBranchProvider),
        );
    return ItemsState(
      report: result.report,
      mocked: result.mocked,
      fetchedAt: DateTime.now(),
    );
  }

  /// Re-runs the query for the current period and branch.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

class StaffReportController extends AsyncNotifier<StaffState> {
  @override
  Future<StaffState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final result = await ref.read(reportsApiProvider).staff(
          period: ref.watch(selectedPeriodProvider),
          branchId: ref.watch(selectedBranchProvider),
        );
    return StaffState(
      report: result.report,
      mocked: result.mocked,
      fetchedAt: DateTime.now(),
    );
  }

  /// Re-runs the query for the current period and branch.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

class HoursReportController extends AsyncNotifier<HoursState> {
  @override
  Future<HoursState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final result = await ref.read(reportsApiProvider).hours(
          period: ref.watch(selectedPeriodProvider),
          branchId: ref.watch(selectedBranchProvider),
        );
    return HoursState(
      report: result.report,
      mocked: result.mocked,
      fetchedAt: DateTime.now(),
    );
  }

  /// Re-runs the query for the current period and branch.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}
