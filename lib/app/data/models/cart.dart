import 'dart:collection';
import 'dart:convert';

import 'product.dart';

class CartItem {
  const CartItem(this.product, this.quantity);

  final Product product;
  final int quantity;

  double get total => product.price * quantity;
}

/// The shopping cart. Plain Dart, so it can be tested without Flutter.
class Cart {
  /// Also enforced by the `placeOrder` Cloud Function.
  static const maxQuantity = 50;

  final _items = <String, CartItem>{};

  UnmodifiableListView<CartItem> get items =>
      UnmodifiableListView(_items.values);

  bool get isEmpty => _items.isEmpty;
  int get count => _items.values.fold(0, (sum, item) => sum + item.quantity);
  double get total => _items.values.fold(0, (sum, item) => sum + item.total);

  /// How much less than the MRP the cart costs.
  double get savings => _items.values.fold(0, (sum, item) {
    final product = item.product;
    return product.discountPercent == 0
        ? sum
        : sum + (product.mrp - product.price) * item.quantity;
  });

  int quantityOf(String productKey) => _items[productKey]?.quantity ?? 0;

  /// Returns false when the product cannot be bought or is at the limit.
  bool add(Product product) {
    final quantity = quantityOf(product.key);
    if (!product.canBuy || quantity >= maxQuantity) return false;
    _items[product.key] = CartItem(product, quantity + 1);
    return true;
  }

  void decrease(String productKey) {
    final item = _items[productKey];
    if (item == null) return;
    if (item.quantity <= 1) {
      _items.remove(productKey);
    } else {
      _items[productKey] = CartItem(item.product, item.quantity - 1);
    }
  }

  void remove(String productKey) => _items.remove(productKey);

  void clear() => _items.clear();

  /// Applies current catalogue data. [latest] maps product keys to their
  /// current state, or null if the product was removed. Returns true when a
  /// price changed or an item had to be dropped.
  bool reconcile(Map<String, Product?> latest) {
    var changed = false;
    for (final MapEntry(:key, value: product) in latest.entries) {
      final item = _items[key];
      if (item == null) continue;
      if (product == null || !product.canBuy) {
        _items.remove(key);
        changed = true;
      } else {
        changed = changed || product.price != item.product.price;
        _items[key] = CartItem(product, item.quantity);
      }
    }
    return changed;
  }

  String encode() => jsonEncode([
    for (final item in _items.values)
      {'product': item.product.toJson(), 'quantity': item.quantity},
  ]);

  /// Restores a saved cart, ignoring anything unreadable.
  static Cart decode(String? source) {
    final cart = Cart();
    if (source == null || source.isEmpty) return cart;
    try {
      for (final entry in jsonDecode(source) as List) {
        final product = Product.fromJson(
          Map<String, dynamic>.from(entry['product'] as Map),
        );
        final quantity = (entry['quantity'] as int).clamp(1, maxQuantity);
        cart._items[product.key] = CartItem(product, quantity);
      }
    } catch (_) {
      return Cart();
    }
    return cart;
  }
}
