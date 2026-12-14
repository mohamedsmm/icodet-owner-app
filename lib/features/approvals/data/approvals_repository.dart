import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/owner_api.dart';
import '../../../core/providers.dart';
import '../domain/approval_request.dart';

final approvalsRepositoryProvider = Provider<ApprovalsRepository>(
  (ref) => ApprovalsRepository(ref.watch(ownerApiProvider)),
);

class ApprovalsResult {
  const ApprovalsResult({required this.requests, required this.mocked});

  final List<ApprovalRequest> requests;
  final bool mocked;
}

class ApprovalsRepository {
  ApprovalsRepository(this._api);

  final OwnerApi _api;

  Future<ApprovalsResult> pending() async {
    final result = await _api.get(
      '/owner/approval-requests',
      query: {'status': 'pending', 'date': 'today'},
    );
    return ApprovalsResult(
      requests: _list(result.data),
      mocked: result.mocked,
    );
  }

  Future<ApprovalsResult> decided() async {
    final result = await _api.get(
      '/owner/approval-requests',
      query: {'status': 'decided', 'date': 'today'},
    );
    return ApprovalsResult(
      requests: _list(result.data),
      mocked: result.mocked,
    );
  }

  /// POST /owner/approval-requests/{uuid}/decide
  Future<void> decide({
    required String uuid,
    required bool approve,
    String? note,
    bool biometricConfirmed = false,
  }) async {
    await _api.post(
      '/owner/approval-requests/$uuid/decide',
      body: {
        'decision': approve ? 'approve' : 'reject',
        if (note != null && note.isNotEmpty) 'note': note,
      },
      headers: {if (biometricConfirmed) 'X-Biometric-Confirmed': '1'},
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
