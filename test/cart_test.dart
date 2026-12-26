import 'package:flutter_test/flutter_test.dart';
import 'package:groceryapp/app/data/models/cart.dart';
import 'package:groceryapp/app/data/models/product.dart';

Product product(
  String id, {
  String category = 'Fruit',
  double price = 10,
  bool inStock = true,
  double mrp = 0,
}) => Product(
  id: id,
  category: category,
  name: id,
  price: price,
  inStock: inStock,
  mrp: mrp,
);

void main() {
  test('adds, counts and totals', () {
    final cart =
        Cart()
          ..add(product('apple', price: 12.5))
          ..add(product('apple', price: 12.5))
          ..add(product('banana', price: 5));
    expect(cart.count, 3);
    expect(cart.total, 30);
    expect(cart.items, hasLength(2));
  });

  test('works out discounts and savings', () {
    final walnuts = product('walnuts', price: 800, mrp: 1200);
    expect(walnuts.discountPercent, 33);
    expect(product('odd', price: 100, mrp: 80).discountPercent, 0);
    final cart =
        Cart()
          ..add(walnuts)
          ..add(walnuts)
          ..add(product('plain'));
    expect(cart.savings, 800);
    expect(Cart.decode(cart.encode()).savings, 800);
  });

  test('keeps products with the same id in different categories apart', () {
    final cart =
        Cart()
          ..add(product('1', category: 'Fruit'))
          ..add(product('1', category: 'Dairy'));
    expect(cart.items, hasLength(2));
  });

  test('decreasing the last one removes the item', () {
    final apple = product('apple');
    final cart = Cart()..add(apple);
    cart
      ..decrease(apple.key)
      ..decrease(apple.key);
    expect(cart.isEmpty, isTrue);
  });

  test('refuses out-of-stock and unpriced products and enforces the limit', () {
    final cart = Cart();
    expect(cart.add(product('gone', inStock: false)), isFalse);
    expect(cart.add(product('unpriced', price: 0)), isFalse);
    final apple = product('apple');
    for (var i = 0; i < Cart.maxQuantity; i++) {
      expect(cart.add(apple), isTrue);
    }
    expect(cart.add(apple), isFalse);
    expect(cart.count, Cart.maxQuantity);
  });

  test('reconcile updates prices and drops unavailable items', () {
    final apple = product('apple');
    final banana = product('banana');
    final cart =
        Cart()
          ..add(apple)
          ..add(banana);
    expect(cart.reconcile({apple.key: apple, banana.key: banana}), isFalse);
    expect(
      cart.reconcile({
        apple.key: product('apple', price: 15),
        banana.key: null,
      }),
      isTrue,
    );
    expect(cart.total, 15);
  });

  test('survives being saved and restored', () {
    final cart =
        Cart()
          ..add(product('apple', price: 12.5))
          ..add(product('apple', price: 12.5));
    final restored = Cart.decode(cart.encode());
    expect(restored.count, 2);
    expect(restored.total, 25);
    expect(Cart.decode('not json').isEmpty, isTrue);
    expect(Cart.decode(null).isEmpty, isTrue);
  });
}
