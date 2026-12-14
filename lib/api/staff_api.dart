import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/messages.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/api/models/staff_member.dart';

final staffApiProvider = Provider<StaffApi>(
  (ref) => StaffApi(ref.watch(ownerApiProvider)),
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

class StaffApi {
  StaffApi(this._api);

  final OwnerApi _api;

  /// GET /owner/staff — the owner list, the one that carries `active`.
  Future<ApiResult<StaffResult>> list() => guard<StaffResult>(
        () async {
          final result = await _api.get('/owner/staff');
          return StaffResult(staff: _list(result.data), mocked: result.mocked);
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
        mocked: (value) => value.mocked,
      );

  /// GET /pos/roles — role ids for the add-staff form.
  Future<ApiResult<List<StaffRole>>> roles() => guard<List<StaffRole>>(
        () async {
          final result = await _api.get('/pos/roles');
          final raw = result.data['roles'] ?? result.data['data'] ?? result.data;
          if (raw is! List) return const [];
          return raw.map(StaffRole.fromJson).whereType<StaffRole>().toList();
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  /// PUT /owner/staff/{id}/active — deactivating revokes the staff member's
  /// tokens and closes their PIN on the server.
  Future<ApiResult<void>> setActive(int id, bool active) => guard<void>(
        () => _api.put('/owner/staff/$id/active', body: {'active': active}),
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  Future<ApiResult<void>> create({
    required String name,
    required String email,
    required String phone,
    required String password,
    required int roleId,
    required int branchId,
    String? posPin,
  }) =>
      guard<void>(
        () => _api.post('/pos/staff', body: {
          'name': name,
          'email': email,
          'phone_number': phone,
          'password': password,
          'role_id': roleId,
          'branch_id': branchId,
          if (posPin != null && posPin.isNotEmpty) 'pos_pin': posPin,
        }),
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  /// POST /owner/staff/{id}/activation-code — a one-time staff login code.
  Future<ApiResult<StaffActivationCode>> activationCode(int id) =>
      guard<StaffActivationCode>(
        () async {
          final result = await _api.post('/owner/staff/$id/activation-code');
          return StaffActivationCode.fromJson(result.data);
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  /// The server answers `{staff: [...]}`. A shape the app does not recognise
  /// throws instead of reading as «no staff»: an empty list the app cannot
  /// vouch for is worse than an error the owner can retry.
  static List<StaffMember> _list(Map<String, dynamic> data) {
    final raw = data['staff'] ?? data['users'];
    if (raw is! List) {
      throw const ApiError(
        message: 'unexpected_staff_payload',
        kind: ApiErrorKind.parse,
      );
    }
    return raw
        .whereType<Map>()
        .map((e) => StaffMember.fromJson(Map<String, dynamic>.from(e)))
        .where((member) => member.id != 0)
        .toList(growable: false);
  }
}
