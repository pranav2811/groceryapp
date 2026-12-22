import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/busy_button.dart';
import '../../components/message_view.dart';
import '../../components/quantity_stepper.dart';
import '../../data/models/cart.dart';
import '../../services/cart_service.dart';
import 'cart_controller.dart';

class CartView extends GetView<CartController> {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final service = Get.find<CartService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: Obx(() {
        final cart = service.cart;
        if (cart.isEmpty) {
          return const MessageView(
            icon: Icons.shopping_cart_outlined,
            text: 'Your cart is empty',
          );
        }
        return Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: cart.items.length,
                separatorBuilder: (_, _) => const Divider(height: 24),
                itemBuilder:
                    (_, i) => _CartRow(
                      key: ValueKey(cart.items[i].product.key),
                      item: cart.items[i],
                    ),
              ),
            ),
            SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total', style: text.titleLarge),
                      Text(formatRupees(cart.total), style: text.titleLarge),
                    ],
                  ),
                  const SizedBox(height: 12),
                  BusyButton(
                    label: 'Checkout',
                    busy: controller.busy.value,
                    onPressed: controller.checkout,
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({super.key, required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = item.product;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AppImage(product.imageUrl, width: 56, height: 56),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: theme.textTheme.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                formatRupees(item.total),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.primaryColor,
                ),
              ),
            ],
          ),
        ),
        QuantityStepper(product: product),
      ],
    );
  }
}
