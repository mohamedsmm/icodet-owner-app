import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/guard_write.dart';
import 'package:owner/api/messages.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/api/models/pos_device.dart';

final devicesApiProvider = Provider<DevicesApi>(
  (ref) => DevicesApi(ref.watch(ownerApiProvider)),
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

class DevicesApi {
  DevicesApi(this._api);

  final OwnerApi _api;

  /// GET /owner/devices?status= — pending, active, declined or all.
  Future<ApiResult<DevicesResult>> list({String status = 'all'}) =>
      guard<DevicesResult>(
        () async {
          final result =
              await _api.get('/owner/devices', query: {'status': status});
          final raw =
              result.data['devices'] ?? result.data['data'] ?? result.data;
          final devices = raw is List
              ? raw
                  .whereType<Map>()
                  .map((e) => PosDevice.fromJson(Map<String, dynamic>.from(e)))
                  .where((device) => device.id != 0)
                  .toList(growable: false)
              : <PosDevice>[];
          // The usage counter is not in this answer: it lives on
          // GET /owner/license and the devices screen reads it there. Counting
          // the list here would disagree with the server, which also returns
          // revoked rows.
          return DevicesResult(
            devices: devices,
            plan: PlanUsage.fromJson(result.data),
            mocked: result.mocked,
          );
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
        mocked: (value) => value.mocked,
      );

  Future<ApiResult<void>> approve(int id) =>
      guardWrite(() => _api.post('/owner/devices/$id/approve'));

  Future<ApiResult<void>> decline(int id) =>
      guardWrite(() => _api.post('/owner/devices/$id/decline'));

  Future<ApiResult<void>> suspend(int id) =>
      guardWrite(() => _api.post('/owner/devices/$id/suspend'));

  Future<ApiResult<void>> resume(int id) =>
      guardWrite(() => _api.post('/owner/devices/$id/resume'));

  Future<ApiResult<void>> sync(int id) =>
      guardWrite(() => _api.post('/owner/devices/$id/sync'));

  /// POST /owner/devices/pair — approve the device behind a scanned QR.
  Future<ApiResult<void>> pair({
    required String requestUuid,
    required String challenge,
    required int branchId,
    required String name,
  }) =>
      guardWrite(() => _api.post('/owner/devices/pair', body: {
            'request_uuid': requestUuid,
            'challenge': challenge,
            'branch_id': branchId,
            'name': name,
          }));

  /// POST /owner/devices/activation-codes — one-time code for a branch.
  Future<ApiResult<DeviceActivationCode>> activationCode(int branchId) =>
      guard<DeviceActivationCode>(
        () async {
          final result = await _api.post(
            '/owner/devices/activation-codes',
            body: {'branch_id': branchId},
          );
          return DeviceActivationCode.fromJson(result.data);
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );
}
