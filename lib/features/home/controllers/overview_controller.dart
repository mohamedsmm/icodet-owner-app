import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import '../../../core/providers.dart';
import 'package:owner/api/home_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/models/overview.dart';

class OverviewState {
  const OverviewState({
    required this.overview,
    required this.mocked,
    required this.fetchedAt,
    required this.fromCache,
  });

  final Overview overview;

  /// True when the payload came from the local mock.
  final bool mocked;
  final DateTime fetchedAt;

  /// True while the screen is showing the last saved copy.
  final bool fromCache;

  OverviewState copyWith({bool? mocked, DateTime? fetchedAt, bool? fromCache}) =>
      OverviewState(
        overview: overview,
        mocked: mocked ?? this.mocked,
        fetchedAt: fetchedAt ?? this.fetchedAt,
        fromCache: fromCache ?? this.fromCache,
      );
}

final overviewControllerProvider =
    AsyncNotifierProvider<OverviewController, OverviewState>(
        OverviewController.new);

class OverviewController extends AsyncNotifier<OverviewState> {
  static String _keyFor(int? branchId) =>
      'owner_overview:${branchId ?? 'all'}';

  @override
  Future<OverviewState> build() async {
    // Wait for the session: the owner API needs it to know whether to use the
    // live endpoints or the demo mock.
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final branchId = ref.watch(selectedBranchProvider);
    final cached = ref.read(offlineCacheProvider).read(_keyFor(branchId));
    if (cached != null) {
      return OverviewState(
        overview: Overview.fromJson(cached.json),
        mocked: false,
        fetchedAt: cached.fetchedAt,
        fromCache: true,
      );
    }
    return _fetch(branchId);
  }

  Future<OverviewState> _fetch(int? branchId) async {
    final result = await ref
        .read(ownerOverviewRepositoryProvider)
        .fetch(branchId: branchId);
    switch (result) {
      case ApiOk<OverviewResult>(:final value):
        final now = DateTime.now();
        // The cache write must never delay the screen.
        unawaited(ref
            .read(offlineCacheProvider)
            .write(_keyFor(branchId), value.raw, now));
        return OverviewState(
          overview: value.overview,
          mocked: value.mocked,
          fetchedAt: now,
          fromCache: false,
        );
      case ApiFailure<OverviewResult>(:final message, :final error):
        throw ApiMessage(message, error: error);
    }
  }

  /// Pull-to-refresh and the 60 second poll. Keeps stale data on failure.
  Future<void> refresh() async {
    final branchId = ref.read(selectedBranchProvider);
    try {
      final next = await _fetch(branchId);
      state = AsyncData(next);
    } on Object catch (error, stack) {
      if (state.value == null) {
        state = AsyncError(error, stack);
      } else {
        state = AsyncData(state.value!.copyWith(fromCache: true));
      }
    }
  }
}
