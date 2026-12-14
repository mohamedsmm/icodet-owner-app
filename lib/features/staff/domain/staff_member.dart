class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.branch,
    required this.active,
    this.mobile,
  });

  final int id;
  final String name;
  final String role;
  final String branch;
  final bool active;
  final String? mobile;

  StaffMember copyWith({bool? active}) => StaffMember(
        id: id,
        name: name,
        role: role,
        branch: branch,
        active: active ?? this.active,
        mobile: mobile,
      );

  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] ?? '').toString(),
        role: (json['role'] ??
                json['role_name'] ??
                (json['roles'] is List && (json['roles'] as List).isNotEmpty
                    ? (json['roles'] as List).first
                    : null) ??
                '')
            .toString(),
        branch: (json['branch'] ??
                json['branch_name'] ??
                (json['branch'] is Map ? (json['branch'] as Map)['name'] : null) ??
                '')
            .toString(),
        active: json['active'] == true ||
            json['is_active'] == true ||
            json['status'] == 'active',
        mobile: (json['mobile'] ?? json['phone'] ?? json['phone_number'])
            ?.toString(),
      );
}

class StaffActivationCode {
  const StaffActivationCode({
    required this.code,
    required this.expiresAt,
    this.shareText,
  });

  final String code;
  final DateTime? expiresAt;
  final String? shareText;

  factory StaffActivationCode.fromJson(Map<String, dynamic> json) =>
      StaffActivationCode(
        code: (json['code'] ?? '').toString(),
        expiresAt: DateTime.tryParse((json['expires_at'] ?? '').toString()),
        shareText: json['share_text']?.toString(),
      );
}
