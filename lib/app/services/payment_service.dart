import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../utils/constants.dart';
import '../data/models/app_order.dart';
import '../data/models/app_user.dart';
import '../data/repositories/order_repository.dart';

/// The customer backed out, or the payment failed. No money was taken.
class PaymentCancelled implements Exception {}

/// The customer paid, but the server could not be told. Razorpay tells it too,
/// so the order is marked as paid a little later.
class PaymentUnconfirmed implements Exception {}

class PaymentService {
  PaymentService(this._orders);

  final OrderRepository _orders;

  /// Collects the payment for an order and has the server verify it. Throws
  /// [PaymentCancelled] or [PaymentUnconfirmed]. The order stays open until it
  /// is paid, so this can be repeated.
  Future<void> pay(OrderKind kind, String orderId, AppUser user) async {
    final request = await _orders.createPayment(kind, orderId);
    if (request == null) return;
    final payment = await _openCheckout(request, user);
    try {
      await _orders.confirmPayment(
        razorpayOrderId: request.razorpayOrderId,
        paymentId: payment.paymentId!,
        signature: payment.signature!,
      );
    } catch (e) {
      debugPrint('Could not confirm the payment: $e');
      throw PaymentUnconfirmed();
    }
  }

  Future<PaymentSuccessResponse> _openCheckout(
    PaymentRequest request,
    AppUser user,
  ) async {
    final result = Completer<PaymentSuccessResponse>();
    final razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
      PaymentSuccessResponse response,
    ) {
      if (!result.isCompleted) result.complete(response);
    });
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse _) {
      if (!result.isCompleted) result.completeError(PaymentCancelled());
    });
    razorpay.open({
      'key': request.keyId,
      'order_id': request.razorpayOrderId,
      'amount': request.amountInPaise,
      'currency': 'INR',
      'name': Constants.appName,
      'prefill': {
        'contact': '${Constants.countryCode}${user.phone}',
        'email': user.email,
        'method': 'upi',
      },
    });
    try {
      return await result.future;
    } finally {
      razorpay.clear();
    }
  }
}
