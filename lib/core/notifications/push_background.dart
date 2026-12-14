import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../config.dart';
import 'local_notifications.dart';
import 'notification_payload.dart';

/// A push that arrives while the app is in the background or closed.
///
/// FCM runs this in its own isolate, so none of the app's state exists here:
/// Firebase and the notification channel are set up again, the Arabic heading
/// and body are decided in the app (not on the server), and the notification is
/// shown. Without this handler a data-only push while the app is closed shows
/// nothing at all.
@pragma('vm:entry-point')
Future<void> handleBackgroundPush(RemoteMessage message) async {
  if (!AppConfig.notificationsEnabled) return;
  try {
    await Firebase.initializeApp();
  } on Object {
    // No Firebase configuration in this build: nothing to show.
    return;
  }
  final payload = NotificationPayload.fromData(message.data);
  // The channel and the action buttons live in LocalNotifications; a tap opens
  // the app, and the app reads the payload again on launch.
  await LocalNotifications.init(onResponse: (_, _) {});
  await LocalNotifications.show(payload);
}
