import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/catalog_csv.dart';
import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/feedback.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../data/models/product.dart';
import '../../data/repositories/catalog_repository.dart';
import 'product_form_view.dart';

/// Categories, each expanding to its products.
class InventoryView extends StatelessWidget {
  const InventoryView({super.key});

  Future<void> _addCategory(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CategoryNameDialog(),
    );
    if (name == null) return;
    await guarded(
      () => Get.find<CatalogRepository>().addCategory(name),
      failure: 'Could not add the category. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Products')),
    floatingActionButton: FloatingActionButton.extended(
      heroTag: 'add-category',
      onPressed: () => _addCategory(context),
      icon: const Icon(Icons.add),
      label: const Text('Category'),
    ),
    body: StreamView<List<String>>(
      create: Get.find<CatalogRepository>().watchCategoryNames,
      builder:
          (categories) =>
              categories.isEmpty
                  ? const MessageView(
                    icon: Icons.category_outlined,
                    text: 'Add a category to get started',
                  )
                  : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder:
                        (_, i) => _CategoryTile(
                          key: ValueKey(categories[i]),
                          category: categories[i],
                        ),
                  ),
    ),
  );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({super.key, required this.category});

  final String category;

  Future<void> _delete() async {
    final confirmed = await confirm(
      title: 'Delete $category?',
      message: 'Every product in it is deleted too. This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    await guarded(
      () => Get.find<CatalogRepository>().deleteCategory(category),
      failure: 'Could not delete the category. Please try again.',
    );
  }

  void _edit([Product? product]) =>
      Get.to<void>(() => ProductFormView(category: category, product: product));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        title: Text(category, style: text.titleMedium),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: _edit,
                icon: const Icon(Icons.add),
                label: const Text('Add product'),
              ),
              TextButton.icon(
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete category'),
              ),
            ],
          ),
          StreamView<List<Product>>(
            create: () => Get.find<CatalogRepository>().watchProducts(category),
            builder:
                (products) => ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: products.length,
                  itemBuilder: (_, i) {
                    final product = products[i];
                    return ListTile(
                      leading: AppImage(
                        product.imageUrl,
                        width: 48,
                        height: 48,
                      ),
                      title: Text(product.name),
                      subtitle: Text(
                        '${formatRupees(product.price)} · '
                        '${product.inStock ? 'In stock' : 'Out of stock'}',
                      ),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => _edit(product),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}

class _CategoryNameDialog extends StatefulWidget {
  const _CategoryNameDialog();

  @override
  State<_CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<_CategoryNameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (CatalogCsv.categoryId(_name.text).isEmpty) return;
    Navigator.pop(context, _name.text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New category'),
    content: TextField(
      controller: _name,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(labelText: 'Name'),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Not now'),
      ),
      TextButton(onPressed: _submit, child: const Text('Add')),
    ],
  );
}
