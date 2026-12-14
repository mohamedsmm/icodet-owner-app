import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/calls_api.dart';
import 'package:owner/api/models/calls_report.dart';
import 'package:owner/api/result.dart';
import '../../../core/providers.dart';

/// A custom period: two dates, at most [maxDays] apart in one request.
class CallsCustomRange {
  const CallsCustomRange({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  /// The endpoint takes one request per range and refuses anything longer.
  static const maxDays = 92;

  /// Inclusive day count, so 14/12 to 14/12 is one day.
  int get days => to.difference(from).inDays + 1;

  bool get isValid => days >= 1 && days <= maxDays;
}

/// The custom range the screen last applied, or null while a preset is active.
class CallsRange extends Notifier<CallsCustomRange?> {
  @override
  CallsCustomRange? build() => null;

  void select(CallsCustomRange range) => state = range;

  void clear() => state = null;
}

final callsRangeProvider =
    NotifierProvider<CallsRange, CallsCustomRange?>(CallsRange.new);

/// today, yesterday, week, month or custom — the periods the endpoint accepts.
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
    final selected = ref.watch(callsPeriodProvider);
    final range = ref.watch(callsRangeProvider);
    final branchId = ref.watch(selectedBranchProvider);

    // A custom period without a range falls back to the week rather than
    // sending an empty from/to to the server.
    final custom = selected == 'custom' && (range?.isValid ?? false);
    final period = selected == 'custom' ? (custom ? 'custom' : 'week') : selected;

    final result = await ref.read(callsApiProvider).load(
          period: period,
          from: custom ? range!.from : null,
          to: custom ? range!.to : null,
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
