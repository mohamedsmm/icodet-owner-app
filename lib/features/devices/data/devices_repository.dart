import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/owner_api.dart';
import '../../../core/providers.dart';
import '../domain/pos_device.dart';

final devicesRepositoryProvider = Provider<DevicesRepository>(
  (ref) => DevicesRepository(ref.watch(ownerApiProvider)),
);

class DevicesResult {
  const DevicesResult({
    required this.devices,
    required this.plan,
    required this.mocked,
  });

  final List<PosDevice> devices;
  final PlanUsage plan;
  final bool mocked;
}

class DevicesRepository {
  DevicesRepository(this._api);

  final OwnerApi _api;

  /// GET /owner/devices?status= — pending, active, declined or all.
  Future<DevicesResult> list({String status = 'all'}) async {
    final result = await _api.get('/owner/devices', query: {'status': status});
    final raw = result.data['devices'] ?? result.data['data'] ?? result.data;
    final devices = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => PosDevice.fromJson(Map<String, dynamic>.from(e)))
            .where((device) => device.id != 0)
            .toList(growable: false)
        : <PosDevice>[];
    return DevicesResult(
      devices: devices,
      plan: PlanUsage.fromJson(result.data),
      mocked: result.mocked,
    );
  }

  Future<void> approve(int id) => _api.post('/owner/devices/$id/approve');

  Future<void> decline(int id) => _api.post('/owner/devices/$id/decline');

  Future<void> suspend(int id) => _api.post('/owner/devices/$id/suspend');

  Future<void> resume(int id) => _api.post('/owner/devices/$id/resume');

  Future<void> sync(int id) => _api.post('/owner/devices/$id/sync');

  /// POST /owner/devices/pair — approve the device behind a scanned QR.
  Future<void> pair({
    required String requestUuid,
    required String challenge,
    required int branchId,
    required String name,
  }) async {
    await _api.post('/owner/devices/pair', body: {
      'request_uuid': requestUuid,
      'challenge': challenge,
      'branch_id': branchId,
      'name': name,
    });
  }

  /// POST /owner/devices/activation-codes — one-time code for a branch.
  Future<DeviceActivationCode> activationCode(int branchId) async {
    final result = await _api.post(
      '/owner/devices/activation-codes',
      body: {'branch_id': branchId},
    );
    return DeviceActivationCode.fromJson(result.data);
  }
}
