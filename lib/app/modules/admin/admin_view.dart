import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/app_order.dart';
import 'admin_controller.dart';
import 'admin_orders_view.dart';
import 'dashboard_view.dart';
import 'inventory_view.dart';
import 'offers_view.dart';
import 'shop_settings_view.dart';

/// The shop owner's side of the app.
class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  var _tab = 0;

  void _open(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: [
        DashboardView(onSeeOrders: () => _open(1)),
        const AdminOrdersView(),
        const InventoryView(),
        const OffersView(),
        const ShopSettingsView(),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: _open,
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.space_dashboard_outlined),
          selectedIcon: Icon(Icons.space_dashboard_rounded),
          label: 'Today',
        ),
        NavigationDestination(
          icon: Obx(() {
            final waiting =
                Get.find<AdminController>()
                    .withStatus(OrderStatus.pending)
                    .length;
            return Badge.count(
              count: waiting,
              isLabelVisible: waiting > 0,
              child: const Icon(Icons.receipt_long_outlined),
            );
          }),
          label: 'Orders',
        ),
        const NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          selectedIcon: Icon(Icons.inventory_2_rounded),
          label: 'Products',
        ),
        const NavigationDestination(
          icon: Icon(Icons.local_offer_outlined),
          selectedIcon: Icon(Icons.local_offer_rounded),
          label: 'Offers',
        ),
        const NavigationDestination(
          icon: Icon(Icons.storefront_outlined),
          selectedIcon: Icon(Icons.storefront_rounded),
          label: 'Shop',
        ),
      ],
    ),
  );
}
