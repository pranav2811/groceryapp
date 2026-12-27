import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../data/models/app_order.dart';
import '../../data/repositories/catalog_repository.dart';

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
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                if (showCustomer && order.customerName.isNotEmpty)
                  order.customerName,
                if (createdAt != null) formatDateTime(createdAt),
                if (total != null) formatRupees(total),
              ].join(' · '),
              style: text.bodySmall,
            ),
            _Preview(order),
            _Progress(order.status),
          ],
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
          if (showCustomer)
            for (final line in order.listLines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('•  $line', style: text.bodyMedium),
              ),
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  OrderItemImage(item, size: 40),
                  const SizedBox(width: 12),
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

/// Pictures and names of what was ordered, visible without opening the card.
class _Preview extends StatelessWidget {
  const _Preview(this.order);

  final AppOrder order;

  static const _maxImages = 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = order.items;
    final hidden = items.length - _maxImages;
    if (items.isEmpty && order.imageUrl.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (order.imageUrl.isNotEmpty) _Thumbnail(order.imageUrl, 48),
              for (final item in items.take(_maxImages))
                OrderItemImage(item, size: 48),
              if (hidden > 0)
                Text('+$hidden', style: theme.textTheme.titleSmall),
            ],
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              items.map((item) => item.name).join(', '),
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

/// How far an open order has come. Nothing for finished or unpaid orders.
class _Progress extends StatelessWidget {
  const _Progress(this.status);

  final OrderStatus status;

  static const _steps = [
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.outForDelivery,
    OrderStatus.delivered,
  ];

  @override
  Widget build(BuildContext context) {
    final step = _steps.indexOf(status);
    if (step == -1 || status == OrderStatus.delivered) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          for (var i = 0; i < _steps.length; i++)
            Expanded(
              child: Container(
                height: 5,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: i <= step ? theme.primaryColor : theme.dividerColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class OrderItemImage extends StatefulWidget {
  const OrderItemImage(this.item, {super.key, required this.size});

  final OrderItem item;
  final double size;

  @override
  State<OrderItemImage> createState() => _OrderItemImageState();
}

class _OrderItemImageState extends State<OrderItemImage> {
  late Future<String> _url = _find();

  Future<String> _find() async {
    final item = widget.item;
    if (item.imageUrl.isNotEmpty) return item.imageUrl;
    if (item.category.isEmpty || item.productId.isEmpty) return '';
    return Get.find<CatalogRepository>().imageUrlOf(
      item.category,
      item.productId,
    );
  }

  @override
  void didUpdateWidget(OrderItemImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final (before, now) = (oldWidget.item, widget.item);
    if (before.imageUrl != now.imageUrl ||
        before.category != now.category ||
        before.productId != now.productId) {
      _url = _find();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _url,
    builder: (_, snapshot) => _Thumbnail(snapshot.data ?? '', widget.size),
  );
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail(this.url, this.size);

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: AppImage(
        url,
        width: size,
        height: size,
        panel: AppColors.photoPanel,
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
