import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/quantity_stepper.dart';
import '../../data/models/product.dart';
import '../../routes/app_routes.dart';
import '../../services/cart_service.dart';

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
    final product = widget.product;
    final images = product.imageUrls.isEmpty ? [''] : product.imageUrls;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Container(
            height: 300,
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: PageView.builder(
              itemCount: images.length,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (_, i) => AppImage(images[i], fit: BoxFit.contain),
            ),
          ),
          if (images.length > 1) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < images.length; i++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          i == _page ? theme.primaryColor : theme.dividerColor,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          Text(product.name, style: theme.textTheme.headlineMedium),
          if (product.weight.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(product.weight, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                product.canBuy ? formatRupees(product.price) : 'Out of stock',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: product.canBuy ? theme.primaryColor : theme.hintColor,
                ),
              ),
              if (product.canBuy) QuantityStepper(product: product),
            ],
          ),
          if (product.description.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(product.description, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(20),
        child: Obx(() {
          final inCart =
              Get.find<CartService>().cart.quantityOf(product.key) > 0;
          return FilledButton(
            onPressed:
                inCart
                    ? () => Get.toNamed<void>(Routes.cart)
                    : product.canBuy
                    ? () => addToCart(product)
                    : null,
            child: Text(inCart ? 'View cart' : 'Add to cart'),
          );
        }),
      ),
    );
  }
}
