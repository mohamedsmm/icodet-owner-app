import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

/// Last response per key, with the time it was fetched (stale-while-revalidate).
class CachedEntry {
  const CachedEntry({required this.json, required this.fetchedAt});

  final Map<String, dynamic> json;
  final DateTime fetchedAt;
}

class OfflineCache {
  OfflineCache._(this._box);

  final Box<dynamic> _box;
  static const _boxName = 'offline_cache';

  static Future<OfflineCache> open() async {
    final box = await Hive.openBox<dynamic>(_boxName);
    return OfflineCache._(box);
  }

  CachedEntry? read(String key) {
    final raw = _box.get(key);
    if (raw is! Map) return null;
    final body = raw['body'];
    final at = raw['at'];
    if (body is! String || at is! int) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map) return null;
      return CachedEntry(
        json: Map<String, dynamic>.from(decoded),
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(at),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String key, Map<String, dynamic> json, DateTime at) =>
      _box.put(key, {'body': jsonEncode(json), 'at': at.millisecondsSinceEpoch});

  Future<void> clear() => _box.clear();
}
