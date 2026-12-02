import 'dart:convert';
import 'package:dio/dio.dart';

class SettingsApi {
  SettingsApi({
    required Dio dio,
    required String baseUrl,
  })  : _dio = dio,
        _baseUrl = baseUrl.replaceAll(RegExp(r'/$'), '');

  final Dio _dio;
  final String _baseUrl;

  Options _options(String token) {
    return Options(
      headers: <String, dynamic>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
  }

  Future<Map<String, dynamic>> getOwnerProfile({required String token}) async {
    final response = await _dio.get<dynamic>(
      '$_baseUrl/owner/profile',
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateOwnerProfile({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/profile',
      data: body,
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> getRestaurantDetails({
    required String token,
    required dynamic restaurantId,
  }) async {
    final response = await _dio.get<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId',
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateRestaurantDetails({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId',
      data: body,
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateRestaurantLocation({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/location',
      data: body,
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateRestaurantHours({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/operating-hours',
      data: body,
      options: _options(token),
    );
    return _responseToMap(response);
  }


  Future<Map<String, dynamic>> updateRestaurantCuisines({
    required String token, required dynamic restaurantId, required String cuisine,
  }) async {
    final version = await _currentRestaurantVersion(token: token, restaurantId: restaurantId);
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/cuisines',
      data: {'restaurantVersion': version, 'cuisines': [cuisine]},
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateOnboardingForm({
    required String token, required dynamic restaurantId, required Map<String, dynamic> form,
  }) async {
    final version = await _currentRestaurantVersion(token: token, restaurantId: restaurantId);
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/onboarding-form',
      data: {'version': version, 'form': form},
      options: _options(token),
    );
    return _responseToMap(response);
  }
  Future<String> uploadMenuImage({
    required String token, required dynamic restaurantId, required List<int> bytes, required String fileName,
  }) async {
    final form = FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: fileName)});
    final response = await _dio.post<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/menu/images', data: form,
      options: Options(headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'}),
    );
    final map = _responseToMap(response);
    return map['data']?['imageUrl']?.toString() ?? '';
  }

  Future<Map<String, dynamic>> getMenuCategories({
    required String token,
    required dynamic restaurantId,
  }) async {
    final response = await _dio.get<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/menu/categories',
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<int> _currentRestaurantVersion({
    required String token,
    required dynamic restaurantId,
  }) async {
    final detail = await getRestaurantDetails(token: token, restaurantId: restaurantId);
    return (detail['data']?['version'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, dynamic>> addMenuCategory({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    final version = await _currentRestaurantVersion(token: token, restaurantId: restaurantId);
    final payload = Map<String, dynamic>.from(body)..['restaurantVersion'] = version;
    final response = await _dio.post<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/menu/categories',
      data: payload,
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateMenuCategory({
    required String token,
    required dynamic restaurantId,
    required dynamic categoryId,
    required Map<String, dynamic> body,
  }) async {
    final version = await _currentRestaurantVersion(token: token, restaurantId: restaurantId);
    final payload = Map<String, dynamic>.from(body)..['restaurantVersion'] = version;
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/menu/categories/$categoryId',
      data: payload,
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> deleteMenuCategory({
    required String token,
    required dynamic restaurantId,
    required dynamic categoryId,
    required int restaurantVersion,
  }) async {
    final currentVersion = await _currentRestaurantVersion(token: token, restaurantId: restaurantId);
    final response = await _dio.delete<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/menu/categories/$categoryId',
      queryParameters: {'restaurantVersion': currentVersion},
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> getOrderTaxPolicy({
    required String token,
    required dynamic restaurantId,
  }) async {
    final response = await _dio.get<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/commerce-policy',
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateOrderTaxPolicy({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/commerce-policy',
      data: body,
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateTakeawaySettings({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/takeaway-settings',
      data: body,
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> updateDiniTicketSettings({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    final response = await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/diniticket-settings',
      data: body,
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Map<String, dynamic> _responseToMap(Response<dynamic> response) {
    final dynamic data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadLogo({
    required String token,
    required dynamic restaurantId,
    required int restaurantVersion,
    required String fileName,
    required List<int> bytes,
  }) async {
    final liveVersion = await _currentRestaurantVersion(token: token, restaurantId: restaurantId);
    final body = FormData.fromMap({
      'metadata': MultipartFile.fromString(
        jsonEncode({
          'version': liveVersion,
          'documentType': 'LOGO',
          'documentNumber': 'LOGO',
        }), 
        filename: 'metadata.json', 
        contentType: DioMediaType('application', 'json')
      ),
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    final response = await _dio.post<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/documents',
      data: body,
      options: Options(headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      }),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> uploadCoverImage({
    required String token,
    required dynamic restaurantId,
    required int restaurantVersion,
    required String fileName,
    required List<int> bytes,
  }) async {
    final liveVersion = await _currentRestaurantVersion(token: token, restaurantId: restaurantId);
    final body = FormData.fromMap({
      'metadata': MultipartFile.fromString(
        jsonEncode({'version': liveVersion, 'documentType': 'COVER_IMAGE', 'documentNumber': 'COVER_IMAGE'}),
        filename: 'metadata.json',
        contentType: DioMediaType('application', 'json'),
      ),
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    final response = await _dio.post<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/documents',
      data: body,
      options: Options(headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'}),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> getRestaurantDocuments({
    required String token,
    required dynamic restaurantId,
  }) async {
    final response = await _dio.get<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/documents',
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> removeDocumentType({
    required String token,
    required dynamic restaurantId,
    required int restaurantVersion,
    required String documentType,
  }) async {
    final docs = await getRestaurantDocuments(token: token, restaurantId: restaurantId);
    final data = docs['data'];
    if (data is! List) return <String, dynamic>{};
    Map<String, dynamic>? target;
    for (final raw in data.reversed) {
      if (raw is Map && raw['documentType']?.toString() == documentType) {
        target = Map<String, dynamic>.from(raw);
        break;
      }
    }
    if (target == null || target['id'] == null) return <String, dynamic>{};
    final response = await _dio.delete<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/documents/${target['id']}',
      queryParameters: {'version': await _currentRestaurantVersion(token: token, restaurantId: restaurantId)},
      options: _options(token),
    );
    return _responseToMap(response);
  }

  Future<Map<String, dynamic>> removeLogo({
    required String token,
    required dynamic restaurantId,
    required int restaurantVersion,
  }) async {
    final docs = await getRestaurantDocuments(
      token: token,
      restaurantId: restaurantId,
    );
    final data = docs['data'];
    if (data is! List) return <String, dynamic>{};
    Map<String, dynamic>? logo;
    for (final raw in data) {
      if (raw is Map && raw['documentType']?.toString() == 'LOGO') {
        logo = Map<String, dynamic>.from(raw);
        break;
      }
    }
    if (logo == null || logo['id'] == null) return <String, dynamic>{};
    final response = await _dio.delete<dynamic>(
      '$_baseUrl/owner/restaurants/$restaurantId/documents/${logo['id']}',
      queryParameters: {'version': await _currentRestaurantVersion(token: token, restaurantId: restaurantId)},
      options: _options(token),
    );
    return _responseToMap(response);
  }
}
