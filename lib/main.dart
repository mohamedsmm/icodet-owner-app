import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/cache/offline_cache.dart';
import 'core/notifications/push_background.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A push that arrives while the app is closed runs in its own isolate, so the
  // handler is registered here, before anything else.
  try {
    FirebaseMessaging.onBackgroundMessage(handleBackgroundPush);
  } on Object catch (error) {
    debugPrint('background push handler not registered: $error');
  }
  await Hive.initFlutter();
  final cache = await OfflineCache.open();

  runApp(
    ProviderScope(
      overrides: [offlineCacheProvider.overrideWithValue(cache)],
      child: const OwnerApp(),
    ),
  );
}
