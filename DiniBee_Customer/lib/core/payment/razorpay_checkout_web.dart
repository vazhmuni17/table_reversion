import 'dart:async';
import 'dart:js' as js;
import 'dart:js_util' as js_util;
import 'razorpay_result.dart';
import '../../data/repositories/payment_repository.dart';

Future<RazorpayResult> openRazorpayCheckout({
  required String key,
  required String orderId,
  required double amount,
  required String description,
}) async {
  final completer = Completer<RazorpayResult>();
  if (!js.context.hasProperty('Razorpay')) {
    throw Exception('Razorpay checkout failed to load');
  }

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
    'handler': js_util.allowInterop((dynamic response) {
      final r = response as js.JsObject;
      final payment = '${r['razorpay_payment_id'] ?? ''}';
      final signature = '${r['razorpay_signature'] ?? ''}';
      if (!completer.isCompleted) {
        completer.complete(RazorpayResult(paymentId: payment, signature: signature));
      }
    }),
    'modal': js.JsObject.jsify({
      'ondismiss': js_util.allowInterop(() {
        if (!completer.isCompleted) completer.completeError(Exception('Payment cancelled by customer'));
      })
    }),
    'theme': js.JsObject.jsify({'color': '#F4B400'})
  };

  if (orderId.trim().isNotEmpty) {
    opts['order_id'] = orderId.trim();
  }

  final options = js.JsObject.jsify(opts);
  final checkout = js.JsObject(js.context['Razorpay'], [options]);
  checkout.callMethod('open');
  return completer.future;
}
