import 'package:flutter/material.dart';

import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../data/models/app_order.dart';

/// Cart orders and photo orders side by side.
class OrderTabs extends StatelessWidget {
  const OrderTabs({
    super.key,
    required this.title,
    required this.watch,
    required this.itemBuilder,
  });

  final String title;
  final Stream<List<AppOrder>> Function(OrderKind kind) watch;
  final Widget Function(AppOrder order) itemBuilder;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: Text(title),
        bottom: const TabBar(
          tabs: [Tab(text: 'Cart orders'), Tab(text: 'Photo orders')],
        ),
      ),
      body: TabBarView(
        children: [
          for (final kind in [OrderKind.cart, OrderKind.photo])
            StreamView<List<AppOrder>>(
              create: () => watch(kind),
              builder:
                  (orders) =>
                      orders.isEmpty
                          ? const MessageView(
                            icon: Icons.receipt_long_outlined,
                            text: 'No orders yet',
                          )
                          : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: orders.length,
                            separatorBuilder:
                                (_, _) => const SizedBox(height: 12),
                            itemBuilder: (_, i) => itemBuilder(orders[i]),
                          ),
            ),
        ],
      ),
    ),
  );
}
