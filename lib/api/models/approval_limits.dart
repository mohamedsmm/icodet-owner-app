/// What a role may do alone, per operation, at one branch or across the
/// restaurant.
///
/// The server answers with three states per cell and the app must keep them
/// apart: a number, a real zero, and «no limit at all». `effective` is what the
/// till actually enforces; `branch`/`restaurant` are what each scope stores.
library;

enum LimitScope { branch, restaurant }

const _scopeKeys = {
  LimitScope.branch: 'branch',
  LimitScope.restaurant: 'restaurant',
};

class LimitValue {
  const LimitValue({required this.set, required this.value});

  final bool set;
  final num? value;

  static const unset = LimitValue(set: false, value: null);

  factory LimitValue.fromJson(Object? json) {
    if (json is! Map) return unset;
    return LimitValue(
      set: json['set'] == true,
      value: json['value'] is num ? json['value'] as num : null,
    );
  }

  Map<String, dynamic> toJson() => {'set': set, 'value': value};
}

class LimitCell {
  const LimitCell({
    required this.operation,
    required this.unit,
    required this.branch,
    required this.restaurant,
    required this.effective,
    required this.configured,
  });

  final String operation;

  /// `percent` or `amount`.
  final String unit;
  final LimitValue branch;
  final LimitValue restaurant;

  /// What the till enforces right now. Null means no limit at all.
  final num? effective;

  /// The owner has touched this cell at least once. A configured cell with no
  /// effective value is a deliberate «no limit», not an untouched default.
  final bool configured;

  bool get isPercent => unit == 'percent';

  String get unitLabel => isPercent ? '%' : 'ج.م';

  LimitValue valueFor(LimitScope scope) =>
      scope == LimitScope.branch ? branch : restaurant;

  /// The other scope, when it holds a different number worth showing.
  num? otherThan(LimitScope scope) {
    final other = valueFor(
      scope == LimitScope.branch ? LimitScope.restaurant : LimitScope.branch,
    );
    if (!other.set || other.value == null) return null;
    final mine = valueFor(scope);
    if (mine.set && mine.value == other.value) return null;
    return other.value;
  }

  LimitCell copyWith({
    LimitValue? branch,
    LimitValue? restaurant,
  }) =>
      LimitCell(
        operation: operation,
        unit: unit,
        branch: branch ?? this.branch,
        restaurant: restaurant ?? this.restaurant,
        effective: effective,
        configured: configured,
      );

  /// An edit recomputes what is in force: the branch row wins when it is set,
  /// otherwise the restaurant row decides. The screen shows this number, so it
  /// has to follow the edit without waiting for a reload.
  LimitCell withValue(LimitScope scope, num? value) {
    final next = LimitValue(set: true, value: value);
    return _with(scope, next);
  }

  /// Drops the row for this scope, so the cell falls back to whatever the other
  /// scope or the restaurant policy says.
  LimitCell cleared(LimitScope scope) => _with(scope, LimitValue.unset);

  LimitCell _with(LimitScope scope, LimitValue next) {
    final nextBranch = scope == LimitScope.branch ? next : branch;
    final nextRestaurant =
        scope == LimitScope.restaurant ? next : restaurant;
    final effective = nextBranch.set
        ? nextBranch.value
        : (nextRestaurant.set ? nextRestaurant.value : null);
    return LimitCell(
      operation: operation,
      unit: unit,
      branch: nextBranch,
      restaurant: nextRestaurant,
      effective: effective,
      configured: nextBranch.set || nextRestaurant.set,
    );
  }

  factory LimitCell.fromJson(String operation, Object? json) {
    final map = json is Map ? json : const {};
    return LimitCell(
      operation: operation,
      unit: (map['unit'] ?? '').toString(),
      branch: LimitValue.fromJson(map['branch']),
      restaurant: LimitValue.fromJson(map['restaurant']),
      effective: map['effective'] is num ? map['effective'] as num : null,
      configured: map['configured'] == true,
    );
  }
}

class RoleLimits {
  const RoleLimits({
    required this.roleId,
    required this.name,
    required this.limits,
  });

  final int roleId;
  final String name;
  final Map<String, LimitCell> limits;

  factory RoleLimits.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    final raw = map['limits'] is Map ? map['limits'] as Map : const {};
    return RoleLimits(
      roleId: map['role_id'] is num ? (map['role_id'] as num).toInt() : 0,
      name: (map['name'] ?? '').toString(),
      limits: {
        for (final entry in raw.entries)
          entry.key.toString(): LimitCell.fromJson(entry.key.toString(), entry.value),
      },
    );
  }

  RoleLimits withCell(String operation, LimitCell cell) => RoleLimits(
        roleId: roleId,
        name: name,
        limits: {...limits, operation: cell},
      );
}

class ApprovalOperation {
  const ApprovalOperation({required this.operation, required this.unit});

  final String operation;
  final String unit;

  factory ApprovalOperation.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    return ApprovalOperation(
      operation: (map['operation'] ?? '').toString(),
      unit: (map['unit'] ?? '').toString(),
    );
  }
}

class ApprovalLimits {
  const ApprovalLimits({
    required this.branchId,
    required this.operations,
    required this.roles,
  });

  final int? branchId;
  final List<ApprovalOperation> operations;
  final List<RoleLimits> roles;

  factory ApprovalLimits.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    final roles = map['roles'];
    final operations = map['operations'];
    return ApprovalLimits(
      branchId: map['branch_id'] is num ? (map['branch_id'] as num).toInt() : null,
      operations: [
        if (operations is List)
          for (final item in operations) ApprovalOperation.fromJson(item),
      ],
      roles: [
        if (roles is List) for (final item in roles) RoleLimits.fromJson(item),
      ],
    );
  }

  ApprovalLimits withRole(int index, RoleLimits role) => ApprovalLimits(
        branchId: branchId,
        operations: operations,
        roles: [
          for (var i = 0; i < roles.length; i++) i == index ? role : roles[i],
        ],
      );

  /// A row the server is not sent is deleted, and a row sent with a null value
  /// is an explicit «no limit». So the body carries:
  ///  - every row the owner touched in this session (null included, when he
  ///    emptied the cell),
  ///  - every row that already existed and he did not touch, so saving the
  ///    screen never silently drops a limit,
  /// and nothing else: a cell that never had a row keeps inheriting.
  Map<String, dynamic> toSaveBody({
    Set<String> touched = const {},
    Set<String> deleted = const {},
  }) =>
      {
        if (branchId != null) 'branch_id': branchId,
        'limits': [
          for (final role in roles)
            for (final entry in role.limits.entries)
              for (final scope in LimitScope.values)
                if (!deleted.contains(rowKey(role.roleId, entry.key, scope)) &&
                    (touched.contains(rowKey(role.roleId, entry.key, scope)) ||
                        entry.value.valueFor(scope).set))
                  {
                    'role_id': role.roleId,
                    'operation': entry.key,
                    'scope': _scopeKeys[scope],
                    'value': entry.value.valueFor(scope).value,
                  },
        ],
      };

  static String rowKey(int roleId, String operation, LimitScope scope) =>
      '$roleId|$operation|${_scopeKeys[scope]}';
}
