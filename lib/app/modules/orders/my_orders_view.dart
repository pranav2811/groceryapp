import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../../utils/formatters.dart';
import '../../components/feedback.dart';
import '../../data/models/app_order.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/cart_service.dart';
import '../../services/payment_service.dart';
import '../../services/session_service.dart';
import 'order_card.dart';
import 'order_tabs.dart';

class MyOrdersView extends StatefulWidget {
  const MyOrdersView({super.key});

  @override
  State<MyOrdersView> createState() => _MyOrdersViewState();
}

class _MyOrdersViewState extends State<MyOrdersView> {
  final _orders = Get.find<OrderRepository>();
  final _user = Get.find<SessionService>().user.value!;
  var _busy = false;

  Future<void> _run(Future<void> Function() action, String failure) async {
    setState(() => _busy = true);
    await guarded(action, failure: failure);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pay(AppOrder order) => _run(() async {
    try {
      await Get.find<PaymentService>().pay(order.kind, order.id, _user);
      showMessage('Payment received');
    } on PaymentCancelled {
      showMessage('Payment not completed');
    } on PaymentUnconfirmed {
      showMessage('Payment received. Your order will update in a minute.');
    }
  }, 'Could not take the payment. Please try again.');

  /// Orders from the first version of the app do not say which products they
  /// held, so those cannot be repeated.
  bool _canReorder(AppOrder order) =>
      order.status.nextForAdmin.isEmpty &&
      order.items.any((item) => item.productId.isNotEmpty);

  /// Puts whatever is still sold into the cart, at today's prices.
  Future<void> _reorder(AppOrder order) => _run(() async {
    final items = [
      for (final item in order.items)
        if (item.productId.isNotEmpty) item,
    ];
    final catalog = Get.find<CatalogRepository>();
    final products = await Future.wait(
      items.map((item) => catalog.product(item.category, item.productId)),
    );
    final cart = Get.find<CartService>();
    var missing = 0;
    for (final (i, product) in products.indexed) {
      final added =
          product == null ? 0 : cart.addMany(product, items[i].quantity);
      if (added < items[i].quantity) missing++;
    }
    if (missing == items.length && cart.cart.isEmpty) {
      showError('None of these products are available right now');
      return;
    }
    unawaited(Get.toNamed<void>(Routes.cart));
    if (missing > 0) showMessage('Some items could not be added');
  }, 'Could not add these items. Please try again.');

  Future<void> _cancel(AppOrder order) async {
    final confirmed = await confirm(
      title: 'Cancel this order?',
      message: 'This cannot be undone.',
      action: 'Cancel order',
    );
    if (confirmed) {
      await _run(
        () => _orders.cancel(order),
        'Could not cancel. The shop may have accepted the order already.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => OrderTabs(
    title: 'Your orders',
    watch: (kind) => _orders.watchMine(kind, _user.uid),
    itemBuilder:
        (order) => OrderCard(
          key: ValueKey(order.id),
          order: order,
          actions: [
            if (Constants.onlinePayments && order.canPayOnline)
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: _busy ? null : () => _pay(order),
                child: Text('Pay ${formatRupees(order.total!)} online'),
              ),
            if (_canReorder(order))
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: _busy ? null : () => _reorder(order),
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: const Text('Order again'),
              ),
            // A paid order needs a refund, which the shop handles.
            if (order.status.customerCanCancel && !order.isPaid)
              OutlinedButton(
                onPressed: _busy ? null : () => _cancel(order),
                child: const Text('Cancel order'),
              ),
          ],
        ),
  );
}
