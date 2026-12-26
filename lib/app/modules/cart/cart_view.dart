import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/busy_button.dart';
import '../../components/message_view.dart';
import '../../components/quantity_stepper.dart';
import '../../data/models/cart.dart';
import '../../routes/app_routes.dart';
import '../../services/cart_service.dart';
import '../../services/session_service.dart';
import 'cart_controller.dart';

class CartView extends GetView<CartController> {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<CartService>();
    return Obx(() {
      final cart = service.cart;
      return Scaffold(
        appBar: AppBar(title: const Text('Your cart')),
        bottomNavigationBar:
            cart.isEmpty
                ? null
                : _CheckoutBar(
                  total: cart.total,
                  busy: controller.busy.value,
                  onCheckout: controller.checkout,
                ),
        body:
            cart.isEmpty
                ? MessageView(
                  icon: Icons.shopping_bag_outlined,
                  text: 'Your cart is empty. Add something fresh!',
                  actionLabel: 'Browse products',
                  onAction: () => Get.back<void>(),
                )
                : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const _DeliverTo(),
                    _Items(cart.items),
                    const SizedBox(height: 12),
                    _Bill(cart),
                  ],
                ),
      );
    });
  }
}

class _DeliverTo extends StatelessWidget {
  const _DeliverTo();

  @override
  Widget build(BuildContext context) => Obx(() {
    final theme = Theme.of(context);
    final address = Get.find<SessionService>().user.value?.address;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: ListTile(
          leading: Icon(Icons.location_on_rounded, color: theme.primaryColor),
          title: Text(
            address == null
                ? 'Where should we deliver?'
                : 'Deliver to ${address.type.label}',
            style: theme.textTheme.titleSmall,
          ),
          subtitle: Text(
            address?.summary ?? 'Add your address',
            style: theme.textTheme.bodySmall,
          ),
          trailing: Text(
            address == null ? 'Add' : 'Change',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.primaryColor,
            ),
          ),
          onTap: () => Get.toNamed<void>(Routes.addresses),
        ),
      ),
    );
  });
}

class _Items extends StatelessWidget {
  const _Items(this.items);

  final List<CartItem> items;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const Divider(height: 1),
            _CartRow(key: ValueKey(item.product.key), item: item),
          ],
        ],
      ),
    ),
  );
}

class _CartRow extends StatelessWidget {
  const _CartRow({super.key, required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final product = item.product;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AppImage(
              product.imageUrl,
              width: 64,
              height: 64,
              panel: AppColors.photoPanel,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: text.titleSmall?.copyWith(height: 1.35),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (product.weight.isNotEmpty)
                  Text(product.weight, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              QuantityStepper(product: product),
              const SizedBox(height: 4),
              Text(formatRupees(item.total), style: text.titleSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bill extends StatelessWidget {
  const _Bill(this.cart);

  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget line(String label, String value, TextStyle? style) => Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bill summary', style: text.titleMedium),
            const SizedBox(height: 10),
            line(
              'Items (${cart.count})',
              formatRupees(cart.total + cart.savings),
              text.bodyMedium,
            ),
            if (cart.savings > 0) ...[
              const SizedBox(height: 6),
              line(
                'Discount',
                '−${formatRupees(cart.savings)}',
                text.bodyMedium?.copyWith(
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
            const Divider(height: 24),
            line('To pay', formatRupees(cart.total), text.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({
    required this.total,
    required this.busy,
    required this.onCheckout,
  });

  final double total;
  final bool busy;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardColor,
      child: SafeArea(
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(formatRupees(total), style: theme.textTheme.titleLarge),
                  Text('Total', style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(width: 24),
              Expanded(
                child: BusyButton(
                  label: 'Checkout',
                  busy: busy,
                  onPressed: onCheckout,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
