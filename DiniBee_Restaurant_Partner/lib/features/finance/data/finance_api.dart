import 'package:dio/dio.dart';

import '../../../core/network/api_config.dart';

class FinanceApi {
  FinanceApi({
    Dio? dio,
    String? baseUrl,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 30),
                sendTimeout: const Duration(seconds: 30),
                receiveTimeout: const Duration(seconds: 30),
              ),
            ),
        _customBaseUrl = baseUrl;

  final Dio _dio;
  final String? _customBaseUrl;

  String get _baseUrl => (_customBaseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>> getPayments({
    required String token,
    required String restaurantId,
    int page = 0,
    int size = 100,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/owner/restaurants/$restaurantId/payments',
        queryParameters: {'page': page, 'size': size},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final data = response.data;
      if (data == null) {
        return {'content': []};
      }
      return data['data'] ?? data;
    } catch (e) {
      return {'content': []};
    }
  }

  Future<Map<String, dynamic>> getSettlements({
    required String token,
    required String restaurantId,
    int page = 0,
    int size = 100,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/owner/restaurants/$restaurantId/settlements',
        queryParameters: {'page': page, 'size': size},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final data = response.data;
      if (data == null) {
        return {'content': []};
      }
      return data['data'] ?? data;
    } catch (e) {
      return {'content': []};
    }
  }
}
