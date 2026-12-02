import 'dart:async';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'razorpay_result.dart';
import '../../data/repositories/payment_repository.dart';

Future<RazorpayResult> openRazorpayCheckout({
  required String key,
  required String orderId,
  required double amount,
  required String description,
}) async {
  final completer = Completer<RazorpayResult>();
  final razorpay = Razorpay();
  void success(PaymentSuccessResponse r) {
    if (!completer.isCompleted) completer.complete(RazorpayResult(paymentId: r.paymentId ?? '', signature: r.signature ?? ''));
    razorpay.clear();
  }
  void error(PaymentFailureResponse r) {
    if (!completer.isCompleted) completer.completeError(Exception(r.message ?? 'Razorpay payment failed'));
    razorpay.clear();
  }
  void wallet(ExternalWalletResponse r) {}

  razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, success);
  razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, error);
  razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, wallet);

  String effectiveKey = key.trim();
  if (effectiveKey.isEmpty || effectiveKey.startsWith('rzp_test_')) {
    final cached = PaymentRepository.cachedLiveKey?.trim() ?? '';
    if (cached.isNotEmpty && !cached.startsWith('rzp_test_')) {
      effectiveKey = cached;
    } else {
      const envKey = String.fromEnvironment('RAZORPAY_KEY_ID');
      if (envKey.isNotEmpty && !envKey.startsWith('rzp_test_')) {
        effectiveKey = envKey.trim();
      }
    }
  }
  if (effectiveKey.isEmpty) {
    effectiveKey = 'rzp_test_1DP5mmOlF5G5ag';
  }
  final Map<String, dynamic> opts = {
    'key': effectiveKey,
    'amount': (amount * 100).round(),
    'currency': 'INR',
    'name': 'DiniBee',
    'description': description,
    'retry': {'enabled': true, 'max_count': 2},
    'theme': {'color': '#F4B400'},
  };
  if (orderId.trim().isNotEmpty) {
    opts['order_id'] = orderId.trim();
  }

  razorpay.open(opts);
  return completer.future;
}
