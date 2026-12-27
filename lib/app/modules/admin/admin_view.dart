import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/launcher.dart';
import '../../components/feedback.dart';
import '../../data/models/app_order.dart';
import '../../data/repositories/order_repository.dart';
import '../orders/order_card.dart';
import '../orders/order_tabs.dart';
import '../profile/profile_view.dart';
import 'csv_import_view.dart';
import 'inventory_view.dart';
import 'list_text_view.dart';
import 'offers_view.dart';
import 'order_slip.dart';

/// The shop owner's side of the app.
class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: const [
        _AdminOrdersView(),
        InventoryView(),
        OffersView(),
        _MoreView(),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (tab) => setState(() => _tab = tab),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          label: 'Orders',
        ),
        NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          label: 'Products',
        ),
        NavigationDestination(
          icon: Icon(Icons.local_offer_outlined),
          label: 'Offers',
        ),
        NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
      ],
    ),
  );
}

class _AdminOrdersView extends StatelessWidget {
  const _AdminOrdersView();

  Future<void> _move(AppOrder order, OrderStatus status) async {
    if (status == OrderStatus.rejected) {
      final confirmed = await confirm(
        title: 'Reject this order?',
        message:
            order.isPaid
                ? 'It is already paid. Refund it in the Razorpay dashboard.'
                : 'The customer will see it as rejected.',
        action: 'Reject',
      );
      if (!confirmed) return;
    }
    await guarded(
      () => Get.find<OrderRepository>().updateStatus(order, status),
      failure: 'Could not update the order. Please try again.',
    );
  }

  static String _label(OrderStatus status) => switch (status) {
    OrderStatus.confirmed => 'Confirm',
    OrderStatus.outForDelivery => 'Send out',
    OrderStatus.delivered => 'Mark delivered',
    OrderStatus.rejected => 'Reject',
    _ => status.label,
  };

  @override
  Widget build(BuildContext context) => OrderTabs(
    title: 'Orders',
    watch: Get.find<OrderRepository>().watchAll,
    itemBuilder:
        (order) => OrderCard(
          key: ValueKey(order.id),
          order: order,
          showCustomer: true,
          actions: [
            if (order.kind == OrderKind.photo)
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: () => Get.to<void>(() => ListTextView(order: order)),
                icon: const Icon(Icons.document_scanner_outlined, size: 18),
                label: Text(order.listText == null ? 'Read list' : 'Edit list'),
              ),
            OutlinedButton.icon(
              onPressed: () => printOrder(order),
              icon: const Icon(Icons.print_outlined, size: 18),
              label: const Text('Print'),
            ),
            if (order.address case final address?
                when order.status.nextForAdmin.isNotEmpty) ...[
              OutlinedButton.icon(
                onPressed: () => openDirections(address),
                icon: Icon(
                  address.pin == null
                      ? Icons.directions_outlined
                      : Icons.where_to_vote_rounded,
                  size: 18,
                ),
                label: const Text('Navigate'),
              ),
              OutlinedButton.icon(
                onPressed: () => callCustomer(address),
                icon: const Icon(Icons.call_outlined, size: 18),
                label: const Text('Call'),
              ),
            ],
            for (final next in order.status.nextForAdmin)
              if (next == OrderStatus.rejected)
                OutlinedButton(
                  onPressed: () => _move(order, next),
                  child: Text(_label(next)),
                )
              else
                FilledButton.tonal(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () => _move(order, next),
                  child: Text(_label(next)),
                ),
          ],
        ),
  );
}

class _MoreView extends StatelessWidget {
  const _MoreView();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('More')),
    body: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      children: [
        ListTile(
          leading: const Icon(Icons.upload_file_outlined),
          title: const Text('Import products from CSV'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.to<void>(() => const CsvImportView()),
        ),
        const DarkModeTile(),
        const SignOutTile(),
      ],
    ),
  );
}
