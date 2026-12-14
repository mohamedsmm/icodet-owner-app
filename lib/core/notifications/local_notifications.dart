import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';

import 'notification_payload.dart';

/// Shows pushes as system notifications, branded and grouped like the app.
///
/// Two channels: `owner_actions` for anything that needs an answer (approvals,
/// cashier requests, a device going offline) at maximum importance so it lands
/// as a heads-up straight away, and `owner_trends` for trend alerts at default
/// importance so they stay quiet.
class LocalNotifications {
  const LocalNotifications._();

  static const actionsChannel = 'owner_actions';
  static const trendsChannel = 'owner_trends';

  /// The app's accent colour, used as the notification colour.
  static const accent = Color(0xFF087E8B);

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _ready = false;

  static bool get ready => _ready;

  static Future<void> init({
    required void Function(NotificationPayload payload, String? actionId)
        onResponse,
  }) async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (response) {
          final raw = response.payload;
          if (raw == null || raw.isEmpty) return;
          try {
            final decoded = jsonDecode(raw);
            if (decoded is Map) {
              onResponse(
                NotificationPayload.fromData(Map<String, dynamic>.from(decoded)),
                response.actionId,
              );
            }
          } on Object catch (error) {
            debugPrint('notification payload failed: $error');
          }
        },
      );
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          actionsChannel,
          'محتاج قرارك',
          description: 'موافقات وطلبات الكاشير والأجهزة اللي فصلت',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          trendsChannel,
          'تنبيهات المبيعات',
          description: 'تغيرات المبيعات والتقارير اليومية',
          importance: Importance.defaultImportance,
          playSound: false,
        ),
      );
      _ready = true;
    } on Object catch (error) {
      debugPrint('local notifications disabled: $error');
      _ready = false;
    }
  }

  static Future<void> show(NotificationPayload payload) async {
    if (!_ready) return;
    try {
      final channel = payload.isTrend ? trendsChannel : actionsChannel;
      final channelName =
          payload.isTrend ? 'تنبيهات المبيعات' : 'محتاج قرارك';
      final actions = payload.isDecision
          ? <AndroidNotificationAction>[
              AndroidNotificationAction(
                'approve',
                'قبول',
                showsUserInterface: true,
                cancelNotification: true,
              ),
              AndroidNotificationAction(
                'reject',
                'رفض',
                showsUserInterface: true,
                cancelNotification: true,
              ),
            ]
          : null;
      await _plugin.show(
        id: payload.approvalUuid?.hashCode ?? DateTime.now().hashCode,
        title: payload.resolvedTitle,
        body: payload.resolvedBody,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel,
            channelName,
            channelDescription: payload.isTrend
                ? 'تغيرات المبيعات والتقارير اليومية'
                : 'موافقات وطلبات الكاشير والأجهزة اللي فصلت',
            importance:
                payload.isTrend ? Importance.defaultImportance : Importance.max,
            priority: payload.isTrend ? Priority.defaultPriority : Priority.max,
            color: accent,

            ticker: payload.resolvedTitle,
            category: payload.needsAnswer
                ? AndroidNotificationCategory.call
                : AndroidNotificationCategory.status,
            actions: actions,
            styleInformation: BigTextStyleInformation(payload.resolvedBody),
            // One stack per branch, and each alert still alerts on its own.
            groupKey: payload.groupKey,
            groupAlertBehavior: GroupAlertBehavior.children,
            visibility: NotificationVisibility.public,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': payload.type,
          if (payload.approvalUuid != null)
            'approval_uuid': payload.approvalUuid,
          if (payload.action != null) 'action': payload.action,
          if (payload.branch != null) 'branch': payload.branch,
          if (payload.amount != null) 'amount': payload.amount,
          if (payload.percent != null) 'percent': payload.percent,
        }),
      );
    } on Object catch (error) {
      debugPrint('notification show failed: $error');
    }
  }

  /// Replaces an approval notification with its outcome once the owner decided,
  /// so the shade never keeps asking for a decision that is already made.
  static Future<void> showOutcome(
    NotificationPayload payload, {
    required bool approved,
  }) async {
    if (!_ready) return;
    try {
      final title = approved ? 'تم القبول' : 'تم الرفض';
      await _plugin.show(
        id: payload.approvalUuid?.hashCode ?? DateTime.now().hashCode,
        title: '$title · ${payload.resolvedTitle}',
        body: payload.resolvedBody,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            trendsChannel,
            'تنبيهات المبيعات',
            importance: Importance.low,
            priority: Priority.low,
            color: accent,

            onlyAlertOnce: true,
            autoCancel: true,
          ),
        ),
      );
    } on Object catch (error) {
      debugPrint('notification outcome failed: $error');
    }
  }
}
