import 'package:get/get.dart';

import '../data/local/app_storage.dart';
import '../data/models/cart.dart';
import '../data/models/product.dart';
import '../data/repositories/catalog_repository.dart';

/// App-wide cart, saved on the device so it survives a restart.
class CartService extends GetxService {
  final _storage = Get.find<AppStorage>();
  late final Rx<Cart> _cart = Cart.decode(_storage.cart).obs;

  /// Reading this inside an `Obx` rebuilds it when the cart changes.
  Cart get cart => _cart.value;

  bool add(Product product) {
    final added = cart.add(product);
    if (added) _changed();
    return added;
  }

  /// Adds up to [quantity] of [product] and returns how many fitted.
  int addMany(Product product, int quantity) {
    var added = 0;
    while (added < quantity && cart.add(product)) {
      added++;
    }
    if (added > 0) _changed();
    return added;
  }

  void decrease(Product product) {
    cart.decrease(product.key);
    _changed();
  }

  void remove(Product product) {
    cart.remove(product.key);
    _changed();
  }

  void clear() {
    cart.clear();
    _changed();
  }

  /// Fetches current prices and stock. Returns true if the cart was affected.
  Future<bool> refreshFromCatalog() async {
    if (cart.isEmpty) return false;
    final latest = await Get.find<CatalogRepository>().latest(
      cart.items.map((item) => item.product),
    );
    final affected = cart.reconcile(latest);
    _changed();
    return affected;
  }

  void _changed() {
    _cart.refresh();
    _storage.setCart(cart.encode());
  }
}
