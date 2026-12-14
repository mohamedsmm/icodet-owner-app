import 'package:owner/core/money.dart';

class MenuCategory {
  const MenuCategory({required this.id, required this.name});

  final int id;
  final String name;

  static MenuCategory? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! num || name == null) return null;
    return MenuCategory(id: id.toInt(), name: name.toString());
  }
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.price,
    required this.cost,
    required this.available,
  });

  final int id;
  final String name;
  final int categoryId;
  final String? categoryName;
  final Money price;
  final Money? cost;
  final bool available;

  /// Null when the item has no cost recorded yet.
  int? get marginPct {
    final itemCost = cost;
    if (itemCost == null || price.piastres <= 0) return null;
    return ((price.piastres - itemCost.piastres) / price.piastres * 100).round();
  }

  bool get lowMargin => (marginPct ?? 100) < 40;

  MenuItem copyWith({Money? price, bool? available}) => MenuItem(
        id: id,
        name: name,
        categoryId: categoryId,
        categoryName: categoryName,
        price: price ?? this.price,
        cost: cost,
        available: available ?? this.available,
      );

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    final rawCost = json['cost'];
    return MenuItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      categoryName: (json['category'] ?? json['category_name'])?.toString(),
      price: Money.fromApi(json['price']),
      cost: rawCost == null ? null : Money.fromApi(rawCost),
      available: json['available'] == true || json['is_available'] == true,
    );
  }
}
