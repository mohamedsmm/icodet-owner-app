import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/owner_api.dart';
import 'package:owner/core/native/call_bridge.dart';
import 'package:owner/core/providers.dart';

/// Sending the bridge's queued calls to `POST /pos/calls`.
///
/// One call per request. A call is created when it rings (`call_id`, `number`,
/// `direction`, `started_at`) and updated when it ends with the same
/// `call_id` (`answered`, `duration`, `ended_at`); the server updates the row
/// it already has, and fields a request leaves out are left untouched. The
/// queue is sent in the order the phone wrote it, and a row is only dropped
/// once the server has taken it.
///
/// [sendingEnabled] is the single switch: the route went live on 14 Dec and the
/// queue drains from then on.
class CallBridgeApi {
  CallBridgeApi(this._api);

  final OwnerApi _api;

  /// The route is live on production since 14 Dec (server commit 438063e):
  /// a create answers `{"success":true,"data":{"id":1,"created":true}}` and an
  /// update with the same `call_id` answers the same id with `created:false`.
  static const bool sendingEnabled = true;

  static const String path = '/pos/calls';

  /// `call_id` is the server's de-duplication key: `[A-Za-z0-9._:-]`, ≤ 64.
  static final RegExp _callId = RegExp(r'^[A-Za-z0-9._:-]{1,64}$');

  /// A call older than this is refused by the server, so it is not sent.
  static const Duration maxAge = Duration(days: 30);

  /// The request body for one queued row, or null when the row can never be
  /// accepted (a malformed id, a missing number, a call from too long ago).
  Map<String, dynamic>? bodyFor(Map<String, dynamic> row, {DateTime? now}) {
    final callId = (row['call_id'] ?? '').toString();
    if (!_callId.hasMatch(callId)) return null;
    final kind = (row['kind'] ?? 'create').toString();

    if (kind == 'update') {
      final body = <String, dynamic>{'call_id': callId};
      final answered = row['answered'];
      if (answered is bool) body['answered'] = answered;
      final duration = row['duration'];
      if (duration is num) {
        body['duration'] = duration.toInt().clamp(0, 86400);
      }
      final endedAt = row['ended_at'];
      if (endedAt != null) body['ended_at'] = endedAt.toString();
      return body.length > 1 ? body : null;
    }

    final number = (row['number'] ?? '').toString().trim();
    if (number.isEmpty || number.length > 32) return null;
    final startedAt = DateTime.tryParse((row['started_at'] ?? '').toString());
    if (startedAt == null) return null;
    final today = now ?? DateTime.now();
    if (today.difference(startedAt) > maxAge) return null;
    final direction = (row['direction'] ?? 'in').toString();
    return {
      'call_id': callId,
      'number': number,
      'direction': direction == 'out' ? 'out' : 'in',
      'started_at': row['started_at'].toString(),
    };
  }

  /// Sends the queue oldest first and returns how many rows the server took.
  ///
  /// Stops at the first failure so the order of a call's create and update is
  /// never broken; the rest stays queued for the next run.
  Future<int> flush({DateTime? now}) async {
    if (!sendingEnabled) return 0;
    final rows = await CallBridge.queue();
    var sent = 0;
    for (final row in rows) {
      final body = bodyFor(row, now: now);
      if (body == null) {
        // Unsending rows would block the queue forever: drop the bad one only.
        await CallBridge.drop(1);
        continue;
      }
      try {
        final result = await _api.post(path, body: body);
        // The server answers with the row id; without it the call was not
        // stored, so the row stays queued instead of being lost.
        if (result.data['id'] == null) break;
      } on Object {
        break;
      }
      await CallBridge.drop(1);
      sent++;
    }
    return sent;
  }
}


final callBridgeApiProvider = Provider<CallBridgeApi>(
  (ref) => CallBridgeApi(ref.watch(ownerApiProvider)),
);

/// Sends whatever the bridge queued, once the account is signed in.
///
/// Watched by the app shell, so opening the app (owner or cashier) is the
/// moment the queue drains; the bridge screen also calls it on refresh.
final bridgeFlushProvider = FutureProvider<int>((ref) async {
  final session = await ref.watch(authControllerProvider.future);
  if (session == null) return 0;
  return ref.read(callBridgeApiProvider).flush();
});
