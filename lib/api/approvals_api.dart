import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/messages.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/api/models/approval_request.dart';

final approvalsApiProvider = Provider<ApprovalsApi>(
  (ref) => ApprovalsApi(ref.watch(ownerApiProvider)),
);

class ApprovalsResult {
  const ApprovalsResult({required this.requests, required this.mocked});

  final List<ApprovalRequest> requests;
  final bool mocked;
}

class ApprovalsApi {
  ApprovalsApi(this._api);

  final OwnerApi _api;

  Future<ApiResult<ApprovalsResult>> pending() => _load('pending');

  Future<ApiResult<ApprovalsResult>> decided() => _load('decided');

  Future<ApiResult<ApprovalsResult>> _load(String status) {
    return guard<ApprovalsResult>(
      () async {
        final result = await _api.get(
          '/owner/approval-requests',
          query: {'status': status, 'date': 'today'},
        );
        return ApprovalsResult(
          requests: _list(result.data),
          mocked: result.mocked,
        );
      },
      networkMessage: ApiMessages.network,
      genericMessage: ApiMessages.generic,
      mocked: (value) => value.mocked,
    );
  }

  /// POST /owner/approval-requests/{uuid}/decide
  Future<ApiResult<void>> decide({
    required String uuid,
    required bool approve,
    String? note,
    bool biometricConfirmed = false,
  }) {
    return guard<void>(
      () async {
        await _api.post(
          '/owner/approval-requests/$uuid/decide',
          body: {
            'decision': approve ? 'approve' : 'reject',
            if (note != null && note.isNotEmpty) 'note': note,
          },
          headers: {if (biometricConfirmed) 'X-Biometric-Confirmed': '1'},
        );
      },
      networkMessage: ApiMessages.network,
      genericMessage: ApiMessages.generic,
    );
  }

  static List<ApprovalRequest> _list(Map<String, dynamic> data) {
    final raw = data['requests'] ?? data['data'] ?? data['items'];
    final list = raw is List ? raw : (data['requests'] is Map ? const [] : const []);
    return list
        .whereType<Map>()
        .map((e) => ApprovalRequest.fromJson(Map<String, dynamic>.from(e)))
        .where((request) => request.uuid.isNotEmpty)
        .toList(growable: false);
  }
}
