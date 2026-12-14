import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/owner_api.dart';
import '../../../core/providers.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(ownerApiProvider)),
);

/// The owner settings are small maps of scalars, one per section, so they are
/// kept as maps with typed readers instead of a class per section.
class SettingsRepository {
  SettingsRepository(this._api);

  final OwnerApi _api;

  Future<Map<String, dynamic>> load(String section) async {
    final result = await _api.get('/owner/settings/$section');
    return result.data;
  }

  Future<void> save(String section, Map<String, dynamic> values) async {
    await _api.put('/owner/settings/$section', body: values);
  }

  Future<List<Map<String, dynamic>>> approvers() async {
    final result = await _api.get('/owner/settings/approvers');
    final raw = result.data['approvers'] ?? result.data['data'] ?? result.data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }

  Future<void> saveApprovers(List<Map<String, dynamic>> approvers) async {
    await _api.put('/owner/settings/approvers', body: {'approvers': approvers});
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
