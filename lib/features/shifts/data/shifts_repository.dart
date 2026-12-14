import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/owner_api.dart';
import '../../../core/providers.dart';
import '../domain/shift_session.dart';

final shiftsRepositoryProvider = Provider<ShiftsRepository>(
  (ref) => ShiftsRepository(ref.watch(ownerApiProvider)),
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

class ShiftsRepository {
  ShiftsRepository(this._api);

  final OwnerApi _api;

  Future<ShiftsResult> list({int? branchId}) async {
    final result = await _api.get(
      '/owner/shifts',
      query: {'date': 'today', 'branch_id': ?branchId},
    );
    return ShiftsResult(shifts: _list(result.data), mocked: result.mocked);
  }

  Future<ShiftResult> detail(int id) async {
    final result = await _api.get('/owner/shifts/$id');
    return ShiftResult(
      shift: ShiftSession.fromJson(result.data),
      mocked: result.mocked,
    );
  }

  Future<void> approve(int id) => _api.post('/owner/shifts/$id/approve');

  Future<void> requestExplanation(int id, {String? note}) => _api.post(
        '/owner/shifts/$id/request-explanation',
        body: {if (note != null && note.isNotEmpty) 'note': note},
      );

  Future<void> requestClose(int id) => _api.post('/owner/shifts/$id/request-close');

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
