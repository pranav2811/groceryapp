import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../components/product_card.dart';
import '../../data/models/product.dart';
import '../../data/repositories/catalog_repository.dart';

/// Everything in one category, with a filter box.
class ProductsView extends StatefulWidget {
  const ProductsView({super.key, required this.category});

  final String category;

  @override
  State<ProductsView> createState() => _ProductsViewState();
}

class _ProductsViewState extends State<ProductsView> {
  late final _loader = Loader<List<Product>>(
    () => Get.find<CatalogRepository>().products(widget.category),
  );
  var _filter = '';

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.category)),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: TextField(
            onChanged:
                (value) => setState(() => _filter = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search in ${widget.category}',
              prefixIcon: const Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: LoaderView(
            // The filter is not reactive state, so rebuild when it changes.
            key: ValueKey(_filter),
            loader: _loader,
            builder: (products) {
              final shown = [
                for (final p in products)
                  if (p.name.toLowerCase().contains(_filter)) p,
              ];
              if (shown.isEmpty) {
                return const MessageView(
                  icon: Icons.shopping_basket_outlined,
                  text: 'No products found',
                );
              }
              return RefreshIndicator(
                onRefresh: _loader.load,
                child: ProductGrid(products: shown),
              );
            },
          ),
        ),
      ],
    ),
  );
}
