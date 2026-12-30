import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/message_view.dart';
import 'admin_controller.dart';

/// A small heading above a group of cards.
class AdminSection extends StatelessWidget {
  const AdminSection(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (action case final action?)
          TextButton(onPressed: onAction, child: Text(action)),
      ],
    ),
  );
}

/// An icon on a tinted square.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? Theme.of(context).primaryColor;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 22, color: color),
    );
  }
}

/// Shows [builder] once the orders are there.
class OrdersLoader extends StatelessWidget {
  const OrdersLoader({super.key, required this.builder});

  final Widget Function(AdminController controller) builder;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();
    return Obx(() {
      if (controller.orders.value != null) return builder(controller);
      return controller.failed.value
          ? MessageView.error(onRetry: controller.load)
          : const LoadingView();
    });
  }
}
