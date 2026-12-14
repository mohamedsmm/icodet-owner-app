import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/license_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/messages.dart';
import 'package:owner/core/providers.dart';

/// How many devices the restaurant has, and whether its package caps them.
///
/// The numbers come from `GET /owner/license` (`usage.devices` and
/// `usage.devices_limit`), not from the device list: that list also carries
/// revoked rows, so counting it would disagree with the server that enforces
/// the limit.
class DeviceUsage {
  const DeviceUsage({required this.devices, required this.limit});

  final int devices;

  /// Null means the package has no device limit at all.
  final int? limit;

  bool get hasLimit => limit != null && limit! > 0;

  bool get atLimit => hasLimit && devices >= limit!;

  double get ratio => hasLimit ? (devices / limit!).clamp(0, 1).toDouble() : 0;

  /// «جهازين مقترنين» when nothing caps the count, «2 من 5» when something does.
  String get label {
    if (hasLimit) return '$devices من $limit';
    return switch (devices) {
      0 => 'مفيش أجهزة مقترنة',
      1 => 'جهاز واحد مقترن',
      2 => 'جهازين مقترنين',
      >= 3 && <= 10 => '$devices أجهزة مقترنة',
      _ => '$devices جهاز مقترن',
    };
  }
}

final deviceUsageProvider = FutureProvider<DeviceUsage>((ref) async {
  await ref.watch(authControllerProvider.future);
  final result = await ref.read(licenseApiProvider).load(
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );
  final license = result.unwrap().license;
  return DeviceUsage(devices: license.devices, limit: license.devicesLimit);
});
