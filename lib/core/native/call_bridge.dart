import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The call bridge, as the phone sees it.
///
/// The number itself is only available to the app that holds the call-screening
/// role, so the app asks the platform for the role, reads whether it holds it,
/// and reads the local queue the bridge fills while calls come in.
class CallBridge {
  const CallBridge._();

  static const _channel = MethodChannel('net.icodet.owner/native');

  /// Listens for the answer to the system role dialog.
  ///
  /// The dialog is answered outside the app, so the platform pushes the new
  /// state here; without it the screen kept the state it read before the owner
  /// answered.
  static void listen(Future<void> Function() onChanged) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'callScreeningChanged') {
        await onChanged();
      }
      return null;
    });
  }

  /// True when this app is the device's call-screening app right now.
  static Future<bool> holdsRole() async {
    try {
      return await _channel.invokeMethod<bool>('callScreeningStatus') ?? false;
    } on PlatformException catch (error) {
      debugPrint('call screening status failed: ${error.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Opens the system dialog that grants the role. The dialog is the user's to
  /// answer; the returned value is the state *before* they answer.
  static Future<bool> requestRole() async {
    try {
      return await _channel.invokeMethod<bool>('requestCallScreening') ?? false;
    } on PlatformException catch (error) {
      debugPrint('call screening request failed: ${error.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// True when the app may read the call state, which is what carries
  /// `answered` and `duration`. The number never depends on it.
  static Future<bool> canReadCallState() async {
    try {
      return await _channel.invokeMethod<bool>('hasPhoneState') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Asks for READ_PHONE_STATE. Optional: without it calls are still recorded.
  static Future<void> requestCallState() async {
    try {
      await _channel.invokeMethod<bool>('requestPhoneState');
    } on PlatformException catch (error) {
      debugPrint('phone state request failed: ${error.message}');
    } on MissingPluginException {
      // nothing to ask for without a platform side
    }
  }

  /// The calls the bridge logged, oldest first, as the platform wrote them.
  static Future<List<Map<String, dynamic>>> queue() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('callQueue');
      return [
        for (final row in raw ?? const <dynamic>[])
          if (row is String && row.trim().isNotEmpty) _decode(row),
      ];
    } on PlatformException catch (error) {
      debugPrint('call queue failed: ${error.message}');
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  static Future<int> count() async {
    try {
      return await _channel.invokeMethod<int>('callQueueCount') ?? 0;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }

  /// Drops the first [count] rows once the server has taken them.
  static Future<void> drop(int count) async {
    if (count <= 0) return;
    try {
      await _channel.invokeMethod<bool>('dropCallQueue', {'count': count});
    } on PlatformException catch (error) {
      debugPrint('dropping sent calls failed: ${error.message}');
    } on MissingPluginException {
      // nothing to drop without a platform side
    }
  }

  static Future<void> clearQueue() async {
    try {
      await _channel.invokeMethod<bool>('clearCallQueue');
    } on PlatformException catch (error) {
      debugPrint('clearing the call queue failed: ${error.message}');
    } on MissingPluginException {
      // nothing to clear without a platform side
    }
  }

  static Map<String, dynamic> _decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
    } catch (_) {
      return const {};
    }
  }
}
