import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The two device actions the app asks the platform for.
///
/// Both are permission-free by design: `dial` opens the dialer through
/// ACTION_DIAL (the owner presses call), and `openNotificationSettings` opens
/// the app's own notification page once Android stops offering the prompt.
class DeviceActions {
  const DeviceActions._();

  static const _channel = MethodChannel('net.icodet.owner/native');

  /// Opens the dialer with [number] filled in. Returns false when the platform
  /// could not open it.
  static Future<bool> dial(String number) async {
    final trimmed = number.trim();
    if (trimmed.isEmpty) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'dial',
        {'number': trimmed},
      );
      return result ?? false;
    } on PlatformException catch (error) {
      debugPrint('dial failed: ${error.message}');
      return false;
    } on MissingPluginException {
      // Tests and desktop builds have no platform side.
      return false;
    }
  }

  static Future<bool> openNotificationSettings() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('openNotificationSettings');
      return result ?? false;
    } on PlatformException catch (error) {
      debugPrint('notification settings failed: ${error.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
