import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import '../../../core/providers.dart';
import 'package:owner/api/approvals_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/models/approval_request.dart';

class ApprovalsState {
  const ApprovalsState({
    required this.pending,
    required this.decided,
    required this.mocked,
    required this.fetchedAt,
    this.decidedUnavailable = false,
  });

  final List<ApprovalRequest> pending;
  final List<ApprovalRequest> decided;
  final bool mocked;
  final DateTime fetchedAt;

  /// True when the decided list could not be read while the pending one could.
  /// The screen says so instead of showing an empty «تم البت فيها» list, which
  /// would claim nothing was decided.
  final bool decidedUnavailable;

  int get pendingCount => pending.length;

  ApprovalsState copyWith({
    List<ApprovalRequest>? pending,
    List<ApprovalRequest>? decided,
    bool? mocked,
    DateTime? fetchedAt,
    bool? decidedUnavailable,
  }) =>
      ApprovalsState(
        pending: pending ?? this.pending,
        decided: decided ?? this.decided,
        mocked: mocked ?? this.mocked,
        fetchedAt: fetchedAt ?? this.fetchedAt,
        decidedUnavailable: decidedUnavailable ?? this.decidedUnavailable,
      );
}

final approvalsControllerProvider =
    AsyncNotifierProvider<ApprovalsController, ApprovalsState>(
        ApprovalsController.new);

class ApprovalsController extends AsyncNotifier<ApprovalsState> {
  @override
  Future<ApprovalsState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    return _load();
  }

  /// The two lists are read independently. The pending list is what the owner
  /// acts on, so it decides whether the screen has failed at all; a decided list
  /// that could not be read is said out loud instead of shown as empty.
  Future<ApprovalsState> _load() async {
    final repo = ref.read(approvalsApiProvider);
    final pendingResult = await repo.pending();
    final decidedResult = await repo.decided();

    final pending = switch (pendingResult) {
      ApiOk<ApprovalsResult>(:final value) => value,
      ApiFailure<ApprovalsResult>(:final message, :final error) =>
        throw ApiMessage(message, error: error),
    };
    final decided = switch (decidedResult) {
      ApiOk<ApprovalsResult>(:final value) => value,
      ApiFailure<ApprovalsResult>() => null,
    };

    return ApprovalsState(
      pending: pending.requests,
      decided: decided?.requests ?? const <ApprovalRequest>[],
      mocked: pending.mocked || (decided?.mocked ?? false),
      fetchedAt: DateTime.now(),
      decidedUnavailable: decided == null,
    );
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await _load());
    } on Object catch (error, stack) {
      if (state.value == null) {
        state = AsyncError(error, stack);
      }
    }
  }

  /// Optimistic: the card leaves the list before the server answers, and comes
  /// back if the request was already decided (409) or expired (410).
  Future<ApprovalDecisionResult> decide(
    ApprovalRequest request, {
    required bool approve,
    String? note,
    bool biometricConfirmed = false,
  }) async {
    final current = state.value;
    if (current == null) return ApprovalDecisionResult.failed;
    state = AsyncData(current.copyWith(
      pending: current.pending
          .where((item) => item.uuid != request.uuid)
          .toList(growable: false),
    ));

    try {
      final result = await ref.read(approvalsApiProvider).decide(
            uuid: request.uuid,
            approve: approve,
            note: note,
            biometricConfirmed: biometricConfirmed,
          );
      if (result case ApiOk<void>()) {
        return approve
            ? ApprovalDecisionResult.approved
            : ApprovalDecisionResult.rejected;
      }
      final error = (result as ApiFailure<void>).error;
      final restored = state.value ?? current;
      final withoutMine = restored.pending
          .where((item) => item.uuid != request.uuid)
          .toList();
      final ordered = [...withoutMine, request]
        ..sort((a, b) {
          final aAt = a.expiresAt;
          final bAt = b.expiresAt;
          if (aAt == null || bAt == null) return 0;
          return aAt.compareTo(bAt);
        });
      state = AsyncData(restored.copyWith(pending: ordered));

      return switch (error.code) {
        'already_decided' => ApprovalDecisionResult.alreadyDecided,
        'expired' => ApprovalDecisionResult.expired,
        _ => error.status == 409
            ? ApprovalDecisionResult.alreadyDecided
            : error.status == 410
                ? ApprovalDecisionResult.expired
                : ApprovalDecisionResult.failed,
      };
    } on Object {
      final restored = state.value ?? current;
      state = AsyncData(restored.copyWith(
        pending: [...restored.pending, request]
          ..sort((a, b) {
            final aAt = a.expiresAt;
            final bAt = b.expiresAt;
            if (aAt == null || bAt == null) return 0;
            return aAt.compareTo(bAt);
          }),
      ));
      return ApprovalDecisionResult.failed;
    }
  }
}

/// Current time corrected by the server clock offset (approval countdown).
final serverNowProvider = Provider<DateTime>((ref) {
  final client = ref.watch(apiClientProvider);
  return client.serverNow;
});
