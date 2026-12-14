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
  });

  final List<ApprovalRequest> pending;
  final List<ApprovalRequest> decided;
  final bool mocked;
  final DateTime fetchedAt;

  int get pendingCount => pending.length;

  ApprovalsState copyWith({
    List<ApprovalRequest>? pending,
    List<ApprovalRequest>? decided,
    bool? mocked,
    DateTime? fetchedAt,
  }) =>
      ApprovalsState(
        pending: pending ?? this.pending,
        decided: decided ?? this.decided,
        mocked: mocked ?? this.mocked,
        fetchedAt: fetchedAt ?? this.fetchedAt,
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

  Future<ApprovalsState> _load() async {
    final repo = ref.read(approvalsApiProvider);
    final results = await Future.wait([repo.pending(), repo.decided()]);
    for (final result in results) {
      if (result case ApiFailure<ApprovalsResult>(
        :final message,
        :final error
      )) {
        throw ApiMessage(message, error: error);
      }
    }
    final pending = results[0].valueOrNull!;
    final decided = results[1].valueOrNull!;
    return ApprovalsState(
      pending: pending.requests,
      decided: decided.requests,
      mocked: pending.mocked || decided.mocked,
      fetchedAt: DateTime.now(),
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
