import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/formatters.dart';
import '../routes/app_routes.dart';
import '../services/cart_service.dart';

/// Floats above the bottom edge while the cart has something in it.
class CartBar extends StatelessWidget {
  const CartBar({super.key, this.atScreenEdge = true});

  /// False when something below it already keeps clear of the system gestures.
  final bool atScreenEdge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = theme.colorScheme.onPrimary;
    return Obx(() {
      final cart = Get.find<CartService>().cart;
      final count = cart.count;
      return AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        child:
            count == 0
                ? const SizedBox(width: double.infinity)
                : SafeArea(
                  top: false,
                  bottom: atScreenEdge,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    child: Material(
                      color: theme.primaryColor,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Get.toNamed<void>(Routes.cart),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.shopping_bag_rounded,
                                color: foreground,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '$count ${count == 1 ? 'item' : 'items'} · '
                                  '${formatRupees(cart.total)}',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: foreground,
                                  ),
                                ),
                              ),
                              Text(
                                'View cart',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: foreground,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: foreground,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
      );
    });
  }
}
