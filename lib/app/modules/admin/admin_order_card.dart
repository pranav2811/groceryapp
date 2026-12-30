import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/formatters.dart';
import '../../../utils/launcher.dart';
import '../../data/models/app_order.dart';
import '../orders/order_card.dart';
import 'admin_order_view.dart';
import 'order_actions.dart';

/// One order at a glance, with its next step. Tapping it opens the details.
class AdminOrderCard extends StatelessWidget {
  const AdminOrderCard({super.key, required this.order});

  final AppOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final address = order.address;
    final createdAt = order.createdAt;
    final total = order.total;
    final next = nextStep(order);
    final isOpen = order.status.nextForAdmin.isNotEmpty;
    return Card(
      child: InkWell(
        onTap:
            () => Get.to<void>(
              () => AdminOrderView(kind: order.kind, id: order.id),
            ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.customerName.isEmpty
                          ? 'Customer'
                          : order.customerName,
                      style: text.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    total == null ? 'No total yet' : formatRupees(total),
                    style: total == null ? text.bodySmall : text.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      [
                        '#${shortId(order.id)}',
                        if (createdAt != null)
                          timeAgo(createdAt, DateTime.now()),
                        order.isPaid ? 'Paid' : order.paymentMethod.label,
                      ].join(' · '),
                      style: text.bodySmall,
                    ),
                  ),
                  StatusLabel(order.status),
                ],
              ),
              OrderPreview(order),
              if (address != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      address.pin == null
                          ? Icons.location_on_outlined
                          : Icons.where_to_vote_rounded,
                      size: 16,
                      color: theme.primaryColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        address.summary,
                        style: text.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              if (isOpen) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child:
                          next == null
                              ? Text(
                                'Waiting for the customer to pay',
                                style: text.bodySmall,
                              )
                              : FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(44),
                                ),
                                onPressed: () => moveOrder(order, next),
                                child: Text(actionLabel(next)),
                              ),
                    ),
                    if (address != null) ...[
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Call',
                        onPressed: () => callCustomer(address),
                        icon: const Icon(Icons.call_rounded, size: 20),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Directions',
                        onPressed: () => openDirections(address),
                        icon: const Icon(Icons.directions_rounded, size: 20),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
