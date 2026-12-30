import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../components/feedback.dart';
import '../../data/models/app_order.dart';
import '../../data/repositories/order_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/cart_service.dart';
import '../../services/payment_service.dart';
import '../../services/session_service.dart';
import '../../services/shop_service.dart';
import 'checkout_sheet.dart';

class CartController extends GetxController {
  final _cart = Get.find<CartService>();
  final _orders = Get.find<OrderRepository>();
  final busy = false.obs;

  // The id is reused while the cart stays the same, so retrying after a lost
  // connection cannot place the order twice.
  String _orderId = '';
  String _orderedCart = '';

  @override
  void onReady() {
    super.onReady();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      if (await _cart.refreshFromCatalog()) {
        showMessage('Your cart was updated with the latest prices and stock');
      }
    } catch (e) {
      // Not fatal: the server checks prices and stock again at checkout.
      debugPrint('Could not refresh the cart: $e');
    }
  }

  Future<void> checkout() async {
    final shop = Get.find<ShopService>();
    if (busy.value || _cart.cart.isEmpty || !shop.isReady) return;
    final total = shop.billFor(_cart.cart).total;
    final details = await showCheckoutSheet(total: total);
    if (details == null) return;

    busy.value = true;
    final contents = '${_cart.cart.encode()}${details.method.name}';
    if (contents != _orderedCart) {
      _orderId = _orders.newOrderId();
      _orderedCart = contents;
    }
    final placed = await guarded(() async {
      try {
        await _orders.placeCartOrder(
          orderId: _orderId,
          cart: _cart.cart,
          expectedTotal: total,
          address: details.address,
          method: details.method,
        );
      } on FirebaseFunctionsException catch (e) {
        if (e.code == 'failed-precondition') await _refreshQuietly();
        rethrow;
      }
    }, failure: 'Could not place your order. Please try again.');
    if (!placed) {
      busy.value = false;
      return;
    }

    // The order exists from here on, so the cart must not be ordered again.
    _cart.clear();
    var message = 'Order placed';
    if (details.method == PaymentMethod.upi) {
      try {
        await Get.find<PaymentService>().pay(
          OrderKind.cart,
          _orderId,
          Get.find<SessionService>().user.value!,
        );
      } on PaymentUnconfirmed {
        message = 'Payment received. Your order will update in a minute.';
      } catch (e) {
        debugPrint('Payment not completed: $e');
        message = 'Payment not completed. You can pay from your orders.';
      }
    }
    busy.value = false;
    unawaited(Get.offNamed<void>(Routes.orders));
    showMessage(message);
  }

  Future<void> _refreshQuietly() async {
    try {
      await _cart.refreshFromCatalog();
    } catch (e) {
      debugPrint('Could not refresh the cart: $e');
    }
  }
}
