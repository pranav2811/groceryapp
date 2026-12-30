import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../components/feedback.dart';
import '../../components/message_view.dart';
import '../../data/models/category.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../services/shop_service.dart';

String taxLabel(double? rate) =>
    rate == null ? 'Set GST' : 'GST ${formatRate(rate)}%';

String formatRate(double rate) =>
    rate == rate.roundToDouble() ? '${rate.round()}' : '$rate';

/// The GST rate of every category.
class TaxRatesView extends StatelessWidget {
  const TaxRatesView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('GST rates')),
    body: Obx(() {
      final categories = Get.find<ShopService>().categories.value;
      if (categories == null) return const LoadingView();
      if (categories.isEmpty) {
        return const MessageView(
          icon: Icons.percent_rounded,
          text: 'Add a category under Products first',
        );
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Your prices already include GST. The rate only decides how much '
            'of the price the bill shows as CGST and SGST.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                for (final (i, category) in categories.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    title: Text(category.name),
                    trailing: TaxChip(category),
                    onTap: () => editTaxRate(context, category),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }),
  );
}

/// Shows the rate of a category, standing out while there is none.
class TaxChip extends StatelessWidget {
  const TaxChip(this.category, {super.key});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        category.taxRate == null ? AppColors.accent : theme.primaryColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        taxLabel(category.taxRate),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Lets the shop pick the GST rate of [category].
Future<void> editTaxRate(BuildContext context, Category category) async {
  final rate = await showModalBottomSheet<double>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _TaxRateSheet(category),
  );
  if (rate == null) return;
  await guarded(
    () => Get.find<CatalogRepository>().setTaxRate(category.name, rate),
    failure: 'Could not save the GST rate. Please try again.',
  );
}

class _TaxRateSheet extends StatelessWidget {
  const _TaxRateSheet(this.category);

  final Category category;

  /// The GST slabs in India since September 2025.
  static const _rates = [0.0, 5.0, 18.0, 40.0];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text('GST for ${category.name}', style: text.titleLarge),
        ),
        const SizedBox(height: 8),
        for (final rate in _rates)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: Text('${formatRate(rate)}%'),
            subtitle:
                rate == 0
                    ? const Text('No GST')
                    : Text(
                      'CGST ${formatRate(rate / 2)}% + '
                      'SGST ${formatRate(rate / 2)}%',
                    ),
            trailing:
                category.taxRate == rate
                    ? Icon(
                      Icons.check_circle_rounded,
                      color: Theme.of(context).primaryColor,
                    )
                    : null,
            onTap: () => Navigator.pop(context, rate),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
