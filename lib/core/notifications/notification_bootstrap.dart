import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../features/approvals/controllers/approvals_controller.dart';
import 'package:owner/api/models/approval_request.dart';
import '../../api/alerts_api.dart';
import '../providers.dart';
import 'local_notifications.dart';
import 'notification_payload.dart';
import 'notifications_service.dart';

/// Starts push once, registers the device token after sign-in, and turns a
/// tapped notification into a route (or an approve/reject decision).
class NotificationBootstrap extends ConsumerStatefulWidget {
  const NotificationBootstrap({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NotificationBootstrap> createState() =>
      _NotificationBootstrapState();
}

class _NotificationBootstrapState extends ConsumerState<NotificationBootstrap> {
  @override
  void initState() {
    super.initState();
    NotificationsService.init(onOpen: _open, onDecision: _decide);
  }

  void _open(NotificationPayload payload) {
    if (!mounted) return;
    ref.read(routerProvider).go(payload.location);
  }

  Future<void> _decide(NotificationPayload payload) async {
    final uuid = payload.approvalUuid;
    if (uuid == null) {
      _open(payload);
      return;
    }
    final controller = ref.read(approvalsControllerProvider.notifier);
    var state = ref.read(approvalsControllerProvider).value;
    if (state == null) {
      await controller.refresh();
      state = ref.read(approvalsControllerProvider).value;
    }
    final request = state?.pending
        .where((item) => item.uuid == uuid)
        .firstOrNull;
    if (request == null) {
      // Not loaded yet (or already decided): show the approvals screen instead
      // of acting on something we cannot see.
      _open(payload);
      return;
    }
    // A push cannot carry a fingerprint, so the server still decides whether a
    // biometric-confirmed decision was required; we pass what we have.
    final result = await controller.decide(
      request,
      approve: payload.action == 'approve',
    );
    // Show the outcome in the shade so it stops asking for a decision.
    await LocalNotifications.showOutcome(
      payload,
      approved: result == ApprovalDecisionResult.approved,
    );
  }

  StreamSubscription<String>? _tokenRefresh;

  /// `POST /pos/notifications/register-token` — the backend sends through FCM
  /// HTTP v1, so it needs this exact token, filed under app_type=owner.
  Future<void> _registerToken([String? refreshed]) async {
    final token = refreshed ?? await NotificationsService.token();
    if (token == null) return;
    try {
      await ref.read(alertsApiProvider).registerToken(token);
    } on Object catch (error) {
      debugPrint('token registration failed: $error');
    }
  }

  @override
  void dispose() {
    _tokenRefresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      final wasSignedIn = previous?.value != null;
      final isSignedIn = next.value != null;
      if (!wasSignedIn && isSignedIn) {
        _registerToken();
        _tokenRefresh ??= NotificationsService.tokenRefresh.listen(
          (token) => _registerToken(token),
        );
      }
    });
    return widget.child;
  }
}
