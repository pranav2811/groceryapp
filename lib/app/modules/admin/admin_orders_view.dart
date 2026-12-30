import 'package:flutter/material.dart';

import '../../components/message_view.dart';
import '../../data/models/app_order.dart';
import 'admin_controller.dart';
import 'admin_order_card.dart';
import 'admin_widgets.dart';

/// All orders, one status at a time.
class AdminOrdersView extends StatefulWidget {
  const AdminOrdersView({super.key});

  @override
  State<AdminOrdersView> createState() => _AdminOrdersViewState();
}

class _AdminOrdersViewState extends State<AdminOrdersView> {
  static const _filters = {
    OrderStatus.pending: 'New',
    OrderStatus.confirmed: 'Packing',
    OrderStatus.outForDelivery: 'On the way',
    OrderStatus.delivered: 'Delivered',
    OrderStatus.awaitingPayment: 'Unpaid',
    OrderStatus.rejected: 'Rejected',
    OrderStatus.cancelled: 'Cancelled',
  };

  var _status = OrderStatus.pending;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Orders')),
    body: OrdersLoader(
      builder: (controller) {
        final orders = controller.withStatus(_status);
        return Column(
          children: [
            _buildFilters(controller),
            Expanded(
              child:
                  orders.isEmpty
                      ? MessageView(
                        icon: Icons.inbox_outlined,
                        text:
                            'No ${_filters[_status]!.toLowerCase()} orders '
                            'right now',
                      )
                      : ListView.separated(
                        // A new list for each filter starts at the top.
                        key: ValueKey(_status),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: orders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder:
                            (_, i) => AdminOrderCard(
                              key: ValueKey(orders[i].id),
                              order: orders[i],
                            ),
                      ),
            ),
          ],
        );
      },
    ),
  );

  Widget _buildFilters(AdminController controller) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: Row(
      spacing: 8,
      children: [
        for (final MapEntry(key: status, value: label) in _filters.entries)
          _buildFilter(status, label, controller.withStatus(status).length),
      ],
    ),
  );

  Widget _buildFilter(OrderStatus status, String label, int count) {
    // Only open orders are worth counting.
    final showCount = count > 0 && status.nextForAdmin.isNotEmpty;
    return ChoiceChip(
      label: Text(showCount ? '$label · $count' : label),
      selected: status == _status,
      showCheckmark: false,
      onSelected: (_) => setState(() => _status = status),
    );
  }
}
