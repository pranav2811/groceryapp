import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/bill_summary.dart';
import '../../components/busy_button.dart';
import '../../components/message_view.dart';
import '../../components/quantity_stepper.dart';
import '../../data/models/bill.dart';
import '../../data/models/cart.dart';
import '../../routes/app_routes.dart';
import '../../services/cart_service.dart';
import '../../services/session_service.dart';
import '../../services/shop_service.dart';
import 'cart_controller.dart';

class CartView extends GetView<CartController> {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<CartService>();
    final shop = Get.find<ShopService>();
    return Obx(() {
      final cart = service.cart;
      final bill = shop.billFor(cart);
      return Scaffold(
        appBar: AppBar(title: const Text('Your cart')),
        bottomNavigationBar:
            cart.isEmpty
                ? null
                : _CheckoutBar(
                  total: bill.total,
                  busy: controller.busy.value || !shop.isReady,
                  onCheckout: controller.checkout,
                ),
        body:
            cart.isEmpty
                ? MessageView(
                  icon: Icons.shopping_bag_outlined,
                  text: 'Your cart is empty. Stock up your kitchen!',
                  actionLabel: 'Browse products',
                  onAction: () => Get.back<void>(),
                )
                : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const _DeliverTo(),
                    _Items(cart.items),
                    const SizedBox(height: 12),
                    if (shop.isReady) ...[
                      _FreeDeliveryHint(
                        rule: shop.delivery.value!,
                        itemsTotal: bill.itemsTotal,
                      ),
                      _Bill(bill: bill, savings: cart.savings),
                    ],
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
  const _Bill({required this.bill, required this.savings});

  final Bill bill;
  final double savings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Bill summary', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                BillSummary(bill),
              ],
            ),
          ),
          if (savings > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: theme.primaryColor.withValues(alpha: 0.12),
              child: Text(
                'You save ${formatRupees(savings)} on MRP',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.primaryColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// How close the cart is to free delivery.
class _FreeDeliveryHint extends StatelessWidget {
  const _FreeDeliveryHint({required this.rule, required this.itemsTotal});

  final DeliveryRule rule;
  final double itemsTotal;

  @override
  Widget build(BuildContext context) {
    final missing = rule.missingFor(itemsTotal);
    if (missing == null || rule.fee == 0) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isFree = missing == 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                Icons.delivery_dining_rounded,
                color: isFree ? theme.primaryColor : AppColors.accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isFree
                          ? 'You get free delivery'
                          : 'Add ${formatRupees(missing)} more for free '
                              'delivery',
                      style: theme.textTheme.titleSmall,
                    ),
                    if (!isFree) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: itemsTotal / rule.freeFrom!,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(3),
                        color: AppColors.accent,
                        backgroundColor: theme.dividerColor,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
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
                  Text('To pay', style: theme.textTheme.bodySmall),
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
