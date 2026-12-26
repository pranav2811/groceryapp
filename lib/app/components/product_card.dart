import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../config/theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../data/models/product.dart';
import '../routes/app_routes.dart';
import 'app_image.dart';
import 'quantity_stepper.dart';
import 'skeleton.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Card(
      child: InkWell(
        onTap:
            () => Get.toNamed<void>(Routes.productDetails, arguments: product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    // The ADD button hangs over the lower edge.
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Opacity(
                      opacity: product.canBuy ? 1 : 0.4,
                      child: AppImage(
                        product.imageUrl,
                        panel: AppColors.photoPanel,
                      ),
                    ),
                  ),
                  if (product.discountPercent > 0)
                    Positioned(
                      left: 0,
                      top: 12,
                      child: DiscountBadge(product.discountPercent),
                    ),
                  Positioned(
                    right: 12,
                    bottom: 0,
                    child:
                        product.canBuy
                            ? QuantityStepper(product: product)
                            : const _OutOfStock(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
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
                    Text(
                      product.weight,
                      style: text.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 6),
                  PriceText(product: product, style: text.titleMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DiscountBadge extends StatelessWidget {
  const DiscountBadge(this.percent, {super.key});

  final int percent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
    decoration: const BoxDecoration(
      color: AppColors.accent,
      borderRadius: BorderRadius.horizontal(right: Radius.circular(10)),
    ),
    child: Text(
      '$percent% OFF',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: AppColors.onAccent,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// The price, with the MRP struck through when there is a discount.
class PriceText extends StatelessWidget {
  const PriceText({super.key, required this.product, required this.style});

  final Product product;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: formatRupees(product.price),
      style: style,
      children: [
        if (product.discountPercent > 0)
          TextSpan(
            text: '  ${formatRupees(product.mrp)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}

class _OutOfStock extends StatelessWidget {
  const _OutOfStock();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Text('Out of stock', style: theme.textTheme.bodySmall),
    );
  }
}

/// Two columns on a phone and more on wider screens.
class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products, this.embedded = false});

  final List<Product> products;

  /// True inside another scroll view.
  final bool embedded;

  static SliverGridDelegate delegate(BuildContext context) =>
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        // Leave room for larger system font sizes.
        mainAxisExtent: 186 + MediaQuery.textScalerOf(context).scale(84),
      );

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: embedded,
    primary: embedded ? false : null,
    physics:
        embedded
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
    padding: embedded ? EdgeInsets.zero : const EdgeInsets.all(16),
    gridDelegate: delegate(context),
    itemCount: products.length,
    itemBuilder: (_, index) => ProductCard(product: products[index]),
  );
}

class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SkeletonGrid(
    count: 4,
    delegate: ProductGrid.delegate(context),
    padding: padding,
  );
}
