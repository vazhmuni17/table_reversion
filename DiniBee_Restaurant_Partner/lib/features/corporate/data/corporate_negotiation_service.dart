import 'package:dio/dio.dart';
import '../../../core/network/api_config.dart';
import '../models/corporate_booking_models.dart';

class CorporateNegotiationPartnerService {
  CorporateNegotiationPartnerService(this._dio);

  final Dio _dio;
  String? _token;

  void updateToken(String? token) {
    _token = token;
  }

  Options get _authOptions => Options(
        headers: {
          if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

  Future<List<CorporateBookingModel>> fetchRequests(String restaurantId, {int page = 0, int size = 50}) async {
    try {
      final res = await _dio.get(
        '${ApiConfig.baseUrl}/owner/restaurants/$restaurantId/corporate-negotiations',
        queryParameters: {'page': page, 'size': size},
        options: _authOptions,
      );

      final data = res.data;
      final content = data is Map && data['data'] is Map ? data['data']['content'] : (data is Map ? data['data'] : null);
      if (content is List) {
        return content.whereType<Map<String, dynamic>>().map(CorporateBookingModel.fromJson).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<CorporateBookingModel?> fetchRequestDetails(String restaurantId, String requestId) async {
    try {
      final res = await _dio.get(
        '${ApiConfig.baseUrl}/owner/restaurants/$restaurantId/corporate-negotiations/$requestId',
        options: _authOptions,
      );

      final data = res.data;
      final item = data is Map && data['data'] is Map ? data['data'] : null;
      if (item is Map<String, dynamic>) {
        return CorporateBookingModel.fromJson(item);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<CorporateBookingModel?> sendQuotation(String restaurantId, Map<String, dynamic> body) async {
    try {
      final res = await _dio.post(
        '${ApiConfig.baseUrl}/owner/restaurants/$restaurantId/corporate-negotiations/quotations',
        data: body,
        options: _authOptions,
      );

      final data = res.data;
      final item = data is Map && data['data'] is Map ? data['data'] : null;
      if (item is Map<String, dynamic>) {
        return CorporateBookingModel.fromJson(item);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  Future<CorporateBookingModel?> updateStatus(String restaurantId, String requestId, String status) async {
    try {
      final res = await _dio.put(
        '${ApiConfig.baseUrl}/owner/restaurants/$restaurantId/corporate-negotiations/$requestId/status',
        data: {'status': status},
        options: _authOptions,
      );

      final data = res.data;
      final item = data is Map && data['data'] is Map ? data['data'] : null;
      if (item is Map<String, dynamic>) {
        return CorporateBookingModel.fromJson(item);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
}
