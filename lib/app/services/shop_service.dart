import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';

import '../data/models/bill.dart';
import '../data/models/cart.dart';
import '../data/models/category.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/shop_repository.dart';

/// The delivery fee and GST rates, kept up to date while someone is signed in.
class ShopService extends GetxService {
  /// Null until loaded.
  final delivery = Rxn<DeliveryRule>();
  final categories = Rxn<List<Category>>();

  final _subscriptions = <StreamSubscription<Object?>>[];

  bool get isReady => delivery.value != null && categories.value != null;

  void start() {
    stop();
    _subscriptions
      ..add(
        Get.find<ShopRepository>().watchDelivery().listen(
          (rule) => delivery.value = rule,
          onError: (Object e) {
            // The server works out the bill again and refuses a wrong total.
            debugPrint('Could not load the delivery fee: $e');
            delivery.value ??= const DeliveryRule();
          },
        ),
      )
      ..add(
        Get.find<CatalogRepository>().watchCategories().listen(
          (all) => categories.value = all,
          onError: (Object e) {
            debugPrint('Could not load the GST rates: $e');
            categories.value ??= const [];
          },
        ),
      );
  }

  void stop() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  /// Reading this inside an `Obx` follows changes to the fee and the rates.
  Bill billFor(Cart cart) {
    final rates = {
      for (final category in categories.value ?? const <Category>[])
        category.name: category.taxRate ?? 0,
    };
    return Bill.of([
      for (final item in cart.items)
        (
          price: item.product.price,
          quantity: item.quantity,
          taxRate: rates[item.product.category] ?? 0,
        ),
    ], delivery.value ?? const DeliveryRule());
  }
}
