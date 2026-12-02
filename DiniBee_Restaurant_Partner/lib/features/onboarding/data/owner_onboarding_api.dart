import 'dart:convert';
import 'package:dio/dio.dart';
import '../models/restaurant_onboarding_model.dart';

class OwnerOnboardingApi {
  OwnerOnboardingApi({
    required Dio dio,
    required String baseUrl,
  })  : _dio = dio,
        _baseUrl = baseUrl.replaceAll(RegExp(r'/$'), '');

  final Dio _dio;
  final String _baseUrl;

  // ============================================================
  // HEADERS
  // ============================================================

  Options _options(String token) {
    return Options(
      headers: <String, dynamic>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
  }

  // ============================================================
  // STEP 1 - CREATE RESTAURANT
  // POST /api/v1/owner/restaurants
  // ============================================================

  Future<Map<String, dynamic>> createRestaurant(
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '$_baseUrl/owner/restaurants',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to create restaurant.',
      );
    }
  }

  // ============================================================
  // STEP 1 - SAVE RESTAURANT DETAILS
  // PUT /api/v1/owner/restaurants/{restaurantId}
  // ============================================================

  Future<Map<String, dynamic>> saveDetails(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save restaurant details.',
      );
    }
  }

  // ============================================================
  // STEP 2 - LOCATION
  // ============================================================

  Future<Map<String, dynamic>> saveLocation(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/location',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save restaurant location.',
      );
    }
  }

  // ============================================================
  // STEP 3 - BUSINESS INFORMATION
  // ============================================================

  Future<Map<String, dynamic>> saveBusinessInfo(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/business-info',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save business information.',
      );
    }
  }

  // ============================================================
  // STEP 4 - OPERATING HOURS
  // ============================================================

  Future<Map<String, dynamic>> saveOperatingHours(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/operating-hours',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save operating hours.',
      );
    }
  }

  // ============================================================
  // SERVICES
  // ============================================================

  Future<Map<String, dynamic>> saveServices(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/services',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save restaurant services.',
      );
    }
  }

  // ============================================================
  // STEP 5 - TABLE SETUP
  // ============================================================

  Future<Map<String, dynamic>> saveTableSetup(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/table-setup',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save table setup.',
      );
    }
  }

  Future<Map<String, dynamic>> getLiveTables(
    dynamic restaurantId, {required String token}) async {
    try {
      final response = await _dio.get<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/tables',
        queryParameters: {'page': 0, 'size': 100},
        options: _options(token),
      );
      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(e, defaultMessage: 'Unable to load restaurant tables.');
    }
  }

  Future<Map<String, dynamic>> createLiveTable(
    dynamic restaurantId,
    Map<String, dynamic> body, {required String token}) async {
    try {
      final response = await _dio.post<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/tables',
        data: body,
        options: _options(token),
      );
      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(e, defaultMessage: 'Unable to create restaurant table.');
    }
  }

  // ============================================================
  // STEP 6 - RESERVATION SETTINGS
  // ============================================================

  Future<Map<String, dynamic>> saveReservationSettings(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/reservation-settings',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save reservation settings.',
      );
    }
  }

  // ============================================================
  // STEP 7 - TAKEAWAY SETTINGS
  // ============================================================

  Future<Map<String, dynamic>> saveTakeawaySettings(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/takeaway-settings',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save takeaway settings.',
      );
    }
  }

  // ============================================================
  // DINITICKET SETTINGS
  // ============================================================

  Future<Map<String, dynamic>> saveDiniTicketSettings(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/diniticket-settings',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save DiniTicket settings.',
      );
    }
  }

  // ============================================================
  // STEP 8 - MENU SETUP
  // ============================================================

  Future<Map<String, dynamic>> saveMenuSetup(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/menu-setup',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save menu setup.',
      );
    }
  }

  // ============================================================
  // STEP 9 - SETTLEMENT / PAYMENT DETAILS
  // ============================================================

  Future<Map<String, dynamic>> saveSettlementProfile(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/settlement-profile',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save settlement profile.',
      );
    }
  }

  // ============================================================
  // STEP 10 - POLICIES
  // ============================================================

  Future<Map<String, dynamic>> savePolicies(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/policies',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save restaurant policies.',
      );
    }
  }

  // ============================================================
  // STEP 11 - TEAM ACCESS
  // ============================================================

  Future<Map<String, dynamic>> saveTeamAccess(
    dynamic restaurantId,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/team-access',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to save team access.',
      );
    }
  }

  // ============================================================
  // FINAL STEP - SUBMIT FOR ADMIN VERIFICATION
  // POST /api/v1/owner/restaurants/{restaurantId}/submit
  // ============================================================

  Future<Map<String, dynamic>?> findExistingRestaurant({required String token}) async {
    try {
      final result = _responseToMap(await _dio.get<dynamic>('$_baseUrl/owner/restaurants?size=100', options: _options(token)));
      final rows = result['content'];
      if (rows is! List) throw StateError('Unable to read existing restaurants.');
      if (rows.isEmpty) return null;
      if (rows.length != 1 || (result['totalElements'] is num && result['totalElements'] > 1)) {
        throw StateError('Multiple restaurants exist. Resume onboarding with a specific restaurant ID.');
      }
      final row = Map<String, dynamic>.from(rows.single as Map);
      if (!['DRAFT', 'REJECTED', 'CHANGES_REQUESTED'].contains(row['approvalStatus'])) {
        throw StateError('This restaurant is already submitted or reviewed. Request changes before resubmitting.');
      }
      return getRestaurant(row['id'], token: token);
    } on DioException catch (e) {
      throw _handleDioException(e, defaultMessage: 'Unable to check existing restaurant.');
    }
  }

  Future<Map<String, dynamic>> saveForm(String id, Map<String, dynamic> body, {required String token}) async {
    try {
      return _responseToMap(await _dio.put<dynamic>('$_baseUrl/owner/restaurants/$id/onboarding-form',
        data: body, options: _options(token)));
    } on DioException catch (e) {
      throw _handleDioException(e, defaultMessage: 'Unable to save complete onboarding form.');
    }
  }

  Future<Map<String, dynamic>> upload(String id, String type, String number,
      int version, OnboardingUpload file, {required String token}) async {
    try {
      final body = FormData.fromMap({
        'metadata': MultipartFile.fromString(jsonEncode({'version': version, 'documentType': type,
          'documentNumber': number}), filename: 'metadata.json', contentType: DioMediaType('application', 'json')),
        'file': MultipartFile.fromBytes(file.bytes, filename: file.name),
      });
      return _responseToMap(await _dio.post<dynamic>('$_baseUrl/owner/restaurants/$id/documents',
        data: body, options: Options(headers: {'Authorization': 'Bearer $token'})));
    } on DioException catch (e) {
      throw _handleDioException(e, defaultMessage: 'Unable to upload $type.');
    }
  }

  Future<Map<String, dynamic>> submitRestaurant(
    dynamic restaurantId, {
    required String token,
    int? version,
  }) async {
    try {
      final Map<String, dynamic> body = <String, dynamic>{};

      if (version != null) {
        body['version'] = version;
      }

      final response = await _dio.post<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId/submit',
        data: body,
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage:
            'Unable to submit restaurant for verification.',
      );
    }
  }

  // ============================================================
  // GET OWNER RESTAURANT
  // Useful when restoring onboarding after app restart.
  // ============================================================

  Future<Map<String, dynamic>> getRestaurant(
    dynamic restaurantId, {
    required String token,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '$_baseUrl/owner/restaurants/$restaurantId',
        options: _options(token),
      );

      return _responseToMap(response);
    } on DioException catch (e) {
      throw _handleDioException(
        e,
        defaultMessage: 'Unable to load restaurant.',
      );
    }
  }

  // ============================================================
  // RESPONSE CONVERTER
  // ============================================================

  Map<String, dynamic> _responseToMap(
    Response<dynamic> response,
  ) {
    final dynamic raw = response.data;

    if (raw == null) throw Exception('Backend returned an empty response.');

    if (raw is Map<String, dynamic>) {
      // Some Spring Boot APIs use:
      //
      // {
      //   "success": true,
      //   "data": {...}
      // }
      //
      // Unwrap data automatically when present.

      final dynamic data = raw['data'];

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return raw;
    }

    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    throw Exception(
      'Unexpected backend response format.',
    );
  }

  // ============================================================
  // ERROR HANDLING
  // ============================================================

  Exception _handleDioException(
    DioException exception, {
    required String defaultMessage,
  }) {
    final int? statusCode =
        exception.response?.statusCode;

    final dynamic responseData =
        exception.response?.data;

    String? backendMessage;

    if (responseData is Map) {
      final dynamic message =
          responseData['message'];

      if (message != null &&
          message.toString().trim().isNotEmpty) {
        backendMessage =
            message.toString().trim();
      }

      // Support validation error response.
      final dynamic errors =
          responseData['errors'];

      if (errors is List && errors.isNotEmpty) {
        final details = errors.map((e) => e is Map ? '${e['field'] ?? ''}: ${e['message'] ?? ''}' : e.toString()).join('; ');
        backendMessage = [backendMessage, details].whereType<String>().join(' — ');
      }
    }

    switch (exception.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return Exception(
          'Connection timed out. Please try again.',
        );

      case DioExceptionType.connectionError:
        return Exception(
          'Cannot connect to BookEat backend.',
        );

      default:
        break;
    }

    switch (statusCode) {
      case 400:
        return Exception(
          backendMessage ??
              'Invalid onboarding information.',
        );

      case 401:
        return Exception(
          backendMessage ??
              'Your login session has expired. Please login again.',
        );

      case 403:
        return Exception(
          backendMessage ??
              'You do not have permission to perform this action.',
        );

      case 404:
        return Exception(
          backendMessage ??
              'Restaurant or API endpoint was not found.',
        );

      case 409:
        return Exception(
          backendMessage ??
              'The restaurant information conflicts with existing data.',
        );

      case 422:
        return Exception(
          backendMessage ??
              'Complete all required onboarding steps before submission.',
        );

      case 500:
      case 502:
      case 503:
        return Exception(
          backendMessage ??
              'BookEat server error. Please try again.',
        );

      default:
        return Exception(
          backendMessage ?? defaultMessage,
        );
    }
  }
}