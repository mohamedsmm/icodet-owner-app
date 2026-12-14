import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/widget_refresh.dart';
import '../ui/widget_variants.dart';
import 'overview_controller.dart';

/// What the home-screen widget shows, built from the same data the home screen
/// already loaded, so the preview and the widget never disagree.
final widgetDataProvider = FutureProvider<OwnerWidgetData?>((ref) async {
  final overview = ref.watch(overviewControllerProvider).value?.overview;
  final session = ref.watch(sessionProvider);
  return loadWidgetData(
    overview: overview,
    branch: session?.restaurantName,
  );
});
