import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../data/models/app_order.dart';

/// One order, used by both the customer and the admin lists. [actions] are the
/// buttons that list allows.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.actions,
    this.showCustomer = false,
  });

  final AppOrder order;
  final List<Widget> actions;
  final bool showCustomer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final createdAt = order.createdAt;
    final address = order.address;
    final total = order.total;
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        title: Text('Order #${shortId(order.id)}', style: text.titleSmall),
        subtitle: Text(
          [
            if (showCustomer && order.customerName.isNotEmpty)
              order.customerName,
            if (createdAt != null) formatDateTime(createdAt),
            if (total != null) formatRupees(total),
          ].join(' · '),
          style: text.bodySmall,
        ),
        trailing: _StatusLabel(order.status),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (order.imageUrl.isNotEmpty) ...[
            GestureDetector(
              onTap: () => _openImage(order.imageUrl),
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
          ],
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.quantity} × ${item.name}',
                      style: text.bodyMedium,
                    ),
                  ),
                  Text(formatRupees(item.total), style: text.bodyMedium),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            '${order.paymentMethod.label} · '
            '${order.isPaid ? 'Paid' : 'Not paid yet'}',
            style: text.bodyMedium,
          ),
          if (address != null) ...[
            const SizedBox(height: 8),
            Text(address.summary, style: text.bodyMedium),
            Text('${address.name} · ${address.phone}', style: text.bodyMedium),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }

  void _openImage(String url) => Get.dialog<void>(
    Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            maxScale: 5,
            child: AppImage(url, fit: BoxFit.contain),
          ),
          const SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: CloseButton(color: Colors.white),
            ),
          ),
        ],
      ),
    ),
  );
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel(this.status);

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = switch (status) {
      OrderStatus.delivered => colors.primary,
      OrderStatus.rejected || OrderStatus.cancelled => colors.error,
      _ => Colors.orange.shade800,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
      ),
    );
  }
}
