import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';

class TakeawayOrderSummary {
  final String id;
  final String foodOrderId;
  final String orderNumber;
  final String restaurantName;
  final String status;
  final String pickupTime;
  final double totalAmount;
  final int itemCount;
  final String restaurantId;
  final String paymentStatus;

  const TakeawayOrderSummary({
    required this.id,
    this.foodOrderId = '',
    required this.orderNumber,
    required this.restaurantName,
    required this.status,
    required this.pickupTime,
    required this.totalAmount,
    required this.itemCount,
    required this.restaurantId,
    required this.paymentStatus,
  });
}

class TakeawayRepository {
  final Dio _dio = ApiClient().dio;

  TakeawayOrderSummary _map(dynamic json) {
    final orderObj = json is Map && json['order'] is Map ? json['order'] as Map : null;
    final itemsList = orderObj?['items'] is List ? orderObj!['items'] as List : const [];
    final totalNum = orderObj?['total'] ?? 0;
    return TakeawayOrderSummary(
      id: json['id']?.toString() ?? '',
      foodOrderId: orderObj?['id']?.toString() ?? '',
      orderNumber: json['orderNumber']?.toString() ?? '',
      restaurantName: orderObj?['restaurantName']?.toString() ?? json['restaurantName']?.toString() ?? '',
      status: json['status']?.toString() ?? '', pickupTime: json['pickupTime']?.toString() ?? '',
      totalAmount: totalNum is num ? totalNum.toDouble() : 0.0, itemCount: itemsList.length,
      restaurantId: orderObj?['restaurantId']?.toString() ?? '', paymentStatus: json['paymentStatus']?.toString() ?? '',
    );
  }

  Future<TakeawayOrderSummary> create({required String restaurantId, required List<Map<String,dynamic>> items, String specialInstructions = '', String? pickupTime}) async {
    final pickup = (pickupTime != null && pickupTime.trim().isNotEmpty)
        ? pickupTime.trim()
        : DateTime.now().add(const Duration(minutes: 30)).toUtc().toIso8601String();
    final timestamp = DateTime.tryParse(pickup);
    if (timestamp == null) {
      throw StateError('Choose a valid pickup time before placing the order.');
    }
    if (timestamp.toUtc().isBefore(DateTime.now().toUtc())) {
      throw StateError('Pickup time has passed. Choose a future pickup slot.');
    }
    try {
      final response = await _dio.post('/customer/takeaway/orders', data: {
        'restaurantId': restaurantId,
        'pickupTime': timestamp.toUtc().toIso8601String(),
        'onTheWay': false,
        'items': items, 'specialInstructions': specialInstructions,
      }, options: Options(headers: {'Idempotency-Key': 'takeaway-${DateTime.now().microsecondsSinceEpoch}'}));
      return _map(response.data['data']);
    } on DioException catch (error) {
      final body = error.response?.data;
      final raw = body is Map ? body['message'] ?? (body['error'] is Map ? body['error']['message'] : null) : null;
      final message = raw?.toString() ?? '';
      if (message.isNotEmpty && message != 'Request validation failed') {
        throw StateError(message);
      }
      if (error.response?.statusCode == 400 || error.response?.statusCode == 422) {
        throw StateError('Order rejected: check pickup opening hours, preparation time, and restaurant minimum order amount.');
      }
      rethrow;
    }
  }

  Future<TakeawayOrderSummary> getTakeaway(String id) async {
    final response = await _dio.get('/customer/takeaway/orders/$id');
    return _map(response.data['data']);
  }

  Future<void> cancel(String id, {String reason = 'Cancelled by customer'}) async {
    var v = 0;
    try {
      final detail = await _dio.get('/customer/takeaway/orders/$id');
      if (detail.data is Map && detail.data['data'] is Map && detail.data['data']['version'] is num) {
        v = (detail.data['data']['version'] as num).toInt();
      }
    } catch (_) {}
    await _dio.put('/customer/takeaway/orders/$id/cancel', data: {'version': v, 'reason': reason});
  }

  Future<List<TakeawayOrderSummary>> listTakeaways({int page = 0, int size = 100}) async {
    final orders = <TakeawayOrderSummary>[];
    var currentPage = page;
    try {
      while (true) {
        final response = await _dio.get(
          '/customer/takeaway/orders',
          queryParameters: {'page': currentPage, 'size': size},
        );
        if (response.statusCode != 200 || response.data == null) break;
        final data = response.data is Map ? response.data['data'] : null;
        final content = data is Map ? data['content'] : null;
        if (content is! List || content.isEmpty) break;

        orders.addAll(content.map(_map));

        final last = data['last'];
        final totalPages = _asInt(data['totalPages']);
        if (last == true ||
            (totalPages > 0 && currentPage + 1 >= totalPages) ||
            content.length < size) {
          break;
        }
        currentPage++;
      }
      return orders;
    } catch (e) {
      debugPrint('Error fetching customer takeaways: $e');
      rethrow;
    }
  }

  int _asInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
}
