import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/core/providers.dart';

final settingsApiProvider = Provider<SettingsApi>(
  (ref) => SettingsApi(
    ref.watch(ownerApiProvider),
    () {
      // The settings routes are per branch and answer 422 without branch_id.
      final selected = ref.read(selectedBranchProvider);
      if (selected != null) return selected;
      final session = ref.read(sessionProvider);
      return session?.branchId ?? session?.branches.firstOrNull?.id;
    },
  ),
);

/// The owner settings are small maps of scalars, one per section, so they are
/// kept as maps with typed readers instead of a class per section.
class SettingsApi {
  SettingsApi(this._api, this._branchId);

  final OwnerApi _api;
  final int? Function() _branchId;

  Map<String, dynamic>? get _query {
    final branch = _branchId();
    return branch == null ? null : {'branch_id': branch};
  }

  Future<Map<String, dynamic>> load(String section) async {
    final result = await _api.get('/owner/settings/$section', query: _query);
    return result.data;
  }

  Future<void> save(String section, Map<String, dynamic> values) async {
    await _api.put('/owner/settings/$section', body: values, query: _query);
  }

  Future<List<Map<String, dynamic>>> approvers() async {
    final result = await _api.get('/owner/settings/approvers', query: _query);
    final raw = result.data['approvers'] ?? result.data['data'] ?? result.data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }

  Future<void> saveApprovers(List<Map<String, dynamic>> approvers) async {
    await _api.put(
      '/owner/settings/approvers',
      body: {'approvers': approvers},
      query: _query,
    );
  }

  Future<List<Map<String, dynamic>>> sessions() async {
    final result = await _api.get('/owner/sessions');
    final raw = result.data['sessions'] ?? result.data['data'] ?? result.data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }

  Future<void> revokeSession(String tokenId) async {
    await _api.delete('/owner/sessions/$tokenId');
  }

  // ---------------------------------------------------------- restaurant

  /// `GET /pos/restaurant` — the restaurant profile plus its settings flags.
  Future<OwnerResult> restaurant() => _api.get('/pos/restaurant');

  /// `PUT /pos/restaurant` with only the fields the endpoint accepts.
  Future<void> saveRestaurant(Map<String, dynamic> values) =>
      _api.put('/pos/restaurant', body: values);

  Future<OwnerResult> taxSettings() => _api.get('/pos/tax-settings');

  Future<void> saveTaxSettings(Map<String, dynamic> values) =>
      _api.put('/pos/tax-settings', body: values);

  /// `GET /receipt-settings` answers with the object itself, not `data`.
  Future<OwnerResult> receiptSettings() => _api.get('/receipt-settings');

  Future<void> saveReceiptSettings(Map<String, dynamic> values) =>
      _api.put('/receipt-settings', body: values);

  /// `GET /pos/branches` answers with a bare array of branches.
  Future<List<Branch>> branches() async {
    final result = await _api.get('/pos/branches');
    final raw = result.data['branches'] ?? result.data['data'] ?? result.data;
    if (raw is! List) return const [];
    return raw
        .map(Branch.fromJson)
        .whereType<Branch>()
        .toList(growable: false);
  }

  /// `GET /platform/config` — branch and restaurant numbers for the edit sheet.
  Future<Map<String, dynamic>> platformConfig() async =>
      (await _api.get('/platform/config')).data;

  /// `PUT /platform/branch` edits the signed-in user's own branch.
  Future<void> saveBranch(Map<String, dynamic> values) =>
      _api.put('/platform/branch', body: values);
}

/// Typed readers for the settings maps.
int asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is bool) return value ? 1 : 0;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double asDouble(Object? value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

bool asBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = value?.toString().toLowerCase();
  if (text == 'true' || text == '1') return true;
  if (text == 'false' || text == '0') return false;
  return fallback;
}

String asString(Object? value, {String fallback = ''}) =>
    value?.toString() ?? fallback;
