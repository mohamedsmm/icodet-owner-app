enum DeviceStatus {
  pending,
  active,
  suspended,
  declined,
  revoked,
  offline,
  unknown,
}

DeviceStatus parseDeviceStatus(Object? raw) {
  final value = raw?.toString().toLowerCase();
  return switch (value) {
    'pending' => DeviceStatus.pending,
    'active' => DeviceStatus.active,
    'suspended' => DeviceStatus.suspended,
    'declined' => DeviceStatus.declined,
    'revoked' => DeviceStatus.revoked,
    'offline' => DeviceStatus.offline,
    _ => DeviceStatus.unknown,
  };
}

/// A device that still belongs to the restaurant. A revoked or declined row is
/// a record of a device that is gone: it is not counted against the plan and it
/// cannot be synced or suspended.
extension DeviceLiveness on PosDevice {
  bool get isAlive =>
      status != DeviceStatus.revoked &&
      status != DeviceStatus.declined &&
      status != DeviceStatus.unknown;
}

class PosDevice {
  const PosDevice({
    required this.id,
    required this.name,
    required this.branch,
    required this.status,
    required this.lastSeenAt,
    required this.pendingOrders,
    this.os,
    this.requestedBy,
    this.city,
  });

  final int id;
  final String name;
  final String branch;
  final DeviceStatus status;
  final DateTime? lastSeenAt;
  final int pendingOrders;
  final String? os;
  final String? requestedBy;
  final String? city;

  bool get isOnline =>
      status == DeviceStatus.active &&
      lastSeenAt != null &&
      DateTime.now().difference(lastSeenAt!) < const Duration(minutes: 10);

  factory PosDevice.fromJson(Map<String, dynamic> json) => PosDevice(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] ??
                json['hostname'] ??
                json['machine_name'] ??
                '')
            .toString(),
        branch: (json['branch'] ??
                json['branch_name'] ??
                (json['branch'] is Map ? (json['branch'] as Map)['name'] : null) ??
                '')
            .toString(),
        status: parseDeviceStatus(json['status']),
        lastSeenAt: DateTime.tryParse(
            (json['last_seen_at'] ?? json['last_sync_at'] ?? '').toString()),
        pendingOrders:
            (json['pending_orders'] as num?)?.toInt() ?? 0,
        os: json['os']?.toString(),
        requestedBy: (json['requested_by'] ??
                (json['requested_by_user'] is Map
                    ? (json['requested_by_user'] as Map)['name']
                    : null))
            ?.toString(),
        city: json['city']?.toString(),
      );
}

class PlanUsage {
  const PlanUsage({required this.used, required this.limit});

  final int used;
  final int limit;

  double get ratio => limit == 0 ? 0 : used / limit;
  bool get atLimit => limit > 0 && used >= limit;

  factory PlanUsage.fromJson(Map<String, dynamic> json) {
    final plan = json['plan'] is Map
        ? Map<String, dynamic>.from(json['plan'] as Map)
        : json;
    return PlanUsage(
      used: (plan['devices_used'] as num?)?.toInt() ??
          (plan['used'] as num?)?.toInt() ??
          0,
      limit: (plan['devices_limit'] as num?)?.toInt() ??
          (plan['limit'] as num?)?.toInt() ??
          0,
    );
  }

  static const empty = PlanUsage(used: 0, limit: 0);
}

class DeviceActivationCode {
  const DeviceActivationCode({
    required this.code,
    required this.expiresAt,
    this.shareText,
  });

  final String code;
  final DateTime? expiresAt;
  final String? shareText;

  String get formatted {
    final clean = code.replaceAll('-', '');
    if (clean.length == 8) {
      return '${clean.substring(0, 4)}-${clean.substring(4)}';
    }
    return code;
  }

  factory DeviceActivationCode.fromJson(Map<String, dynamic> json) =>
      DeviceActivationCode(
        code: (json['code'] ?? '').toString(),
        expiresAt: DateTime.tryParse((json['expires_at'] ?? '').toString()),
        shareText: json['share_text']?.toString(),
      );
}
