import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/calls_api.dart';
import 'package:owner/api/models/calls_report.dart';
import 'package:owner/api/result.dart';
import '../../../core/providers.dart';

/// Day, week or month, same three choices as the reports screen.
class CallsPeriod extends Notifier<String> {
  @override
  String build() => 'week';

  void select(String period) => state = period;
}

final callsPeriodProvider =
    NotifierProvider<CallsPeriod, String>(CallsPeriod.new);

final callsControllerProvider =
    AsyncNotifierProvider<CallsController, CallsReport>(CallsController.new);

class CallsController extends AsyncNotifier<CallsReport> {
  @override
  Future<CallsReport> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiMessage('سجّل الدخول لعرض المكالمات');
    }
    final period = ref.watch(callsPeriodProvider);
    final branchId = ref.watch(selectedBranchProvider);
    final now = DateTime.now();
    final from = switch (period) {
      'day' => DateTime(now.year, now.month, now.day),
      'month' => DateTime(now.year, now.month, 1),
      _ => DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6)),
    };

    final result = await ref.read(callsApiProvider).load(
          from: from,
          to: now,
          branchId: branchId,
        );
    return switch (result) {
      ApiOk<CallsReport>(:final value) => value,
      ApiFailure<CallsReport>(:final message, :final error) =>
        throw ApiMessage(message, error: error),
    };
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}
