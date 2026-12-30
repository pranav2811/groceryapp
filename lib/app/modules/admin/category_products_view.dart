import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/feedback.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../data/models/product.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../services/shop_service.dart';
import 'admin_widgets.dart';
import 'product_form_view.dart';
import 'tax_rates_view.dart';

/// The products of one category, for the shop to edit.
class CategoryProductsView extends StatefulWidget {
  const CategoryProductsView({super.key, required this.category});

  final String category;

  @override
  State<CategoryProductsView> createState() => _CategoryProductsViewState();
}

class _CategoryProductsViewState extends State<CategoryProductsView> {
  final _catalog = Get.find<CatalogRepository>();
  var _query = '';

  Future<void> _delete() async {
    final confirmed = await confirm(
      title: 'Delete ${widget.category}?',
      message: 'Every product in it is deleted too. This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    final deleted = await guarded(
      () => _catalog.deleteCategory(widget.category),
      failure: 'Could not delete the category. Please try again.',
    );
    if (deleted && mounted) Navigator.pop(context);
  }

  void _edit([Product? product]) => Get.to<void>(
    () => ProductFormView(category: widget.category, product: product),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.category),
      actions: [
        IconButton(
          tooltip: 'Delete category',
          onPressed: _delete,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      heroTag: 'add-product',
      onPressed: _edit,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Product'),
    ),
    body: StreamView<List<Product>>(
      create: () => _catalog.watchProducts(widget.category),
      builder: (products) {
        final shown = [
          for (final product in products)
            if (product.name.toLowerCase().contains(_query)) product,
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            _buildTax(),
            const SizedBox(height: 12),
            TextField(
              onChanged:
                  (text) => setState(() => _query = text.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search ${products.length} products',
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 12),
            if (shown.isEmpty)
              MessageView(
                icon: Icons.inventory_2_outlined,
                text:
                    products.isEmpty
                        ? 'Add the first product'
                        : 'No product matches',
              ),
            for (final product in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProductCard(
                  key: ValueKey(product.id),
                  product: product,
                  onTap: () => _edit(product),
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _buildTax() => Obx(() {
    final category = Get.find<ShopService>().categories.value?.firstWhereOrNull(
      (category) => category.name == widget.category,
    );
    if (category == null) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        leading: const IconTile(Icons.percent_rounded),
        title: const Text('GST for this category'),
        trailing: TaxChip(category),
        onTap: () => editTaxRate(context, category),
      ),
    );
  });
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AppImage(
                  product.imageUrl,
                  width: 56,
                  height: 56,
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
                      style: text.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      [
                        formatRupees(product.price),
                        if (product.weight.isNotEmpty) product.weight,
                      ].join(' · '),
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  Switch(
                    value: product.inStock,
                    onChanged:
                        (inStock) => guarded(
                          () => Get.find<CatalogRepository>().setInStock(
                            product,
                            inStock: inStock,
                          ),
                          failure: 'Could not update the stock.',
                        ),
                  ),
                  Text(
                    product.inStock ? 'In stock' : 'Out of stock',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
