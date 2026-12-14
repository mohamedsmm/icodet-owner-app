import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import 'package:owner/api/result.dart';
import '../../../core/providers.dart';
import 'package:owner/api/staff_api.dart';
import 'package:owner/api/models/staff_member.dart';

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
    final result = (await ref.read(staffApiProvider).list()).unwrap();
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
      await ref.read(staffApiProvider).setActive(member.id, active);
      return true;
    } on ApiError {
      state = AsyncData(current);
      return false;
    }
  }

  Future<StaffActivationCode> activationCode(StaffMember member) async =>
      (await ref.read(staffApiProvider).activationCode(member.id)).unwrap();

  /// Adds a staff member. On failure the answer carries the sentence to show:
  /// the server's own field errors when it sent any, because «حصل خطأ» hides
  /// which field it refused and the owner cannot fix what he cannot see.
  Future<({bool ok, String? message})> add({
    required String name,
    required String email,
    required String phone,
    required String password,
    required int roleId,
    required int branchId,
    String? posPin,
  }) async {
    try {
      (await ref.read(staffApiProvider).create(
        name: name,
        email: email,
        phone: phone,
        password: password,
        roleId: roleId,
        branchId: branchId,
        posPin: posPin,
      ))
          .unwrap();
      await refresh();
      return (ok: true, message: null);
    } on ApiError catch (error) {
      return (ok: false, message: _refusal(error));
    }
  }

  static String? _refusal(ApiError error) {
    final fields = error.errors;
    if (fields != null && fields.isNotEmpty) {
      final lines = <String>[];
      for (final entry in fields.entries) {
        final text = entry.value.join('، ');
        if (text.isEmpty) continue;
        lines.add('${entry.key}: $text');
      }
      if (lines.isNotEmpty) return lines.join('\n');
    }
    if (error.isNetwork || error.isTimeout) return null;
    return error.message.isEmpty ? null : error.message;
  }

  Future<List<StaffRole>> roles() async =>
      (await ref.read(staffApiProvider).roles()).unwrap();
}
