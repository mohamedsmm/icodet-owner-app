import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import 'local_notifications.dart';
import 'notification_payload.dart';

/// Firebase Cloud Messaging, wired but inert until the project exists.
///
/// Everything sits behind [AppConfig.notificationsEnabled] and behind a real
/// `Firebase.initializeApp()`: with no google-services.json the gradle plugin
/// is not applied, initialization throws, and the app keeps running without
/// push (no crash, no half-registered token).
class NotificationsService {
  const NotificationsService._();

  static bool _ready = false;

  /// True once Firebase answered and a messaging token can be read.
  static bool get ready => _ready;

  static Future<void> init({
    required void Function(NotificationPayload payload) onOpen,
    required Future<void> Function(NotificationPayload payload) onDecision,
  }) async {
    if (!AppConfig.notificationsEnabled) return;
    if (!(Platform.isAndroid || Platform.isIOS)) return;
    try {
      await Firebase.initializeApp();
    } on Object catch (error) {
      // No google-services.json yet: push stays off.
      debugPrint('push disabled, Firebase not configured: $error');
      return;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        onOpen(NotificationPayload.fromData(message.data));
      });
      FirebaseMessaging.onMessage.listen((message) {
        // A push that arrives while the app is open still needs to be visible,
        // so it is mirrored into a system notification with the same actions.
        final payload = NotificationPayload.fromData(message.data);
        final notification = message.notification;
        LocalNotifications.show(
          NotificationPayload(
            type: payload.type,
            approvalUuid: payload.approvalUuid,
            action: payload.action,
            // The push title/body win when the server sent them.
            title: payload.title ?? notification?.title,
            body: payload.body ?? notification?.body,
            branch: payload.branch,
            amount: payload.amount,
            percent: payload.percent,
          ),
        );
      });

      // Notification actions open the app with the action id attached.
      await LocalNotifications.init(onResponse: (payload, actionId) {
        final action = actionId == 'approve'
            ? 'approve'
            : actionId == 'reject'
                ? 'reject'
                : payload.action;
        final resolved = NotificationPayload(
          type: payload.type,
          approvalUuid: payload.approvalUuid,
          action: action,
          title: payload.title,
          body: payload.body,
          branch: payload.branch,
          amount: payload.amount,
          percent: payload.percent,
        );
        if (resolved.isDecision) {
          onDecision(resolved);
        } else {
          onOpen(resolved);
        }
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        final payload = NotificationPayload.fromData(initial.data);
        if (payload.isDecision) {
          await onDecision(payload);
        } else {
          onOpen(payload);
        }
      }
      _ready = true;
    } on Object catch (error) {
      debugPrint('push setup failed: $error');
      _ready = false;
    }
  }

  /// Asks for the notification permission and reports what the owner chose.
  ///
  /// Android 13+ shows the POST_NOTIFICATIONS dialog here; below 13, and on
  /// iOS, the same call returns the current state. It is only safe to call
  /// once the activity is resumed, which is why the bootstrap waits for the
  /// first frame after sign-in instead of asking at cold start.
  static Future<NotificationPermission> requestPermission() async {
    if (!_ready) return NotificationPermission.unavailable;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      return _fromStatus(settings.authorizationStatus);
    } on Object catch (error) {
      debugPrint('notification permission failed: $error');
      return NotificationPermission.unavailable;
    }
  }

  /// The permission as it stands, without showing a dialog.
  static Future<NotificationPermission> permissionStatus() async {
    if (!_ready) return NotificationPermission.unavailable;
    try {
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      return _fromStatus(settings.authorizationStatus);
    } on Object catch (error) {
      debugPrint('notification settings failed: $error');
      return NotificationPermission.unavailable;
    }
  }

  static NotificationPermission _fromStatus(AuthorizationStatus status) =>
      switch (status) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional =>
          NotificationPermission.granted,
        AuthorizationStatus.denied => NotificationPermission.denied,
        AuthorizationStatus.notDetermined => NotificationPermission.notAsked,
      };

  /// The real FCM registration token the backend sends to.
  ///
  /// The backend sends through FCM HTTP v1, which needs this registration
  /// token, so firebase_messaging stays on 15.x (17.x replaced getToken with
  /// register()/onRegistered, which yields the installation id instead).
  static Future<String?> token() async {
    if (!_ready) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } on Object catch (error) {
      debugPrint('push token failed: $error');
      return null;
    }
  }

  /// Called whenever FCM rotates the token, so the backend stays current.
  static Stream<String> get tokenRefresh =>
      _ready ? FirebaseMessaging.instance.onTokenRefresh : const Stream.empty();
}

/// What the owner has decided about notifications.
enum NotificationPermission {
  /// The dialog has not been answered yet.
  notAsked,

  /// Android or iOS said yes: a token may be registered.
  granted,

  /// Refused, or switched off in the system settings.
  denied,

  /// Push is off in this build (no Firebase, wrong platform).
  unavailable;

  /// Only a granted permission may register a device token.
  bool get canRegisterToken => this == NotificationPermission.granted;
}
