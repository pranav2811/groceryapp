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

/// An ADD button that turns into − n + once the product is in the cart.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.product});

  final Product product;

  static const _width = 96.0;
  static const _height = 38.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = Get.find<CartService>();
    return Obx(() {
      final quantity = service.cart.quantityOf(product.key);
      final inCart = quantity > 0;
      final foreground =
          inCart ? theme.colorScheme.onPrimary : theme.primaryColor;
      final label = theme.textTheme.titleSmall?.copyWith(color: foreground);

      Widget action(IconData icon, String tooltip, VoidCallback onTap) =>
          Expanded(
            child: Tooltip(
              message: tooltip,
              child: InkWell(
                onTap: onTap,
                child: SizedBox(
                  height: _height,
                  child: Icon(icon, size: 18, color: foreground),
                ),
              ),
            ),
          );

      return Material(
        color: inCart ? theme.primaryColor : theme.cardColor,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: product.canBuy ? theme.primaryColor : theme.dividerColor,
          ),
        ),
        child: SizedBox(
          width: _width,
          height: _height,
          child:
              inCart
                  ? Row(
                    children: [
                      action(
                        Icons.remove_rounded,
                        'Remove one ${product.name}',
                        () => service.decrease(product),
                      ),
                      Text('$quantity', style: label),
                      action(
                        Icons.add_rounded,
                        'Add one more ${product.name}',
                        () => addToCart(product),
                      ),
                    ],
                  )
                  : InkWell(
                    onTap: product.canBuy ? () => addToCart(product) : null,
                    child: Center(
                      child: Text(
                        'ADD',
                        semanticsLabel: 'Add ${product.name}',
                        style: label,
                      ),
                    ),
                  ),
        ),
      );
    });
  }
}
