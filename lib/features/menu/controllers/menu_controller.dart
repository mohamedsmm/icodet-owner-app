import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import '../../../core/money.dart';
import '../../../core/providers.dart';
import 'package:owner/api/menu_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/models/menu_item.dart';

class MenuState {
  const MenuState({
    required this.categories,
    required this.items,
    required this.mocked,
    required this.fetchedAt,
  });

  final List<MenuCategory> categories;
  final List<MenuItem> items;
  final bool mocked;
  final DateTime fetchedAt;

  int get hiddenCount => items.where((item) => !item.available).length;

  MenuState copyWith({List<MenuItem>? items}) => MenuState(
        categories: categories,
        items: items ?? this.items,
        mocked: mocked,
        fetchedAt: fetchedAt,
      );
}

final menuControllerProvider =
    AsyncNotifierProvider<MenuController, MenuState>(MenuController.new);

class MenuController extends AsyncNotifier<MenuState> {
  @override
  Future<MenuState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw const ApiError(message: 'not_signed_in', status: 401);
    }
    final result = (await ref.read(menuApiProvider).load()).unwrap();
    return MenuState(
      categories: result.categories,
      items: result.items,
      mocked: result.mocked,
      fetchedAt: DateTime.now(),
    );
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await build());
    } on ApiError catch (error, stack) {
      if (state.value == null) state = AsyncError(error, stack);
    }
  }

  /// Optimistic availability switch: flips at once and rolls back on failure.
  Future<bool> toggleAvailable(MenuItem item) async {
    final current = state.value;
    if (current == null) return false;
    final next = !item.available;
    state = AsyncData(current.copyWith(
      items: current.items
          .map((each) =>
              each.id == item.id ? each.copyWith(available: next) : each)
          .toList(growable: false),
    ));
    try {
      (await ref.read(menuApiProvider).setAvailable(item.id, next)).unwrap();
      return true;
    } on ApiError {
      _replace(item);
      return false;
    }
  }

  Future<bool> updatePrice(MenuItem item, Money price) async {
    final current = state.value;
    if (current == null) return false;
    if (price.piastres <= 0) return false;
    final updated = item.copyWith(price: price);
    state = AsyncData(current.copyWith(
      items: current.items
          .map((each) => each.id == item.id ? updated : each)
          .toList(growable: false),
    ));
    try {
      (await ref.read(menuApiProvider).setPrice(item.id, price)).unwrap();
      return true;
    } on ApiError {
      _replace(item);
      return false;
    }
  }

  void _replace(MenuItem item) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(
      items: current.items
          .map((each) => each.id == item.id ? item : each)
          .toList(growable: false),
    ));
  }
}
