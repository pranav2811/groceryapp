import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/formatters.dart';
import '../../data/models/bill.dart';
import '../../services/shop_service.dart';
import '../profile/profile_view.dart';
import 'admin_widgets.dart';
import 'csv_import_view.dart';
import 'delivery_settings_view.dart';
import 'tax_rates_view.dart';

/// Fees, taxes and everything else that is set once in a while.
class ShopSettingsView extends StatelessWidget {
  const ShopSettingsView({super.key});

  static String _describe(DeliveryRule rule) {
    if (rule.fee == 0) return 'Always free';
    final freeFrom = rule.freeFrom;
    return freeFrom == null
        ? '${formatRupees(rule.fee)} per order'
        : '${formatRupees(rule.fee)}, free from ${formatRupees(freeFrom)}';
  }

  @override
  Widget build(BuildContext context) {
    final shop = Get.find<ShopService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Shop settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const AdminSection('Billing'),
          Card(
            child: Column(
              children: [
                Obx(() {
                  final rule = shop.delivery.value;
                  return ListTile(
                    leading: const IconTile(Icons.delivery_dining_rounded),
                    title: const Text('Delivery fee'),
                    subtitle: Text(rule == null ? 'Loading…' : _describe(rule)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap:
                        rule == null
                            ? null
                            : () => Get.to<void>(
                              () => DeliverySettingsView(rule: rule),
                            ),
                  );
                }),
                const Divider(height: 1),
                ListTile(
                  leading: const IconTile(Icons.percent_rounded),
                  title: const Text('GST rates'),
                  subtitle: const Text('Set for each category'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Get.to<void>(() => const TaxRatesView()),
                ),
              ],
            ),
          ),
          const AdminSection('Catalogue'),
          Card(
            child: ListTile(
              leading: const IconTile(Icons.upload_file_rounded),
              title: const Text('Import from CSV'),
              subtitle: const Text('Add or update many products at once'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Get.to<void>(() => const CsvImportView()),
            ),
          ),
          const AdminSection('This phone'),
          const Card(
            child: Column(
              children: [DarkModeTile(), Divider(height: 1), SignOutTile()],
            ),
          ),
        ],
      ),
    );
  }
}
