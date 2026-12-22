import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/formatters.dart';
import '../data/models/product.dart';
import '../routes/app_routes.dart';
import 'app_image.dart';
import 'quantity_stepper.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap:
            () => Get.toNamed<void>(Routes.productDetails, arguments: product),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AppImage(product.imageUrl, width: double.infinity),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.name,
                style: theme.textTheme.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (product.weight.isNotEmpty)
                Text(
                  product.weight,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 4),
              if (product.canBuy) ...[
                Text(
                  formatRupees(product.price),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.primaryColor,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: QuantityStepper(product: product),
                ),
              ] else
                Text('Out of stock', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two columns on a phone and more on wider screens.
class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products, this.embedded = false});

  final List<Product> products;

  /// True inside another scroll view.
  final bool embedded;

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: embedded,
    primary: embedded ? false : null,
    physics: embedded ? const NeverScrollableScrollPhysics() : null,
    padding: embedded ? EdgeInsets.zero : const EdgeInsets.all(20),
    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 240,
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      // Leave room for larger system font sizes.
      mainAxisExtent: 200 + MediaQuery.textScalerOf(context).scale(84),
    ),
    itemCount: products.length,
    itemBuilder: (_, index) => ProductCard(product: products[index]),
  );
}
