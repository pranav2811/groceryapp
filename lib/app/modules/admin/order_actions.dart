import 'package:get/get.dart';

import '../../components/feedback.dart';
import '../../data/models/app_order.dart';
import '../../data/repositories/order_repository.dart';

/// What the shop's next step with an order is called.
String actionLabel(OrderStatus next) => switch (next) {
  OrderStatus.confirmed => 'Accept order',
  OrderStatus.outForDelivery => 'Send out',
  OrderStatus.delivered => 'Mark delivered',
  OrderStatus.rejected => 'Reject',
  _ => next.label,
};

/// The step that moves [order] forward, if there is one.
OrderStatus? nextStep(AppOrder order) => order.status.nextForAdmin
    .firstWhereOrNull((status) => status != OrderStatus.rejected);

Future<void> moveOrder(AppOrder order, OrderStatus status) async {
  if (status == OrderStatus.rejected) {
    final confirmed = await confirm(
      title: 'Reject this order?',
      message:
          order.isPaid
              ? 'It is already paid. Refund it in the Razorpay dashboard.'
              : 'The customer will see it as rejected.',
      action: 'Reject',
    );
    if (!confirmed) return;
  }
  await guarded(
    () => Get.find<OrderRepository>().updateStatus(order, status),
    failure: 'Could not update the order. Please try again.',
  );
}
