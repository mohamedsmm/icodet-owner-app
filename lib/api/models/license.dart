/// The restaurant subscription as `GET /owner/license` returns it.
class License {
  const License({
    required this.state,
    required this.lockedReason,
    required this.restaurantStatus,
    required this.package,
    required this.packageType,
    required this.expiresAt,
    required this.graceDays,
    required this.posEnabled,
    required this.mode,
    required this.renewalUrlHint,
    required this.branches,
    required this.devices,
    required this.devicesLimit,
    required this.staff,
  });

  /// active | expiring_soon | grace | locked
  final String state;

  /// account_suspended | plan_expired | null
  final String? lockedReason;
  final String? restaurantStatus;
  final String package;
  final String packageType;
  final DateTime? expiresAt;
  final int graceDays;
  final bool posEnabled;

  /// online | offline
  final String mode;
  final String renewalUrlHint;
  final int branches;
  final int devices;

  /// Null means no device limit on this package.
  final int? devicesLimit;
  final int staff;

  bool get isLocked => state == 'locked';
  bool get isGrace => state == 'grace';
  bool get isExpiringSoon => state == 'expiring_soon';
  bool get hasLimit => devicesLimit != null && devicesLimit! > 0;

  static License fromJson(Map<String, dynamic> json) {
    final usage = json['usage'] is Map
        ? Map<String, dynamic>.from(json['usage'] as Map)
        : const <String, dynamic>{};
    return License(
      state: (json['state'] ?? 'active').toString(),
      lockedReason: json['locked_reason']?.toString(),
      restaurantStatus: json['restaurant_status']?.toString(),
      package: (json['package'] ?? '').toString(),
      packageType: (json['package_type'] ?? '').toString(),
      expiresAt: DateTime.tryParse((json['expires_at'] ?? '').toString()),
      graceDays: (json['grace_days'] as num?)?.toInt() ?? 0,
      posEnabled: json['pos_enabled'] == true,
      mode: (json['mode'] ?? 'online').toString(),
      renewalUrlHint: (json['renewal_url_hint'] ?? '').toString(),
      branches: (usage['branches'] as num?)?.toInt() ?? 0,
      devices: (usage['devices'] as num?)?.toInt() ?? 0,
      devicesLimit: (usage['devices_limit'] as num?)?.toInt(),
      staff: (usage['staff'] as num?)?.toInt() ?? 0,
    );
  }
}
