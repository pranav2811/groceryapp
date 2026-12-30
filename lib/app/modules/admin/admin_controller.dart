import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';

import '../../data/models/app_order.dart';
import '../../data/repositories/order_repository.dart';

/// Every recent order of both kinds, newest first and always up to date.
class AdminController extends GetxController {
  /// Null until loaded.
  final orders = Rxn<List<AppOrder>>();
  final failed = false.obs;

  final _latest = <OrderKind, List<AppOrder>>{};
  final _subscriptions = <StreamSubscription<List<AppOrder>>>[];

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    _cancel();
    super.onClose();
  }

  void _cancel() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  void load() {
    _cancel();
    failed.value = false;
    for (final kind in OrderKind.values) {
      _subscriptions.add(
        Get.find<OrderRepository>()
            .watchAll(kind)
            .listen(
              (latest) {
                _latest[kind] = latest;
                if (_latest.length == OrderKind.values.length) _merge();
              },
              onError: (Object e) {
                debugPrint('Loading orders failed: $e');
                failed.value = true;
              },
            ),
      );
    }
  }

  void _merge() {
    final now = DateTime.now();
    orders.value = [for (final some in _latest.values) ...some]..sort(
      // An order has no time for the moment that the server takes to set it.
      (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now),
    );
  }

  List<AppOrder> withStatus(OrderStatus status) => [
    for (final order in orders.value ?? const <AppOrder>[])
      if (order.status == status) order,
  ];

  AppOrder? find(OrderKind kind, String id) => orders.value?.firstWhereOrNull(
    (order) => order.kind == kind && order.id == id,
  );
}
