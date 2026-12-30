import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/bill.dart';

/// Settings that apply to the whole shop.
class ShopRepository {
  final _settings = FirebaseFirestore.instance.doc('settings/shop');

  Stream<DeliveryRule> watchDelivery() => _settings.snapshots().map(
    (snapshot) => DeliveryRule.fromMap(snapshot.data()),
  );

  Future<void> saveDelivery(DeliveryRule rule) => _settings.set(rule.toMap());
}
