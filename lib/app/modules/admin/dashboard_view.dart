import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/constants.dart';
import '../../../utils/formatters.dart';
import '../../data/models/app_order.dart';
import '../../data/models/day_summary.dart';
import '../../services/shop_service.dart';
import 'admin_order_card.dart';
import 'admin_widgets.dart';
import 'tax_rates_view.dart';

/// The first thing the shop sees: how today goes and what needs doing.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.onSeeOrders});

  final VoidCallback onSeeOrders;

  static const _maxOrders = 5;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const _Header(),
        Expanded(
          child: OrdersLoader(
            builder: (controller) {
              final today = DaySummary.of(
                controller.orders.value!,
                DateTime.now(),
              );
              final waiting = controller.withStatus(OrderStatus.pending);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Row(
                    spacing: 12,
                    children: [
                      _Stat(
                        icon: Icons.currency_rupee_rounded,
                        value: formatRupees(today.sales),
                        label: 'Sales today',
                      ),
                      _Stat(
                        icon: Icons.receipt_long_rounded,
                        value: '${today.orders}',
                        label: 'Orders today',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    spacing: 12,
                    children: [
                      _Stat(
                        icon: Icons.inventory_rounded,
                        value:
                            '${controller.withStatus(OrderStatus.confirmed).length}',
                        label: 'To pack',
                      ),
                      _Stat(
                        icon: Icons.delivery_dining_rounded,
                        value:
                            '${controller.withStatus(OrderStatus.outForDelivery).length}',
                        label: 'On the way',
                      ),
                    ],
                  ),
                  const _TaxReminder(),
                  AdminSection(
                    waiting.isEmpty
                        ? 'New orders'
                        : 'New orders (${waiting.length})',
                    action: 'See all',
                    onAction: onSeeOrders,
                  ),
                  if (waiting.isEmpty)
                    const _AllDone()
                  else
                    for (final order in waiting.take(_maxOrders))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AdminOrderCard(
                          key: ValueKey(order.id),
                          order: order,
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.header, AppColors.headerDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(Constants.logo, width: 48),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greetingFor(now),
                        style: text.titleLarge?.copyWith(color: Colors.white),
                      ),
                      Text(
                        '${Constants.appName} · ${formatDate(now)}',
                        style: text.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconTile(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(child: Text(value, style: text.titleLarge)),
                    Text(
                      label,
                      style: text.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaxReminder extends StatelessWidget {
  const _TaxReminder();

  @override
  Widget build(BuildContext context) => Obx(() {
    final categories = Get.find<ShopService>().categories.value ?? const [];
    final missing = categories.where((c) => c.taxRate == null).length;
    if (missing == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: ListTile(
          leading: const IconTile(
            Icons.percent_rounded,
            color: AppColors.accent,
          ),
          title: Text(
            missing == 1
                ? '1 category has no GST rate'
                : '$missing categories have no GST rate',
          ),
          subtitle: const Text('Bills show no GST for them until you set it'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Get.to<void>(() => const TaxRatesView()),
        ),
      ),
    );
  });
}

class _AllDone extends StatelessWidget {
  const _AllDone();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Column(
          children: [
            Icon(Icons.task_alt_rounded, size: 40, color: theme.primaryColor),
            const SizedBox(height: 10),
            Text('All caught up', style: theme.textTheme.titleMedium),
            Text(
              'New orders appear here by themselves.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
