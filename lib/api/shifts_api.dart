import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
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

  /// The server answers `{date, open: [...], closed: [...]}`.
  ///
  /// A shape the app does not recognise throws instead of reading as «no
  /// shifts»: an empty list the app cannot vouch for is worse than an error the
  /// owner can retry.
  /// The same parsing the request path uses, for tests that run the real
  /// server answer through it.
  static List<ShiftSession> listForTest(Map<String, dynamic> data) =>
      _list(data);

  static List<ShiftSession> _list(Map<String, dynamic> data) {
    final open = data['open'];
    final closed = data['closed'];
    if (open is List || closed is List) {
      final rows = <dynamic>[
        if (open is List) ...open,
        if (closed is List) ...closed,
      ];
      return rows
          .whereType<Map>()
          .map((e) => ShiftSession.fromJson(Map<String, dynamic>.from(e)))
          .where((shift) => shift.id != 0)
          .toList(growable: false);
    }
    final raw = data['shifts'] ?? data['sessions'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => ShiftSession.fromJson(Map<String, dynamic>.from(e)))
          .where((shift) => shift.id != 0)
          .toList(growable: false);
    }
    throw const ApiError(
      message: 'unexpected_shifts_payload',
      kind: ApiErrorKind.parse,
    );
  }
}
