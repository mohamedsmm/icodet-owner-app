import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/owner_api.dart';
import '../../../core/providers.dart';
import '../domain/staff_member.dart';

final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => StaffRepository(ref.watch(ownerApiProvider)),
);

class StaffResult {
  const StaffResult({required this.staff, required this.mocked});

  final List<StaffMember> staff;
  final bool mocked;
}

class StaffRole {
  const StaffRole({required this.id, required this.name});

  final int id;
  final String name;

  static StaffRole? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    if (id is! num) return null;
    final name = raw['display_name'] ?? raw['name'];
    return StaffRole(id: id.toInt(), name: (name ?? '').toString());
  }
}

class StaffRepository {
  StaffRepository(this._api);

  final OwnerApi _api;

  /// GET /owner/staff — the owner list, the one that carries `active`.
  Future<StaffResult> list() async {
    final result = await _api.get('/owner/staff');
    return StaffResult(staff: _list(result.data), mocked: result.mocked);
  }

  /// GET /pos/roles — role ids for the add-staff form.
  Future<List<StaffRole>> roles() async {
    final result = await _api.get('/pos/roles');
    final raw = result.data['roles'] ?? result.data['data'] ?? result.data;
    if (raw is! List) return const [];
    return raw.map(StaffRole.fromJson).whereType<StaffRole>().toList();
  }

  /// PUT /owner/staff/{id}/active — deactivating revokes the staff member's
  /// tokens and closes their PIN on the server.
  Future<void> setActive(int id, bool active) async {
    await _api.put('/owner/staff/$id/active', body: {'active': active});
  }

  Future<void> create({
    required String name,
    required String email,
    required String phone,
    required String password,
    required int roleId,
    required int branchId,
    String? posPin,
  }) async {
    await _api.post('/pos/staff', body: {
      'name': name,
      'email': email,
      'phone_number': phone,
      'password': password,
      'role_id': roleId,
      'branch_id': branchId,
      if (posPin != null && posPin.isNotEmpty) 'pos_pin': posPin,
    });
  }

  /// POST /owner/staff/{id}/activation-code — a one-time staff login code.
  Future<StaffActivationCode> activationCode(int id) async {
    final result = await _api.post('/owner/staff/$id/activation-code');
    return StaffActivationCode.fromJson(result.data);
  }

  static List<StaffMember> _list(Map<String, dynamic> data) {
    final raw = data['staff'] ?? data['users'] ?? data['data'] ?? data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => StaffMember.fromJson(Map<String, dynamic>.from(e)))
        .where((member) => member.id != 0)
        .toList(growable: false);
  }
}
