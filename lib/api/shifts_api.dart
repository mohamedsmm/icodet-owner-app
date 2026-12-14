import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/guard_write.dart';
import 'package:owner/api/messages.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/api/models/shift_session.dart';

final shiftsApiProvider = Provider<ShiftsApi>(
  (ref) => ShiftsApi(ref.watch(ownerApiProvider)),
);

class ShiftsResult {
  const ShiftsResult({required this.shifts, required this.mocked});

  final List<ShiftSession> shifts;
  final bool mocked;
}

class ShiftResult {
  const ShiftResult({required this.shift, required this.mocked});

  final ShiftSession shift;
  final bool mocked;
}

class ShiftsApi {
  ShiftsApi(this._api);

  final OwnerApi _api;

  Future<ApiResult<ShiftsResult>> list({int? branchId}) =>
      guard<ShiftsResult>(
        () async {
          final result = await _api.get(
            '/owner/shifts',
            query: {'date': 'today', 'branch_id': ?branchId},
          );
          return ShiftsResult(
            shifts: _list(result.data),
            mocked: result.mocked,
          );
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
        mocked: (value) => value.mocked,
      );

  Future<ApiResult<ShiftResult>> detail(int id) => guard<ShiftResult>(
        () async {
          final result = await _api.get('/owner/shifts/$id');
          return ShiftResult(
            shift: ShiftSession.fromJson(result.data),
            mocked: result.mocked,
          );
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
        mocked: (value) => value.mocked,
      );

  Future<ApiResult<void>> approve(int id) =>
      guardWrite(() => _api.post('/owner/shifts/$id/approve'));

  Future<ApiResult<void>> requestExplanation(int id, {String? note}) =>
      guardWrite(() => _api.post(
            '/owner/shifts/$id/request-explanation',
            body: {if (note != null && note.isNotEmpty) 'note': note},
          ));

  Future<ApiResult<void>> requestClose(int id) =>
      guardWrite(() => _api.post('/owner/shifts/$id/request-close'));

  static List<ShiftSession> _list(Map<String, dynamic> data) {
    final raw = data['shifts'] ?? data['sessions'] ?? data['data'] ?? data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => ShiftSession.fromJson(Map<String, dynamic>.from(e)))
        .where((shift) => shift.id != 0)
        .toList(growable: false);
  }
}
