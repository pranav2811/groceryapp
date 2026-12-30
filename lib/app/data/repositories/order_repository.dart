import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../../utils/constants.dart';
import '../models/app_order.dart';
import '../models/app_user.dart';
import '../models/bill.dart';
import '../models/cart.dart';
import '../models/delivery_address.dart';
import 'catalog_repository.dart';

/// What the Razorpay checkout needs to collect a payment.
class PaymentRequest {
  const PaymentRequest({
    required this.keyId,
    required this.razorpayOrderId,
    required this.amountInPaise,
  });

  final String keyId;
  final String razorpayOrderId;
  final int amountInPaise;
}

class OrderRepository {
  final _db = FirebaseFirestore.instance;
  final _functions = FirebaseFunctions.instanceFor(
    region: Constants.functionsRegion,
  );

  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, dynamic> data,
  ) async {
    final result = await _functions.httpsCallable(name).call<Object?>(data);
    return Map<String, dynamic>.from(result.data! as Map);
  }

  List<AppOrder> _toOrders(
    OrderKind kind,
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs)
      AppOrder.fromMap(
        kind,
        doc.id,
        doc.data(),
        createdAt: switch (doc.data()['createdAt']) {
          final Timestamp t => t.toDate(),
          _ => null,
        },
      ),
  ];

  Stream<List<AppOrder>> watchMine(OrderKind kind, String uid) => _db
      .collection(kind.collection)
      .where('userId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => _toOrders(kind, s));

  Stream<List<AppOrder>> watchAll(OrderKind kind) => _db
      .collection(kind.collection)
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => _toOrders(kind, s));

  String newOrderId() => _db.collection(OrderKind.cart.collection).doc().id;

  /// Places the order on the server, which works out the bill itself. Fails
  /// with `failed-precondition` if it differs from [expectedTotal].
  /// Repeating a call with the same [orderId] never creates a second order.
  Future<void> placeCartOrder({
    required String orderId,
    required Cart cart,
    required double expectedTotal,
    required DeliveryAddress address,
    required PaymentMethod method,
  }) async {
    await _call('placeOrder', {
      'orderId': orderId,
      'items': [
        for (final item in cart.items)
          {
            'category': item.product.category,
            'productId': item.product.id,
            'quantity': item.quantity,
          },
      ],
      'expectedTotal': expectedTotal,
      'address': address.toMap(),
      'paymentMethod': method.name,
    });
  }

  /// Null when the order turns out to be paid already.
  Future<PaymentRequest?> createPayment(OrderKind kind, String orderId) async {
    final result = await _call('createPayment', {
      'kind': kind.name,
      'orderId': orderId,
    });
    if (result['paid'] == true) return null;
    return PaymentRequest(
      keyId: result['keyId'] as String,
      razorpayOrderId: result['razorpayOrderId'] as String,
      amountInPaise: (result['amount'] as num).toInt(),
    );
  }

  Future<void> confirmPayment({
    required String razorpayOrderId,
    required String paymentId,
    required String signature,
  }) => _call('confirmPayment', {
    'razorpayOrderId': razorpayOrderId,
    'paymentId': paymentId,
    'signature': signature,
  });

  Future<void> placePhotoOrder({
    required AppUser user,
    required File photo,
    required DeliveryAddress address,
  }) async {
    final imageUrl = await uploadImage(photo, 'photo_orders/${user.uid}');
    await _db.collection(OrderKind.photo.collection).add({
      'userId': user.uid,
      'userName': user.name,
      'address': address.toMap(),
      'imageUrl': imageUrl,
      'paymentMethod': PaymentMethod.cod.name,
      'paymentStatus': 'pending',
      'status': OrderStatus.pending.value,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Has the server read the photographed list and save the text.
  Future<String> readList(AppOrder order) async {
    final result = await _call('readList', {'orderId': order.id});
    return result['text'] as String;
  }

  /// A null [bill] removes the one saved before. The bill of a paid order
  /// stays as it is.
  Future<void> saveList(AppOrder order, String text, {Bill? bill}) =>
      _update(order, {
        'listText': text,
        if (!order.isPaid) ...{
          'total': bill?.total ?? FieldValue.delete(),
          'deliveryFee': bill?.deliveryFee ?? FieldValue.delete(),
        },
      });

  Future<void> cancel(AppOrder order) =>
      _update(order, {'status': OrderStatus.cancelled.value});

  Future<void> updateStatus(AppOrder order, OrderStatus status) =>
      _update(order, {
        'status': status.value,
        // Cash is collected at the door.
        if (status == OrderStatus.delivered) 'paymentStatus': 'paid',
      });

  Future<void> _update(AppOrder order, Map<String, dynamic> data) => _db
      .collection(order.kind.collection)
      .doc(order.id)
      .update({...data, 'updatedAt': FieldValue.serverTimestamp()});
}
