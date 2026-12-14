import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/cache/offline_cache.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final cache = await OfflineCache.open();

  runApp(
    ProviderScope(
      overrides: [offlineCacheProvider.overrideWithValue(cache)],
      child: const OwnerApp(),
    ),
  );
}
