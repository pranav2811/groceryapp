import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/models/cart.dart';
import '../data/models/product.dart';
import '../services/cart_service.dart';
import 'feedback.dart';

void addToCart(Product product) {
  if (Get.find<CartService>().add(product)) return;
  showError(
    product.canBuy
        ? 'You can order up to ${Cart.maxQuantity} of each item'
        : '${product.name} is out of stock',
  );
}

/// An add button that turns into − n + once the product is in the cart.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = Get.find<CartService>();
    return Obx(() {
      final quantity = service.cart.quantityOf(product.key);
      final add = IconButton.filled(
        tooltip: 'Add ${product.name}',
        visualDensity: VisualDensity.compact,
        onPressed: product.canBuy ? () => addToCart(product) : null,
        icon: const Icon(Icons.add_rounded),
      );
      if (quantity == 0) return add;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.outlined(
            tooltip: 'Remove one ${product.name}',
            visualDensity: VisualDensity.compact,
            onPressed: () => service.decrease(product),
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
          ),
          add,
        ],
      );
    });
  }
}
