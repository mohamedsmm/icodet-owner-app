import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/owner_api.dart';
import '../../../core/money.dart';
import '../../../core/providers.dart';
import '../domain/menu_item.dart';

final menuRepositoryProvider = Provider<MenuRepository>(
  (ref) => MenuRepository(ref.watch(ownerApiProvider)),
);

class MenuResult {
  const MenuResult({
    required this.categories,
    required this.items,
    required this.branchName,
    required this.mocked,
  });

  final List<MenuCategory> categories;
  final List<MenuItem> items;
  final String? branchName;
  final bool mocked;
}

class MenuRepository {
  MenuRepository(this._api);

  final OwnerApi _api;

  /// GET /owner/menu/items?q= — the response carries the branch and the items,
  /// each item with its category id and name.
  Future<MenuResult> load({String? query}) async {
    final result = await _api.get(
      '/owner/menu/items',
      query: {if (query != null && query.isNotEmpty) 'q': query},
    );
    final items = _items(result.data);
    return MenuResult(
      categories: _categoriesFrom(items),
      items: items,
      branchName: (result.data['branch'] is Map
          ? (result.data['branch'] as Map)['name']
          : null)
          ?.toString(),
      mocked: result.mocked,
    );
  }

  /// PUT /owner/menu/items/{id} — partial body, price and/or available.
  Future<void> setPrice(int id, Money price) async {
    await _api.put('/owner/menu/items/$id', body: {'price': price.asDouble});
  }

  Future<void> setAvailable(int id, bool available) async {
    await _api.put('/owner/menu/items/$id', body: {'available': available});
  }

  static List<MenuItem> _items(Map<String, dynamic> data) {
    final raw = data['items'] ?? data['data'] ?? data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => MenuItem.fromJson(Map<String, dynamic>.from(e)))
        .where((item) => item.id != 0)
        .toList();
  }

  static List<MenuCategory> _categoriesFrom(List<MenuItem> items) {
    final seen = <int, MenuCategory>{};
    for (final item in items) {
      final name = item.categoryName;
      if (name == null || name.isEmpty) continue;
      seen.putIfAbsent(
        item.categoryId,
        () => MenuCategory(id: item.categoryId, name: name),
      );
    }
    return seen.values.toList(growable: false);
  }
}
