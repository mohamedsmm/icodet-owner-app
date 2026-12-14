import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import 'package:owner/api/result.dart';
import '../../../core/providers.dart';
import 'package:owner/api/shifts_api.dart';
import 'package:owner/api/models/shift_session.dart';

class ShiftsState {
  const ShiftsState({
    required this.shifts,
    required this.mocked,
    required this.fetchedAt,
  });

  final List<ShiftSession> shifts;
  final bool mocked;
  final DateTime fetchedAt;

  List<ShiftSession> get open =>
      shifts.where((shift) => shift.isOpen).toList(growable: false);

  List<ShiftSession> get closed =>
      shifts.where((shift) => !shift.isOpen).toList(growable: false);
}

final shiftsControllerProvider =
    AsyncNotifierProvider<ShiftsController, ShiftsState>(ShiftsController.new);

class ShiftsController extends AsyncNotifier<ShiftsState> {
  @override
  Future<ShiftsState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final result = (await ref
            .read(shiftsApiProvider)
            .list(branchId: ref.watch(selectedBranchProvider)))
        .unwrap();
    return ShiftsState(
      shifts: result.shifts,
      mocked: result.mocked,
      fetchedAt: DateTime.now(),
    );
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await build());
    } on ApiError catch (error, stack) {
      if (state.value == null) state = AsyncError(error, stack);
    }
  }
}
