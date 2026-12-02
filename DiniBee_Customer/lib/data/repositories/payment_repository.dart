import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api_client.dart';

class PaymentIntent {
  const PaymentIntent({required this.id, required this.amount, required this.status, required this.gateway, this.gatewayOrderId='', this.publicKey=''});
  final String id, status, gateway, gatewayOrderId, publicKey;
  final double amount;
}
class PaymentRepository {
  static String? cachedLiveKey;
  final Dio _dio=ApiClient().dio;
  Map _data(Response r) => r.data is Map && r.data['data'] is Map ? r.data['data'] as Map : <String,dynamic>{};
  PaymentIntent _map(Map d)=>PaymentIntent(id:'${d['id']??''}',amount:(d['amount'] is num?(d['amount'] as num).toDouble():double.tryParse('${d['amount']}')??0),status:'${d['status']??''}',gateway:'${d['gateway']??''}',gatewayOrderId:'${d['gatewayOrderId']??d['checkout']?['paymentSessionId']??''}',publicKey:'${d['publicKey']??d['checkout']?['apiKey']??''}');

  Future<String?> resolveLiveRazorpayKey() async {
    if (cachedLiveKey != null && cachedLiveKey!.isNotEmpty && !cachedLiveKey!.startsWith('rzp_test_')) {
      return cachedLiveKey;
    }
    const envKey = String.fromEnvironment('RAZORPAY_KEY_ID');
    if (envKey.isNotEmpty && !envKey.startsWith('rzp_test_')) {
      cachedLiveKey = envKey;
      return envKey;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('dinibee_razorpay_live_key')?.trim() ?? '';
      if (saved.isNotEmpty && !saved.startsWith('rzp_test_')) {
        cachedLiveKey = saved;
        return saved;
      }
    } catch (_) {}

    // 1. Try to read from existing customer payments on the live backend
    try {
      final r = await _dio.get('/customer/payments', queryParameters: {'page': 0, 'size': 50});
      final data = r.data is Map ? r.data['data'] : null;
      final content = data is Map ? data['content'] : (data is List ? data : null);
      if (content is List) {
        for (final item in content) {
          if (item is Map) {
            final key = '${item['publicKey'] ?? item['checkout']?['apiKey'] ?? ''}'.trim();
            if (key.isNotEmpty && !key.startsWith('rzp_test_')) {
              cachedLiveKey = key;
              _saveKey(key);
              return key;
            } else if (key.isNotEmpty && (cachedLiveKey == null || cachedLiveKey!.isEmpty)) {
              cachedLiveKey = key;
            }
          }
        }
      }
    } catch (_) {}

    // 2. Try to fetch from membership checkout initialization (which returns gateway.publicKey())
    try {
      final plansRes = await _dio.get('/membership-plans');
      final plansData = plansRes.data is Map ? plansRes.data['data'] : null;
      final plans = plansData is List ? plansData : null;
      if (plans != null && plans.isNotEmpty) {
        final planId = plans.first['id']?.toString();
        if (planId != null && planId.isNotEmpty) {
          final checkoutRes = await _dio.post('/customer/membership-subscriptions', data: {'planId': planId});
          final checkoutData = checkoutRes.data is Map ? checkoutRes.data['data'] : null;
          final key = '${checkoutData?['publicKey'] ?? checkoutData?['checkout']?['apiKey'] ?? ''}'.trim();
          if (key.isNotEmpty && !key.startsWith('rzp_test_')) {
            cachedLiveKey = key;
            _saveKey(key);
            return key;
          } else if (key.isNotEmpty && (cachedLiveKey == null || cachedLiveKey!.isEmpty)) {
            cachedLiveKey = key;
          }
        }
      }
    } catch (_) {}

    if (cachedLiveKey != null && cachedLiveKey!.isNotEmpty) {
      return cachedLiveKey;
    }
    return envKey.isNotEmpty ? envKey : null;
  }

  void _saveKey(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('dinibee_razorpay_live_key', key);
    } catch (_) {}
  }
  Future<PaymentIntent> createTakeaway({required String orderId,required bool cash,String? couponCode}) async {final r=await _dio.post('/customer/payments/create-order',options:Options(headers:{'Idempotency-Key':'pay-${DateTime.now().microsecondsSinceEpoch}'}),data:{'referenceType':'TAKEAWAY','referenceId':orderId,'gateway':cash?'CASH':'RAZORPAY',if(couponCode!=null&&couponCode.isNotEmpty)'couponCode':couponCode});return _map(_data(r));}
  Future<PaymentIntent> createDiniTicket({required String ticketId,bool cash=false,String? couponCode}) async {
    try {
      final r=await _dio.post('/customer/payments/create-order',options:Options(headers:{'Idempotency-Key':'pay-dt-${DateTime.now().microsecondsSinceEpoch}'}),data:{'referenceType':'DINITICKET','referenceId':ticketId,'gateway':cash?'CASH':'RAZORPAY',if(couponCode!=null&&couponCode.isNotEmpty)'couponCode':couponCode});
      return _map(_data(r));
    } on DioException catch (e) {
      if (e.response?.statusCode != 409) rethrow;
      final existing = await existingDiniTicketPayment(ticketId, cash: cash);
      if (existing != null) return existing;
      rethrow;
    }
  }

  Future<PaymentIntent?> existingDiniTicketPayment(String ticketId,{required bool cash}) async {
    var page=0;
    const size=100;
    while(page<1000){
      final r=await _dio.get('/customer/payments',queryParameters:{'page':page,'size':size});
      final data=r.data is Map?r.data['data']:null;
      final content=data is Map?data['content']:null;
      if(content is! List||content.isEmpty)return null;
      for(final raw in content){
        if(raw is! Map)continue;
        final refType='${raw['referenceType']??''}'.toUpperCase();
        final refId='${raw['referenceId']??''}';
        final gateway='${raw['gateway']??''}'.toUpperCase();
        final status='${raw['status']??''}'.toUpperCase();
        final expectedGateway=cash?'CASH':'RAZORPAY';
        if(refType=='DINITICKET'&&refId==ticketId&&gateway==expectedGateway&&{'CREATED','PENDING','SUCCESS','PARTIALLY_REFUNDED','REFUNDED'}.contains(status)){
          return _map(raw);
        }
      }
      final last=data['last']==true;
      final totalPages=data['totalPages'] is num?(data['totalPages'] as num).toInt():0;
      if(last||(totalPages>0&&page+1>=totalPages)||content.length<size)return null;
      page++;
    }
    return null;
  }
  Future<PaymentIntent> createReservation({required String reservationId,bool cash=false,String? couponCode}) async {final r=await _dio.post('/customer/payments/create-order',options:Options(headers:{'Idempotency-Key':'pay-res-${DateTime.now().microsecondsSinceEpoch}'}),data:{'referenceType':'RESERVATION','referenceId':reservationId,'gateway':cash?'CASH':'RAZORPAY',if(couponCode!=null&&couponCode.isNotEmpty)'couponCode':couponCode});return _map(_data(r));}
  Future<PaymentIntent> verify({required String paymentId,required String gatewayPaymentId,required String signature}) async {final r=await _dio.post('/customer/payments/verify',data:{'paymentId':paymentId,'gatewayPaymentId':gatewayPaymentId,'signature':signature});return _map(_data(r));}
  Future<List<Map<String,dynamic>>> methods(String restaurantId) async {final r=await _dio.get('/customer/payment-methods/options',queryParameters:{'restaurantId':restaurantId});final d=r.data is Map?r.data['data']:null;return d is List?d.whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList():[];}
}
