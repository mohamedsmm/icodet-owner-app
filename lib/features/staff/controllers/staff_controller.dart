import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_error.dart';
import '../../../core/providers.dart';
import '../data/staff_repository.dart';
import '../domain/staff_member.dart';

class StaffState {
  const StaffState({
    required this.staff,
    required this.mocked,
    required this.fetchedAt,
  });

  final List<StaffMember> staff;
  final bool mocked;
  final DateTime fetchedAt;

  int get activeCount => staff.where((member) => member.active).length;

  StaffState copyWith({List<StaffMember>? staff}) => StaffState(
        staff: staff ?? this.staff,
        mocked: mocked,
        fetchedAt: fetchedAt,
      );
}

final staffControllerProvider =
    AsyncNotifierProvider<StaffController, StaffState>(StaffController.new);

class StaffController extends AsyncNotifier<StaffState> {
  @override
  Future<StaffState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final result = await ref.read(staffRepositoryProvider).list();
    return StaffState(
      staff: result.staff,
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

  /// Optimistic toggle. Turning a member off revokes their access server side.
  Future<bool> setActive(StaffMember member, bool active) async {
    final current = state.value;
    if (current == null) return false;
    state = AsyncData(current.copyWith(
      staff: current.staff
          .map((each) => each.id == member.id ? each.copyWith(active: active) : each)
          .toList(growable: false),
    ));
    try {
      await ref.read(staffRepositoryProvider).setActive(member.id, active);
      return true;
    } on ApiError {
      state = AsyncData(current);
      return false;
    }
  }

  Future<StaffActivationCode> activationCode(StaffMember member) =>
      ref.read(staffRepositoryProvider).activationCode(member.id);

  Future<bool> add({
    required String name,
    required String email,
    required String phone,
    required String password,
    required int roleId,
    required int branchId,
    String? posPin,
  }) async {
    try {
      await ref.read(staffRepositoryProvider).create(
            name: name,
            email: email,
            phone: phone,
            password: password,
            roleId: roleId,
            branchId: branchId,
            posPin: posPin,
          );
      await refresh();
      return true;
    } on ApiError {
      return false;
    }
  }

  Future<List<StaffRole>> roles() =>
      ref.read(staffRepositoryProvider).roles();
}
