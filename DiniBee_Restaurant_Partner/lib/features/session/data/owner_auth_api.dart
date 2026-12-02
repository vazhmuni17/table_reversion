import 'package:dio/dio.dart';

import '../../../core/network/api_config.dart';
import '../models/owner_session.dart';

abstract interface class OwnerAuthApi {
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  });

  Future<Map<String, dynamic>> sendMobileOtp({required String phoneNumber});
  Future<Map<String, dynamic>> verifyMobileOtp({required String challengeId, required String code});

  Future<Map<String, dynamic>> registerOwner({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? phoneNumber,
  });

  Future<Map<String, dynamic>> refreshSession(
    OwnerSession cachedSession,
  );

  Future<void> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  });
}

// ============================================================
// REAL BOOKEAT / DINIBEE OWNER AUTH API
// ============================================================
//
// Flow:
//
// Owner Registration
//       ↓
// POST /auth/register/owner
//       ↓
// Registration JWT / onboarding JWT
//       ↓
// Restaurant Onboarding
//       ↓
// SUBMITTED
//       ↓
// Admin Approval
//       ↓
// APPROVED
//       ↓
// Normal Owner Login
//       ↓
// Dashboard
//
// IMPORTANT:
// No mock fallback is used in this class.
// Backend failures must be visible during real integration.
// ============================================================

class HttpOwnerAuthApi implements OwnerAuthApi {
  HttpOwnerAuthApi({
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

  String get _baseUrl => _normalizeBaseUrl(_customBaseUrl ?? ApiConfig.baseUrl);

  @override
  Future<Map<String, dynamic>> sendMobileOtp({required String phoneNumber}) async {
    try {
      final response=await _dio.post<Map<String,dynamic>>('$_baseUrl/auth/mobile-otp/send', data:{'phoneNumber':phoneNumber.trim(),'role':'OWNER'}, options:_jsonOptions());
      return _unwrapData(response.data ?? <String,dynamic>{});
    } on DioException catch (error) {
      throw _convertDioException(error, defaultMessage: 'Failed to send mobile OTP.');
    }
  }

  @override
  Future<Map<String, dynamic>> verifyMobileOtp({required String challengeId, required String code}) async {
    try {
      final response=await _dio.post<Map<String,dynamic>>('$_baseUrl/auth/mobile-otp/verify', data:{'challengeId':challengeId,'code':code.trim()}, options:_jsonOptions());
      final data=_unwrapData(response.data ?? <String,dynamic>{});
      final token=_readToken(data);
      if(token.isEmpty) throw Exception('OTP login succeeded but no access token was returned.');
      final user=_readMap(data['user'] ?? data['owner']);
      Map<String,dynamic> restaurant=<String,dynamic>{};
      try { restaurant=await _loadOwnerRestaurant(token); } on DioException catch(error) { if(error.response?.statusCode!=404) rethrow; }
      return _buildOwnerSessionResponse(token:token,refreshToken:data['refreshToken']?.toString() ?? '',user:user,restaurant:restaurant);
    } on DioException catch (error) {
      throw _convertDioException(error, defaultMessage: 'Failed to verify mobile OTP.');
    }
  }

  // ============================================================
  // LOGIN
  // ============================================================

  @override
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final cleanIdentifier =
        identifier.trim().toLowerCase();

    if (cleanIdentifier.isEmpty) {
      throw ArgumentError(
        'Email is required.',
      );
    }

    if (password.isEmpty) {
      throw ArgumentError(
        'Password is required.',
      );
    }

    try {
      final response =
          await _dio.post<Map<String, dynamic>>(
        '$_baseUrl/auth/login',
        data: <String, dynamic>{
          'email': cleanIdentifier,
          'password': password,
        },
        options: _jsonOptions(),
      );

      final responseData = response.data;

      if (responseData == null) {
        throw Exception(
          'Backend returned an empty login response.',
        );
      }

      final data = _unwrapData(responseData);

      final token = _readToken(data);

      if (token.isEmpty) {
        throw Exception(
          'Login succeeded but the backend did not '
          'return an access token.',
        );
      }

      final user = _readMap(
        data['user'] ?? data['owner'],
      );

      // --------------------------------------------------------
      // Load restaurant information using the authenticated JWT.
      // --------------------------------------------------------

      Map<String, dynamic> restaurantData =
          <String, dynamic>{};

      try {
        restaurantData =
            await _loadOwnerRestaurant(token);
      } on DioException catch (error) {
        // 404 is acceptable when the owner has an account
        // but has not created the restaurant yet.
        if (error.response?.statusCode != 404) {
          rethrow;
        }
      }

      return _buildOwnerSessionResponse(
        token: token,
        refreshToken: data['refreshToken']?.toString() ?? '',
        user: user,
        restaurant: restaurantData,
      );
    } on DioException catch (error) {
      throw _convertDioException(
        error,
        defaultMessage: 'Owner login failed.',
      );
    }
  }

  // ============================================================
  // REGISTER OWNER
  // ============================================================
  //
  // IMPORTANT:
  //
  // We DO NOT call login() automatically here.
  //
  // Registration must return an onboarding/authentication JWT
  // that can be used for protected restaurant onboarding APIs.
  //
  // This JWT does NOT mean the restaurant is approved.
  // ============================================================

  @override
  Future<Map<String, dynamic>> registerOwner({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    final cleanFirstName = firstName.trim();
    final cleanLastName = lastName.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanFirstName.isEmpty) {
      throw ArgumentError(
        'First name is required.',
      );
    }

    if (cleanLastName.isEmpty) {
      throw ArgumentError(
        'Last name is required.',
      );
    }

    if (cleanEmail.isEmpty) {
      throw ArgumentError(
        'Email is required.',
      );
    }

    if (password.isEmpty) {
      throw ArgumentError(
        'Password is required.',
      );
    }

    final normalizedPhone =
        _normalizePhoneNumber(phoneNumber);

    try {
      final response =
          await _dio.post<Map<String, dynamic>>(
        '$_baseUrl/auth/register/owner',
        data: <String, dynamic>{
          'firstName': cleanFirstName,
          'lastName': cleanLastName,
          'email': cleanEmail,
          'password': password,
          if (normalizedPhone != null)
            'phoneNumber': normalizedPhone,
        },
        options: _jsonOptions(),
      );

      final responseData = response.data;

      if (responseData == null) {
        throw Exception(
          'Backend returned an empty owner '
          'registration response.',
        );
      }

      final data = _unwrapData(responseData);

      final token = _readToken(data);

      // --------------------------------------------------------
      // REQUIRED BACKEND CONTRACT
      // --------------------------------------------------------
      //
      // /auth/register/owner must return an access/onboarding JWT.
      //
      // Example:
      //
      // {
      //   "success": true,
      //   "data": {
      //     "accessToken": "...",
      //     "user": {
      //       "id": 10,
      //       "firstName": "...",
      //       "lastName": "...",
      //       "email": "..."
      //     }
      //   }
      // }
      //
      // --------------------------------------------------------

      if (token.isEmpty) {
        throw Exception(
          'Owner registration succeeded, but the '
          'backend did not return an onboarding '
          'access token.',
        );
      }

      final user = _readMap(
        data['user'] ?? data['owner'],
      );

      final userId =
          (user['id'] ?? data['userId'])?.toString() ?? '';

      final userName = <Object?>[
        user['firstName'] ?? cleanFirstName,
        user['lastName'] ?? cleanLastName,
      ]
          .where(
            (value) =>
                value != null &&
                value.toString().trim().isNotEmpty,
          )
          .map(
            (value) => value.toString().trim(),
          )
          .join(' ');

      // --------------------------------------------------------
      // Restaurant does not necessarily exist yet.
      //
      // restaurantId = 0
      // approvalStatus = DRAFT
      //
      // Restaurant will be created during onboarding.
      // --------------------------------------------------------

      return <String, dynamic>{
        'token': token,
        'refreshToken': data['refreshToken']?.toString() ?? '',
        'owner': <String, dynamic>{
          'id': userId,
          'restaurantId': '',
          'restaurantName': userName.isNotEmpty
              ? '$userName\'s Restaurant'
              : 'New Restaurant Application',
          'approvalStatus': 'DRAFT',
          'services': <String>[],
        },
      };
    } on DioException catch (error) {
      throw _convertDioException(
        error,
        defaultMessage:
            'Owner registration failed.',
      );
    }
  }

  // ============================================================
  // REFRESH SESSION
  // ============================================================

  @override
  Future<Map<String, dynamic>> refreshSession(
    OwnerSession cachedSession,
  ) async {
    final token = cachedSession.token.trim();

    if (token.isEmpty) {
      throw Exception(
        'Owner session token is missing.',
      );
    }

    String activeToken = token;
    String activeRefresh = cachedSession.refreshToken;

    try {
      Map<String, dynamic> restaurantData =
          <String, dynamic>{};

      try {
        restaurantData =
            await _loadOwnerRestaurant(activeToken);
      } on DioException catch (error) {
        if (error.response?.statusCode == 401 && activeRefresh.trim().isNotEmpty) {
          try {
            final refreshRes = await _dio.post(
              '$_baseUrl/auth/refresh-token',
              data: {'refreshToken': activeRefresh.trim()},
            );
            final unwrap = _unwrapData(refreshRes.data);
            final newToken = unwrap['accessToken']?.toString() ?? unwrap['token']?.toString() ?? '';
            final newRefresh = unwrap['refreshToken']?.toString() ?? activeRefresh;
            if (newToken.isNotEmpty) {
              activeToken = newToken;
              activeRefresh = newRefresh;
              restaurantData = await _loadOwnerRestaurant(activeToken);
            } else {
              rethrow;
            }
          } catch (_) {
            rethrow;
          }
        } else if (error.response?.statusCode != 404) {
          rethrow;
        }
      }

      // Restaurant not created yet.
      if (restaurantData.isEmpty) {
        return <String, dynamic>{
          'token': activeToken,
          'refreshToken': activeRefresh,
          'owner': <String, dynamic>{
            'id': cachedSession.ownerId,
            'restaurantId':
                cachedSession.restaurantId,
            'restaurantName':
                cachedSession.restaurantName,
            'approvalStatus':
                cachedSession.approvalStatus.backendValue,
            'services': cachedSession.services
                .map(
                  (service) => service.backendValue,
                )
                .toList(),
          },
        };
      }

      final rawStatus =
          restaurantData['approvalStatus'] ??
              restaurantData['status'] ??
              cachedSession
                  .approvalStatus.backendValue;

      final dynamic rawServices = restaurantData['services'] ??
          restaurantData['enabledServices'] ??
          restaurantData['requestedServices'];
      List<String> services = [];
      if (rawServices is Iterable && rawServices.isNotEmpty) {
        services = rawServices.map((e) => e.toString()).toList();
      }
      if (services.isEmpty) {
        services = cachedSession.services.isNotEmpty
            ? cachedSession.services.map((s) => s.backendValue).toList()
            : const ['DINE_IN', 'TAKEAWAY', 'DINITICKET'];
      }

      return <String, dynamic>{
        'token': activeToken,
        'refreshToken': activeRefresh,
        'owner': <String, dynamic>{
          'id': cachedSession.ownerId,
          'restaurantId': (restaurantData['id'] ??
                  restaurantData['restaurantId'] ??
                  cachedSession.restaurantId)
              ?.toString() ?? '',
          'restaurantName':
              restaurantData['restaurantName'] ??
                  restaurantData['name'] ??
                  cachedSession.restaurantName,
          'approvalStatus': rawStatus,
          'services': services,
        },
      };
    } on DioException catch (error) {
      throw _convertDioException(
        error,
        defaultMessage:
            'Unable to refresh owner session.',
      );
    }
  }

  // ============================================================
  // CHANGE PASSWORD
  // ============================================================

  @override
  Future<void> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post<dynamic>(
        '$_baseUrl/auth/change-password',
        data: <String, dynamic>{
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
        options: _authorizedOptions(token),
      );
    } on DioException catch (error) {
      throw _convertDioException(
        error,
        defaultMessage: 'Failed to change password.',
      );
    }
  }

  // ============================================================
  // LOAD OWNER RESTAURANT
  // ============================================================

  Future<Map<String, dynamic>>
      _loadOwnerRestaurant(
    String token,
  ) async {
    final response =
        await _dio.get<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants',
      options: _authorizedOptions(token),
    );

    final responseData = response.data;

    if (responseData == null) {
      return <String, dynamic>{};
    }

    final data = _unwrapData(responseData);

    // ----------------------------------------------------------
    // Pageable response:
    //
    // {
    //   "content": [...]
    // }
    // ----------------------------------------------------------

    final content = data['content'];

    if (content is List && content.isNotEmpty) {
      final first = content.first;

      if (first is Map) {
        return Map<String, dynamic>.from(
          first,
        );
      }
    }

    // ----------------------------------------------------------
    // Direct restaurant response
    // ----------------------------------------------------------

    if (data.containsKey('id') ||
        data.containsKey('restaurantId') ||
        data.containsKey('restaurantName') ||
        data.containsKey('approvalStatus')) {
      return data;
    }

    return <String, dynamic>{};
  }

  // ============================================================
  // BUILD OWNER SESSION RESPONSE
  // ============================================================

  Map<String, dynamic>
      _buildOwnerSessionResponse({
    required String token,
    String refreshToken = '',
    required Map<String, dynamic> user,
    required Map<String, dynamic> restaurant,
  }) {
    final userName = <Object?>[
      user['firstName'],
      user['lastName'],
    ]
        .where(
          (value) =>
              value != null &&
              value.toString().trim().isNotEmpty,
        )
        .map(
          (value) => value.toString().trim(),
        )
        .join(' ');

    final restaurantId = (restaurant['restaurantId'] ??
            restaurant['id'])
        ?.toString() ?? '';

    final rawStatus =
        restaurant['approvalStatus'] ??
            restaurant['status'] ??
            'DRAFT';

    final dynamic rawServices = restaurant['services'] ??
        restaurant['enabledServices'] ??
        restaurant['requestedServices'];
    List<String> services = [];
    if (rawServices is Iterable && rawServices.isNotEmpty) {
      services = rawServices.map((e) => e.toString()).toList();
    }
    if (services.isEmpty) {
      services = const ['DINE_IN', 'TAKEAWAY', 'DINITICKET'];
    }

    return <String, dynamic>{
      'token': token,
      'refreshToken': refreshToken,
      'owner': <String, dynamic>{
        'id': user['id']?.toString() ?? '',
        'restaurantId': restaurantId,
        'restaurantName':
            restaurant['restaurantName'] ??
                restaurant['name'] ??
                (userName.isNotEmpty
                    ? '$userName\'s Restaurant'
                    : 'New Restaurant Application'),
        'approvalStatus': rawStatus,
        'services': services,
      },
    };
  }

  // ============================================================
  // UNWRAP STANDARD API RESPONSE
  // ============================================================

  Map<String, dynamic> _unwrapData(
    Map<String, dynamic> response,
  ) {
    final data = response['data'];

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    return Map<String, dynamic>.from(response);
  }

  // ============================================================
  // READ MAP
  // ============================================================

  Map<String, dynamic> _readMap(
    Object? value,
  ) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return <String, dynamic>{};
  }

  // ============================================================
  // READ JWT
  // ============================================================

  String _readToken(
    Map<String, dynamic> data,
  ) {
    final value =
        data['accessToken'] ??
            data['token'] ??
            data['access_token'] ??
            data['jwt'];

    return value?.toString().trim() ?? '';
  }

  // ============================================================
  // JSON OPTIONS
  // ============================================================

  Options _jsonOptions() {
    return Options(
      headers: <String, dynamic>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
  }

  // ============================================================
  // AUTHORIZED OPTIONS
  // ============================================================

  Options _authorizedOptions(
    String token,
  ) {
    return Options(
      headers: <String, dynamic>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
  }

  // ============================================================
  // PHONE NUMBER NORMALIZATION
  // ============================================================

  String? _normalizePhoneNumber(
    String? phoneNumber,
  ) {
    if (phoneNumber == null) {
      return null;
    }

    final value = phoneNumber.trim();

    if (value.isEmpty) {
      return null;
    }

    if (value.startsWith('+')) {
      return value;
    }

    final digits = value.replaceAll(
      RegExp(r'\D'),
      '',
    );

    if (digits.isEmpty) {
      return null;
    }

    // Already includes Indian country code.
    if (digits.length == 12 &&
        digits.startsWith('91')) {
      return '+$digits';
    }

    return '+91$digits';
  }

  // ============================================================
  // INTEGER CONVERSION
  // ============================================================

  static int _asInt(
    Object? value,
  ) {
    if (value is int) {
      return value;
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ============================================================
  // BASE URL
  // ============================================================

  static String _normalizeBaseUrl(
    String baseUrl,
  ) {
    return baseUrl.replaceAll(
      RegExp(r'/+$'),
      '',
    );
  }

  // ============================================================
  // ERROR HANDLING
  // ============================================================

  Exception _convertDioException(
    DioException exception, {
    required String defaultMessage,
  }) {
    final statusCode =
        exception.response?.statusCode;

    final responseData =
        exception.response?.data;

    String? backendMessage;

    if (responseData is Map) {
      final message =
          responseData['message'] ??
              responseData['error'];

      if (message != null &&
          message
              .toString()
              .trim()
              .isNotEmpty) {
        backendMessage =
            message.toString();
      }

      // Some APIs wrap the error.
      final nestedError =
          responseData['data'];

      if (backendMessage == null &&
          nestedError is Map) {
        final nestedMessage =
            nestedError['message'];

        if (nestedMessage != null &&
            nestedMessage
                .toString()
                .trim()
                .isNotEmpty) {
          backendMessage =
              nestedMessage.toString();
        }
      }
    }

    if (exception.type ==
            DioExceptionType
                .connectionTimeout ||
        exception.type ==
            DioExceptionType.sendTimeout ||
        exception.type ==
            DioExceptionType.receiveTimeout) {
      return Exception(
        'Connection timed out. Please try again.',
      );
    }

    if (exception.type ==
        DioExceptionType.connectionError) {
      return Exception(
        'Cannot connect to BookEat backend.',
      );
    }

    switch (statusCode) {
      case 400:
        return Exception(
          backendMessage ??
              'Invalid request.',
        );

      case 401:
        return Exception(
          backendMessage ??
              'Invalid email or password.',
        );

      case 403:
        return Exception(
          backendMessage ??
              'Owner access is not allowed.',
        );

      case 404:
        return Exception(
          backendMessage ??
              'Requested API was not found.',
        );

      case 409:
        return Exception(
          backendMessage ??
              'An owner account already exists '
                  'with these details.',
        );

      case 422:
        return Exception(
          backendMessage ??
              'The submitted information '
                  'could not be processed.',
        );

      case 429:
        return Exception(
          backendMessage ??
              'Too many requests. '
                  'Please try again later.',
        );

      case 500:
      case 502:
      case 503:
        return Exception(
          backendMessage ??
              'BookEat backend is temporarily '
                  'unavailable.',
        );

      default:
        return Exception(
          backendMessage ??
              defaultMessage,
        );
    }
  }
}