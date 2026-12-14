import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import 'package:owner/api/result.dart';
import '../../../core/providers.dart';
import 'package:owner/api/devices_api.dart';
import 'package:owner/api/models/pos_device.dart';

class DevicesState {
  const DevicesState({
    required this.devices,
    required this.plan,
    required this.mocked,
    required this.fetchedAt,
  });

  final List<PosDevice> devices;
  final PlanUsage plan;
  final bool mocked;
  final DateTime fetchedAt;

  List<PosDevice> get pending => devices
      .where((device) => device.status == DeviceStatus.pending)
      .toList(growable: false);

  List<PosDevice> get registered => devices
      .where((device) => device.status != DeviceStatus.pending)
      .toList(growable: false);
}

final devicesControllerProvider =
    AsyncNotifierProvider<DevicesController, DevicesState>(
        DevicesController.new);

class DevicesController extends AsyncNotifier<DevicesState> {
  @override
  Future<DevicesState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final result = (await ref.read(devicesApiProvider).list()).unwrap();
    return DevicesState(
      devices: result.devices,
      plan: result.plan,
      mocked: result.mocked,
      fetchedAt: DateTime.now(),
    );
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await build());
    } on ApiError catch (error, stack) {
      if (state.value == null) state = AsyncError(error, stack);
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      await refresh();
      return true;
    } on ApiError {
      return false;
    }
  }

  Future<bool> approve(PosDevice device) =>
      _run(() => ref.read(devicesApiProvider).approve(device.id));

  Future<bool> decline(PosDevice device) =>
      _run(() => ref.read(devicesApiProvider).decline(device.id));

  Future<bool> suspend(PosDevice device) =>
      _run(() => ref.read(devicesApiProvider).suspend(device.id));

  Future<bool> resume(PosDevice device) =>
      _run(() => ref.read(devicesApiProvider).resume(device.id));

  Future<bool> sync(PosDevice device) =>
      _run(() => ref.read(devicesApiProvider).sync(device.id));

  /// POST /owner/devices/pair — pairs the device that showed the QR code.
  Future<bool> pair({
    required String requestUuid,
    required String challenge,
    required int branchId,
    required String name,
  }) async {
    try {
      (await ref.read(devicesApiProvider).pair(
        requestUuid: requestUuid,
        challenge: challenge,
        branchId: branchId,
        name: name,
      ))
          .unwrap();
      await refresh();
      return true;
    } on ApiError {
      return false;
    }
  }

  Future<DeviceActivationCode> activationCode(int branchId) async =>
      (await ref.read(devicesApiProvider).activationCode(branchId)).unwrap();
}
