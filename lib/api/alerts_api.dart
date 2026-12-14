import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show debugPrint;

import 'package:owner/api/owner_api.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/api/models/owner_alert.dart';

class AlertsResult {
  const AlertsResult({
    required this.alerts,
    required this.mocked,
    this.hasMore = false,
  });

  final List<OwnerAlert> alerts;
  final bool mocked;

  /// True when the paginator has a `next_page_url`.
  final bool hasMore;
}

final alertsApiProvider = Provider<AlertsApi>(
  (ref) => AlertsApi(ref.watch(ownerApiProvider)),
);

/// `GET /pos/notifications` and `POST /pos/notifications/{id}/read`.
class AlertsApi {
  AlertsApi(this._api);

  final OwnerApi _api;

  /// One page of the paginator (`per_page` is 20 on the server).
  Future<AlertsResult> list({int page = 1}) async {
    final result = await _api.get(
      '/pos/notifications',
      query: page > 1 ? {'page': page} : null,
    );
    final raw = result.data['data'] ?? result.data['notifications'];
    final alerts = raw is List
        ? raw
            .whereType<Map>()
            .map((row) => OwnerAlert.fromJson(Map<String, dynamic>.from(row)))
            // The same endpoint serves the tills; keep the owner's own alerts.
            .where((alert) => alert.isOwnerAlert && alert.id.isNotEmpty)
            .toList()
        : <OwnerAlert>[];
    // Newest first, like the notification shade.
    alerts.sort((a, b) {
      final aAt = a.createdAt;
      final bAt = b.createdAt;
      if (aAt == null || bAt == null) return 0;
      return bAt.compareTo(aAt);
    });
    return AlertsResult(
      alerts: alerts,
      mocked: result.mocked,
      hasMore: result.data['next_page_url'] != null,
    );
  }

  /// `POST /pos/notifications/register-token` with the FCM token.
  Future<void> registerToken(String token) async {
    await _api.post(
      '/pos/notifications/register-token',
      body: {'token': token, 'platform': 'android', 'app_type': 'owner'},
    );
  }

  Future<void> markRead(String id) async {
    if (id.isEmpty) return;
    await _api.post('/pos/notifications/$id/read');
  }
}

class AlertsState {
  const AlertsState({required this.alerts, required this.mocked});

  final List<OwnerAlert> alerts;
  final bool mocked;

  int get unread => alerts.where((alert) => !alert.read).length;

  AlertsState copyWith({List<OwnerAlert>? alerts, bool? mocked}) => AlertsState(
        alerts: alerts ?? this.alerts,
        mocked: mocked ?? this.mocked,
      );
}

class AlertsController extends AsyncNotifier<AlertsState> {
  @override
  Future<AlertsState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) return const AlertsState(alerts: [], mocked: false);
    final result = await ref.watch(alertsApiProvider).list();
    return AlertsState(alerts: result.alerts, mocked: result.mocked);
  }

  Future<void> refresh() async {
    final result = await ref.read(alertsApiProvider).list();
    state = AsyncData(AlertsState(alerts: result.alerts, mocked: result.mocked));
  }

  /// Marks an alert read locally right away, then tells the server.
  Future<void> markRead(OwnerAlert alert) async {
    final current = state.value;
    if (current == null || alert.read) return;
    state = AsyncData(current.copyWith(
      alerts: [
        for (final item in current.alerts)
          item.id == alert.id ? item.copyWith(read: true) : item,
      ],
    ));
    try {
      await ref.read(alertsApiProvider).markRead(alert.id);
    } on Object catch (error) {
      debugPrint('mark read failed: $error');
    }
  }
}

final alertsControllerProvider =
    AsyncNotifierProvider<AlertsController, AlertsState>(AlertsController.new);
