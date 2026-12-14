import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Branch {
  const Branch({required this.id, required this.name});

  final int id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  static Branch? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! num || name == null) return null;
    return Branch(id: id.toInt(), name: name.toString());
  }
}

class Session {
  const Session({
    required this.token,
    required this.userName,
    required this.restaurantName,
    this.role = 'Admin',
    this.branches = const [],
    this.branchId,
    this.isDemo = false,
  });

  final String token;
  final String userName;
  final String restaurantName;

  /// Role name with the restaurant suffix stripped, e.g. "Admin" from "Admin_23".
  final String role;

  /// Null for the owner (all branches); set for a branch manager.
  final int? branchId;
  final List<Branch> branches;
  final bool isDemo;

  bool get isOwner => role.toLowerCase() == 'admin';
  bool get isBranchManager => !isOwner;

  Session copyWith({
    String? token,
    String? userName,
    String? restaurantName,
    String? role,
    List<Branch>? branches,
    int? branchId,
  }) =>
      Session(
        token: token ?? this.token,
        userName: userName ?? this.userName,
        restaurantName: restaurantName ?? this.restaurantName,
        role: role ?? this.role,
        branches: branches ?? this.branches,
        branchId: branchId ?? this.branchId,
        isDemo: isDemo,
      );

  Map<String, dynamic> toJson() => {
        'token': token,
        'userName': userName,
        'restaurantName': restaurantName,
        'role': role,
        'branchId': branchId,
        'branches': branches.map((b) => b.toJson()).toList(),
        'isDemo': isDemo,
      };

  static Session? fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    if (token is! String || token.isEmpty) return null;
    final rawBranches = json['branches'];
    final rawBranchId = json['branchId'];
    return Session(
      token: token,
      userName: (json['userName'] ?? '').toString(),
      restaurantName: (json['restaurantName'] ?? '').toString(),
      role: (json['role'] ?? 'Admin').toString(),
      branchId: rawBranchId is num ? rawBranchId.toInt() : null,
      branches: rawBranches is List
          ? rawBranches.map(Branch.fromJson).whereType<Branch>().toList()
          : const [],
      isDemo: json['isDemo'] == true,
    );
  }
}

/// Token and profile live in the platform keystore, never in plain prefs.
class SessionStore {
  SessionStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'icodet_owner_session';

  Future<Session?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return Session.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  Future<void> write(Session session) =>
      _storage.write(key: _key, value: jsonEncode(session.toJson()));

  Future<void> clear() => _storage.delete(key: _key);
}
