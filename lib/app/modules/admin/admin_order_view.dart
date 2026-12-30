import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/formatters.dart';
import '../../../utils/launcher.dart';
import '../../components/app_image.dart';
import '../../components/bill_summary.dart';
import '../../components/message_view.dart';
import '../../data/models/app_order.dart';
import '../../data/models/delivery_address.dart';
import '../orders/order_card.dart';
import 'admin_controller.dart';
import 'list_text_view.dart';
import 'order_actions.dart';
import 'order_slip.dart';

/// Everything about one order. Follows the order as it changes.
class AdminOrderView extends StatelessWidget {
  const AdminOrderView({super.key, required this.kind, required this.id});

  final OrderKind kind;
  final String id;

  @override
  Widget build(BuildContext context) => Obx(() {
    final order = Get.find<AdminController>().find(kind, id);
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const MessageView(
          icon: Icons.receipt_long_outlined,
          text: 'This order is no longer in the list',
        ),
      );
    }
    final address = order.address;
    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${shortId(order.id)}'),
        actions: [
          IconButton(
            tooltip: 'Print',
            onPressed: () => printOrder(order),
            icon: const Icon(Icons.print_rounded),
          ),
        ],
      ),
      bottomNavigationBar:
          order.status.nextForAdmin.isEmpty ? null : _Actions(order),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Heading(order),
          if (address != null) ...[
            const SizedBox(height: 12),
            _Customer(address),
          ],
          const SizedBox(height: 12),
          if (order.kind == OrderKind.photo)
            _PhotoList(order)
          else
            _Items(order),
          if (order.bill case final bill?) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: BillSummary(
                  bill,
                  totalLabel: 'Total',
                  showDelivery: order.deliveryFee != null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  });
}

class _Heading extends StatelessWidget {
  const _Heading(this.order);

  final AppOrder order;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final createdAt = order.createdAt;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    createdAt == null ? 'Just now' : formatDateTime(createdAt),
                    style: text.titleSmall,
                  ),
                ),
                StatusLabel(order.status),
              ],
            ),
            const SizedBox(height: 2),
            Text(order.paymentSummary, style: text.bodyMedium),
            OrderProgress(order.status),
          ],
        ),
      ),
    );
  }
}

class _Customer extends StatelessWidget {
  const _Customer(this.address);

  final DeliveryAddress address;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(address.name, style: text.titleMedium),
            Text(address.phone, style: text.bodyMedium),
            const SizedBox(height: 6),
            Text(address.summary, style: text.bodyMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => callCustomer(address),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text('Call'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => openDirections(address),
                    icon: Icon(
                      address.pin == null
                          ? Icons.directions_rounded
                          : Icons.where_to_vote_rounded,
                      size: 18,
                    ),
                    label: const Text('Navigate'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Items extends StatelessWidget {
  const _Items(this.order);

  final AppOrder order;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Items (${order.items.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          for (final item in order.items) OrderItemRow(item),
        ],
      ),
    ),
  );
}

class _PhotoList extends StatelessWidget {
  const _PhotoList(this.order);

  final AppOrder order;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isRead = order.listText != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Handwritten list', style: text.titleMedium),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => openPhoto(order.imageUrl),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AppImage(
                  order.imageUrl,
                  height: 200,
                  width: double.infinity,
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final line in order.listLines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('•  $line', style: text.bodyMedium),
              ),
            const SizedBox(height: 4),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
              onPressed: () => Get.to<void>(() => ListTextView(order: order)),
              icon: Icon(
                isRead ? Icons.edit_rounded : Icons.document_scanner_rounded,
                size: 18,
              ),
              label: Text(isRead ? 'Edit list and total' : 'Read list'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.order);

  final AppOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = nextStep(order);
    return Material(
      color: theme.cardColor,
      child: SafeArea(
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: () => moveOrder(order, OrderStatus.rejected),
                  child: Text(actionLabel(OrderStatus.rejected)),
                ),
              ),
              if (next != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () => moveOrder(order, next),
                    child: Text(actionLabel(next)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
