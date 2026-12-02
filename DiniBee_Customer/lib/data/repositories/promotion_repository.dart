import 'package:dio/dio.dart';
import '../../core/api_client.dart';

class CouponQuote {
  const CouponQuote({required this.code, required this.discount, required this.finalAmount});
  final String code;
  final double discount;
  final double finalAmount;
}

class PromotionRepository {
  final Dio _dio = ApiClient().dio;
  Future<CouponQuote> validateTakeaway({required String restaurantId, required String code, required double amount}) async {
    final r = await _dio.post('/customer/coupons/validate', data: {
      'restaurantId': restaurantId,
      'code': code.trim().toUpperCase(),
      'amount': amount,
      'serviceType': 'TAKEAWAY',
    });
    final d = r.data is Map ? (r.data['data'] ?? r.data) : null;
    if (d is! Map) throw StateError('Invalid coupon response');
    num n(dynamic v) => v is num ? v : num.tryParse('${v ?? 0}') ?? 0;
    return CouponQuote(code: '${d['code'] ?? code}', discount: n(d['discount']).toDouble(), finalAmount: n(d['finalAmount']).toDouble());
  }
}
