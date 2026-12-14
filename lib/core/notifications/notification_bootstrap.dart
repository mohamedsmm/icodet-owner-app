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

/// The owner's current answer to the notification permission, so the home
/// screen can say so instead of staying silent.
class NotificationPermissionNotifier extends Notifier<NotificationPermission> {
  @override
  NotificationPermission build() => NotificationPermission.notAsked;

  void set(NotificationPermission value) => state = value;
}

final notificationPermissionProvider =
    NotifierProvider<NotificationPermissionNotifier, NotificationPermission>(
  NotificationPermissionNotifier.new,
);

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
    // Someone already signed in when the app opened (a restored session) gets
    // the same flow as a fresh sign-in.
    WidgetsBinding.instance.addPostFrameCallback((_) => _startPush());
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

  bool _askedThisRun = false;

  /// Asks for the notification permission, then registers the device token
  /// only if the owner said yes.
  ///
  /// The request waits for a frame so the activity is resumed: Android drops
  /// a POST_NOTIFICATIONS request made before that, which is how the dialog
  /// never appeared.
  Future<void> _startPush() async {
    if (!mounted || _askedThisRun) return;
    if (ref.read(authControllerProvider).value == null) return;
    if (!NotificationsService.ready) return;
    _askedThisRun = true;

    final status = await NotificationsService.requestPermission();
    if (!mounted) return;
    ref.read(notificationPermissionProvider.notifier).set(status);
    if (!status.canRegisterToken) {
      debugPrint('notifications not granted ($status): token not registered');
      return;
    }
    await _registerToken();
    _tokenRefresh ??= NotificationsService.tokenRefresh.listen(
      (token) => _registerToken(token),
    );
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
        _startPush();
      }
    });
    return widget.child;
  }
}
