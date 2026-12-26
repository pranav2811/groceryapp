import 'package:flutter/material.dart';

import '../../../config/theme/app_theme.dart';
import '../../components/app_image.dart';
import '../../components/cart_bar.dart';
import '../../components/product_card.dart';
import '../../components/quantity_stepper.dart';
import '../../data/models/product.dart';

class ProductDetailsView extends StatefulWidget {
  const ProductDetailsView({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailsView> createState() => _ProductDetailsViewState();
}

class _ProductDetailsViewState extends State<ProductDetailsView> {
  var _page = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final product = widget.product;
    final images = product.imageUrls.isEmpty ? [''] : product.imageUrls;
    return Scaffold(
      appBar: AppBar(title: Text(product.category)),
      bottomNavigationBar: const CartBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Card(
            color: AppColors.photoPanel,
            child: Column(
              children: [
                SizedBox(
                  height: 300,
                  child: PageView.builder(
                    itemCount: images.length,
                    onPageChanged: (page) => setState(() => _page = page),
                    itemBuilder:
                        (_, i) => Padding(
                          padding: const EdgeInsets.all(16),
                          child: AppImage(
                            images[i],
                            fit: BoxFit.contain,
                            panel: AppColors.photoPanel,
                          ),
                        ),
                  ),
                ),
                if (images.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      '${_page + 1} of ${images.length}',
                      style: text.bodySmall?.copyWith(color: Colors.black54),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: text.headlineSmall),
                  if (product.discountPercent > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${product.discountPercent}% off the MRP',
                      style: text.titleSmall?.copyWith(
                        color: theme.primaryColor,
                      ),
                    ),
                  ],
                  if (product.weight.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(product.weight, style: text.bodyMedium),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child:
                            product.canBuy
                                ? PriceText(
                                  product: product,
                                  style: text.headlineMedium,
                                )
                                : Text(
                                  'Out of stock',
                                  style: text.headlineMedium,
                                ),
                      ),
                      if (product.canBuy) QuantityStepper(product: product),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (product.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('About this product', style: text.titleMedium),
                    const SizedBox(height: 6),
                    Text(product.description, style: text.bodyMedium),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
