import 'package:dio/dio.dart';
import '../../core/api_client.dart';
import '../models/corporate_booking_model.dart';

class CorporateNegotiationRepository {
  final Dio _dio = ApiClient().dio;

  Future<CustomerCorporateBooking> createBookingRequest(Map<String, dynamic> body) async {
    final response = await _dio.post(
      '/customer/corporate-negotiations',
      data: body,
    );
    final data = response.data is Map ? response.data['data'] : null;
    if (data is Map<String, dynamic>) {
      return CustomerCorporateBooking.fromJson(data);
    }
    throw Exception('Invalid response when creating corporate booking');
  }

  Future<List<CustomerCorporateBooking>> listBookings({int page = 0, int size = 50}) async {
    try {
      final response = await _dio.get(
        '/customer/corporate-negotiations',
        queryParameters: {'page': page, 'size': size},
      );
      final data = response.data is Map ? response.data['data'] : null;
      final content = data is Map ? data['content'] : (data is List ? data : null);
      if (content is List) {
        return content.whereType<Map<String, dynamic>>().map(CustomerCorporateBooking.fromJson).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<CustomerCorporateBooking?> getBooking(String id) async {
    try {
      final response = await _dio.get('/customer/corporate-negotiations/$id');
      final data = response.data is Map ? response.data['data'] : null;
      if (data is Map<String, dynamic>) {
        return CustomerCorporateBooking.fromJson(data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<CustomerCorporateBooking> requestChanges(String id, String notes) async {
    final response = await _dio.put(
      '/customer/corporate-negotiations/$id/request-changes',
      data: {'notes': notes},
    );
    final data = response.data is Map ? response.data['data'] : null;
    if (data is Map<String, dynamic>) {
      return CustomerCorporateBooking.fromJson(data);
    }
    throw Exception('Failed to request quotation changes');
  }

  Future<CustomerCorporateBooking> rejectQuotation(String id, String reason) async {
    final response = await _dio.put(
      '/customer/corporate-negotiations/$id/reject',
      data: {'reason': reason},
    );
    final data = response.data is Map ? response.data['data'] : null;
    if (data is Map<String, dynamic>) {
      return CustomerCorporateBooking.fromJson(data);
    }
    throw Exception('Failed to reject quotation');
  }

  Future<Map<String, dynamic>> createPaymentOrder(String id) async {
    final response = await _dio.post(
      '/customer/corporate-negotiations/$id/create-payment-order',
    );
    final data = response.data is Map ? response.data['data'] : null;
    if (data is Map<String, dynamic>) {
      return data;
    }
    return <String, dynamic>{};
  }

  Future<CustomerCorporateBooking> acceptAndPayAdvance(
    String id, {
    required String paymentReference,
    required double amount,
    String? gatewayPaymentId,
    String? signature,
    String? orderId,
  }) async {
    final Map<String, dynamic> body = {
      'paymentReference': paymentReference,
      'amount': amount,
    };
    if (orderId != null && orderId.isNotEmpty) {
      body['orderId'] = orderId;
      if (gatewayPaymentId != null && gatewayPaymentId.isNotEmpty) {
        body['gatewayPaymentId'] = gatewayPaymentId;
      }
      if (signature != null && signature.isNotEmpty) {
        body['signature'] = signature;
      }
    }
    final response = await _dio.post(
      '/customer/corporate-negotiations/$id/advance-payment',
      data: body,
    );
    final data = response.data is Map ? response.data['data'] : null;
    if (data is Map<String, dynamic>) {
      return CustomerCorporateBooking.fromJson(data);
    }
    throw Exception('Failed to confirm advance payment');
  }
}
