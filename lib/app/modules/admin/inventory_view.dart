import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/catalog_csv.dart';
import '../../components/feedback.dart';
import '../../components/message_view.dart';
import '../../data/models/category.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../services/shop_service.dart';
import 'category_products_view.dart';
import 'tax_rates_view.dart';

/// The categories, each opening its products.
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
    body: Obx(() {
      final categories = Get.find<ShopService>().categories.value;
      if (categories == null) return const LoadingView();
      if (categories.isEmpty) {
        return const MessageView(
          icon: Icons.category_outlined,
          text: 'Add a category to get started',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _CategoryCard(categories[i], index: i),
      );
    }),
  );
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard(this.category, {required this.index});

  final Category category;
  final int index;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        leading: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.tint(index),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            category.name.characters.first.toUpperCase(),
            style: text.titleLarge?.copyWith(color: AppColors.onTint),
          ),
        ),
        title: Text(category.name, style: text.titleSmall),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TaxChip(category),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
        onTap:
            () => Get.to<void>(
              () => CategoryProductsView(category: category.name),
            ),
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
