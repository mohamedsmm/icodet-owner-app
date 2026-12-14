import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/core/providers.dart';

/// The places the first-run tour points at. A widget that wants to be pointed
/// at takes the key from here; a step whose key is missing (a card that is
/// hidden, a screen that is not built yet) is skipped, not crashed on.
class TourKeys {
  const TourKeys._();

  static const branch = 'branch_chip';
  static const sales = 'sales_card';
  static const alerts = 'alerts_card';
  static const topItems = 'top_items_card';
  static const navigation = 'bottom_navigation';

  static final Map<String, GlobalKey> _keys = {
    branch: GlobalKey(debugLabel: branch),
    sales: GlobalKey(debugLabel: sales),
    alerts: GlobalKey(debugLabel: alerts),
    topItems: GlobalKey(debugLabel: topItems),
    navigation: GlobalKey(debugLabel: navigation),
  };

  static GlobalKey key(String id) => _keys[id]!;

  /// Widget keys are const only when the key object is const, and a GlobalKey
  /// is not; these getters keep the call sites readable.
  static GlobalKey get branchKey => _keys[branch]!;
  static GlobalKey get salesKey => _keys[sales]!;
  static GlobalKey get alertsKey => _keys[alerts]!;
  static GlobalKey get topItemsKey => _keys[topItems]!;
  static GlobalKey get navigationKey => _keys[navigation]!;

  static GlobalKey? existing(String id) => _keys[id];
}

class TourStep {
  const TourStep({
    required this.id,
    required this.title,
    required this.body,
  });

  final String id;
  final String title;
  final String body;
}

/// The first-run tour: five numbered steps, one element each.
const tourSteps = <TourStep>[
  TourStep(
    id: TourKeys.branch,
    title: 'الفرع',
    body: 'من هنا تختار الفرع. كل رقم في الشاشة بيتحسب على الفرع اللي مختاره.',
  ),
  TourStep(
    id: TourKeys.sales,
    title: 'مبيعات اليوم',
    body: 'مبيعات النهاردة لحد دلوقتي، وتحت منها نسبة التغيير عن نفس الوقت امبارح.',
  ),
  TourStep(
    id: TourKeys.alerts,
    title: 'التنبيهات',
    body: 'أي حاجة محتاجة قرارك تظهر هنا: موافقات، عجز كاشير، جهاز أوفلاين. اضغط عليها تروحلها.',
  ),
  TourStep(
    id: TourKeys.topItems,
    title: 'الأكثر مبيعاً',
    body: 'أول ٣ أصناف مبيعاً النهاردة في الفرع اللي مختاره، بالكمية والإيراد.',
  ),
  TourStep(
    id: TourKeys.navigation,
    title: 'التنقل',
    body: 'من هنا تتنقل بين اليوم والموافقات والتقارير والمنيو والمزيد.',
  ),
];

class TourState {
  const TourState({required this.active, required this.index});

  final bool active;
  final int index;

  TourState copyWith({bool? active, int? index}) =>
      TourState(active: active ?? this.active, index: index ?? this.index);
}

/// Remembers that the tour was seen, per account, on this device.
class TourSeen extends Notifier<bool> {
  static String keyFor(String user) => 'tour_seen:$user';

  @override
  bool build() {
    final session = ref.watch(sessionProvider);
    if (session == null) return true;
    final cached = ref.read(offlineCacheProvider).read(keyFor(session.userName));
    return cached?.json['seen'] == true;
  }

  Future<void> markSeen() async {
    final session = ref.read(sessionProvider);
    if (session == null) return;
    state = true;
    await ref.read(offlineCacheProvider).write(
          keyFor(session.userName),
          {'seen': true},
          DateTime.now(),
        );
  }

  /// «إعادة الشرح»: forgets the flag so the tour runs again from step one.
  Future<void> reset() async {
    final session = ref.read(sessionProvider);
    if (session == null) return;
    state = false;
    await ref.read(offlineCacheProvider).write(
          keyFor(session.userName),
          {'seen': false},
          DateTime.now(),
        );
  }
}

final tourSeenProvider = NotifierProvider<TourSeen, bool>(TourSeen.new);

class TourController extends Notifier<TourState> {
  @override
  TourState build() => const TourState(active: false, index: 0);

  void start() {
    final session = ref.read(sessionProvider);
    if (session == null || !session.isOwner) return;
    state = const TourState(active: true, index: 0);
  }

  /// Moves on, skipping any step whose element is not on screen.
  void next(List<String> visibleIds) {
    var index = state.index;
    do {
      index++;
    } while (index < tourSteps.length && !visibleIds.contains(tourSteps[index].id));
    if (index >= tourSteps.length) {
      finish();
      return;
    }
    state = state.copyWith(index: index);
  }

  void back(List<String> visibleIds) {
    var index = state.index;
    do {
      index--;
    } while (index >= 0 && !visibleIds.contains(tourSteps[index].id));
    if (index < 0) return;
    state = state.copyWith(index: index);
  }

  void finish() {
    state = const TourState(active: false, index: 0);
    ref.read(tourSeenProvider.notifier).markSeen();
  }
}

final tourControllerProvider =
    NotifierProvider<TourController, TourState>(TourController.new);
