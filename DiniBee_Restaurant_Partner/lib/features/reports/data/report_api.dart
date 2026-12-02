import 'package:dio/dio.dart';

import '../../../core/network/api_config.dart';

class ReportApi {
  ReportApi({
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

  Future<Map<String, dynamic>> getReport({
    required String token,
    required String restaurantId,
    required String reportType,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final fromDateStr = fromDate.toIso8601String().split('T').first;
    final toDateStr = toDate.toIso8601String().split('T').first;
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/owner/restaurants/$restaurantId/reports/$reportType',
        queryParameters: {
          'fromDate': fromDateStr,
          'toDate': toDateStr,
          'page': 0,
          'size': 100,
        },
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
