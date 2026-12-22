import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../components/feedback.dart';
import '../../data/models/app_order.dart';
import '../../data/repositories/order_repository.dart';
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
      await Get.find<PaymentService>().pay(order.id, _user);
      showMessage('Payment received');
    } on PaymentCancelled {
      showMessage('Payment not completed');
    }
  }, 'Could not take the payment. Please try again.');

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
            if (order.status == OrderStatus.awaitingPayment &&
                Constants.upiEnabled)
              FilledButton.tonal(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: _busy ? null : () => _pay(order),
                child: const Text('Pay now'),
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
