import 'app_order.dart';

/// How the shop is doing on one day.
class DaySummary {
  const DaySummary({required this.orders, required this.sales});

  final int orders;
  final double sales;

  /// Counts what was ordered on the day of [now], leaving out orders that
  /// were dropped or never paid.
  factory DaySummary.of(Iterable<AppOrder> all, DateTime now) {
    const ignored = {
      OrderStatus.cancelled,
      OrderStatus.rejected,
      OrderStatus.awaitingPayment,
    };
    final today = [
      for (final order in all)
        if (order.createdAt?.toLocal() case final placed?
            when placed.year == now.year &&
                placed.month == now.month &&
                placed.day == now.day &&
                !ignored.contains(order.status))
          order,
    ];
    return DaySummary(
      orders: today.length,
      sales: today.fold(0, (sum, order) => sum + (order.total ?? 0)),
    );
  }
}
