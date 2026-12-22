import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../utils/constants.dart';
import '../data/models/app_user.dart';
import '../data/repositories/order_repository.dart';

class PaymentCancelled implements Exception {}

class PaymentService {
  PaymentService(this._orders);

  final OrderRepository _orders;

  /// Collects the payment for an order and has the server verify it. Throws
  /// [PaymentCancelled] when the customer backs out or the payment fails; the
  /// order then stays open and can be paid later.
  Future<void> pay(String orderId, AppUser user) async {
    final request = await _orders.createPayment(orderId);
    final payment = await _openCheckout(request, user);
    await _orders.confirmPayment(
      orderId: orderId,
      paymentId: payment.paymentId!,
      signature: payment.signature!,
    );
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
