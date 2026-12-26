import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/cart_bar.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../components/product_card.dart';
import '../../data/models/product.dart';
import '../../data/repositories/catalog_repository.dart';

enum _Sort {
  name('A to Z'),
  priceUp('Price: low to high'),
  priceDown('Price: high to low'),
  discount('Biggest discount');

  const _Sort(this.label);
  final String label;

  int compare(Product a, Product b) => switch (this) {
    name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    priceUp => a.price.compareTo(b.price),
    priceDown => b.price.compareTo(a.price),
    discount => b.discountPercent.compareTo(a.discountPercent),
  };
}

/// Everything in one category, with a filter box and sorting.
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
  var _sort = _Sort.name;

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  /// Products that cannot be bought come last, however the rest is sorted.
  List<Product> _arrange(List<Product> products) => [
    for (final p in products)
      if (p.name.toLowerCase().contains(_filter)) p,
  ]..sort((a, b) {
    if (a.canBuy != b.canBuy) return a.canBuy ? -1 : 1;
    return _sort.compare(a, b);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.category)),
    bottomNavigationBar: const CartBar(),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: TextField(
            onChanged:
                (value) => setState(() => _filter = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search in ${widget.category}',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(
            children: [
              for (final sort in _Sort.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(sort.label),
                    showCheckmark: false,
                    selected: sort == _sort,
                    onSelected: (_) => setState(() => _sort = sort),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LoaderView(
            // Neither is reactive state, so rebuild when one changes.
            key: ValueKey((_filter, _sort)),
            loader: _loader,
            loading: const ProductGridSkeleton(padding: EdgeInsets.all(16)),
            builder: (products) {
              final shown = _arrange(products);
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
