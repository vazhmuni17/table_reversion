import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../models/app_models.dart';
import '../data/settings_api.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._api);

  final SettingsApi _api;

  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _restaurant;
  List<dynamic>? _menuCategories;
  double? _taxPercent;
  String? _loadedRestaurantId;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  String? _errorMessage;

  Map<String, dynamic>? get profile => _profile;
  Map<String, dynamic>? get restaurant => _restaurant;
  List<dynamic>? get menuCategories => _menuCategories;
  double? get taxPercent => _taxPercent;
  String? get loadedRestaurantId => _loadedRestaurantId;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;
  String? get errorMessage => _errorMessage;

  void resetForLogout() {
    _profile = null;
    _restaurant = null;
    _menuCategories = null;
    _taxPercent = null;
    _loadedRestaurantId = null;
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadSettings({
    required String token,
    required String restaurantId,
  }) async {
    if (_loadedRestaurantId != restaurantId) {
      _profile = null;
      _restaurant = null;
      _menuCategories = null;
      _taxPercent = null;
    }
    _loadedRestaurantId = restaurantId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // Each resource is loaded independently. A missing menu permission must not
    // prevent restaurant details, profile, and public-facing media from loading.
    final requestedRestaurantId = restaurantId;
    final failures = <String>[];
    try {
      try {
        final profileData = await _api.getOwnerProfile(token: token);
        if (_loadedRestaurantId != requestedRestaurantId) return;
        _profile = _asMap(profileData['data']);
      } catch (e) {
        failures.add('Profile: ${_parseDioError(e)}');
      }
      try {
        final restaurantData = await _api.getRestaurantDetails(
          token: token, restaurantId: restaurantId,
        );
        if (_loadedRestaurantId != requestedRestaurantId) return;
        _restaurant = _asMap(restaurantData['data']);
      } catch (e) {
        failures.add('Restaurant: ${_parseDioError(e)}');
      }
      try {
        final categoriesData = await _api.getMenuCategories(
          token: token, restaurantId: restaurantId,
        );
        if (_loadedRestaurantId != requestedRestaurantId) return;
        _menuCategories = _extractList(categoriesData['data']);
      } catch (e) {
        failures.add('Menu categories: ${_parseDioError(e)}');
      }
      try {
        final taxData = await _api.getOrderTaxPolicy(
          token: token, restaurantId: restaurantId,
        );
        if (_loadedRestaurantId != requestedRestaurantId) return;
        final taxPayload = _asMap(taxData['data']);
        _taxPercent = ((taxPayload?['payload'] ?? taxPayload?['taxPercent']) as num?)?.toDouble() ?? 0.0;
      } catch (e) {
        failures.add('Tax policy: ${_parseDioError(e)}');
      }
      if (_loadedRestaurantId == requestedRestaurantId && failures.isNotEmpty) {
        _errorMessage = failures.join(' | ');
      }
    } finally {
      if (_loadedRestaurantId == requestedRestaurantId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<String> apiUploadMenuImage({required String token, required dynamic restaurantId, required List<int> bytes, required String fileName}) async {
    try { return await _api.uploadMenuImage(token: token, restaurantId: restaurantId, bytes: bytes, fileName: fileName); }
    catch (e) { _error = _parseDioError(e); notifyListeners(); return ''; }
  }

  Future<bool> updateProfile({
    required String token,
    required String firstName,
    required String lastName,
    required String phoneNumber,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.updateOwnerProfile(
        token: token,
        body: {
          'firstName': firstName,
          'lastName': lastName,
          'phoneNumber': phoneNumber,
        },
      );
      _profile = res['data'];
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateRestaurantDetails({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.updateRestaurantDetails(
        token: token,
        restaurantId: restaurantId,
        body: body,
      );
      _restaurant = res['data'];
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateRestaurantLocation({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.updateRestaurantLocation(
        token: token,
        restaurantId: restaurantId,
        body: body,
      );
      _restaurant = res['data'];
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateRestaurantHours({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.updateRestaurantHours(
        token: token,
        restaurantId: restaurantId,
        body: body,
      );
      _restaurant = res['data'];
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateOrderTaxPolicy({
    required String token,
    required dynamic restaurantId,
    required double taxPercent,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _api.updateOrderTaxPolicy(
        token: token,
        restaurantId: restaurantId,
        body: {
          'restaurantVersion': _restaurant?['version'] ?? 0,
          'taxPercent': taxPercent,
        },
      );
      await loadSettings(token: token, restaurantId: restaurantId);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> addMenuCategory({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _api.addMenuCategory(
        token: token,
        restaurantId: restaurantId,
        body: body,
      );
      await loadSettings(token: token, restaurantId: restaurantId);
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateMenuCategory({
    required String token,
    required dynamic restaurantId,
    required dynamic categoryId,
    required Map<String, dynamic> body,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _api.updateMenuCategory(
        token: token,
        restaurantId: restaurantId,
        categoryId: categoryId,
        body: body,
      );
      await loadSettings(token: token, restaurantId: restaurantId);
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteMenuCategory({
    required String token,
    required dynamic restaurantId,
    required dynamic categoryId,
    required int restaurantVersion,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _api.deleteMenuCategory(
        token: token,
        restaurantId: restaurantId,
        categoryId: categoryId,
        restaurantVersion: restaurantVersion,
      );
      await loadSettings(token: token, restaurantId: restaurantId);
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateTakeawaySettings({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.updateTakeawaySettings(
        token: token,
        restaurantId: restaurantId,
        body: body,
      );
      _restaurant = res['data'];
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateDiniTicketSettings({
    required String token,
    required dynamic restaurantId,
    required Map<String, dynamic> body,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.updateDiniTicketSettings(
        token: token,
        restaurantId: restaurantId,
        body: body,
      );
      _restaurant = res['data'];
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }


  Future<bool> updateRestaurantExtraFields({
    required String token, required dynamic restaurantId, required String cuisine,
    required String website, required String tagline,
  }) async {
    _isSaving = true; _error = null; notifyListeners();
    try {
      await _api.updateRestaurantCuisines(token: token, restaurantId: restaurantId, cuisine: cuisine);
      await loadSettings(token: token, restaurantId: restaurantId.toString());
      final current = _asMap(_restaurant?['onboardingForm']) ?? <String, dynamic>{};
      final form = <String, dynamic>{
        'website': website.trim().isEmpty ? null : website.trim(),
        'tagline': tagline.trim().isEmpty ? null : tagline.trim(),
        'cuisineType': cuisine,
        'businessName': (current['businessName'] ?? _restaurant?['restaurantName'] ?? 'Restaurant').toString(),
        'panNumber': current['panNumber'],
        'landmark': current['landmark'],
        'waitlistEnabled': current['waitlistEnabled'] ?? false,
        'customerTableSelection': current['customerTableSelection'] ?? false,
        'takeawayEnabled': current['takeawayEnabled'] ?? false,
        'asapPickupEnabled': current['asapPickupEnabled'] ?? false,
        'scheduledPickupEnabled': current['scheduledPickupEnabled'] ?? false,
        'preparationTime': current['preparationTime'],
        'minimumOrderValue': current['minimumOrderValue'],
        'packagingCharge': current['packagingCharge'],
        'pickupInstructions': current['pickupInstructions'],
        'payoutSchedule': current['payoutSchedule'],
        'noShowPolicy': current['noShowPolicy'],
        'lateArrivalPolicy': current['lateArrivalPolicy'],
        'takeawayCancellationPolicy': current['takeawayCancellationPolicy'],
        'tables': current['tables'] is List ? current['tables'] : <dynamic>[],
        'menuCategories': current['menuCategories'] is List ? current['menuCategories'] : <dynamic>[],
        'staff': current['staff'] is List ? current['staff'] : <dynamic>[],
      };
      await _api.updateOnboardingForm(token: token, restaurantId: restaurantId, form: form);
      await loadSettings(token: token, restaurantId: restaurantId.toString());
      return true;
    } catch (e) { _error = _parseDioError(e); return false; }
    finally { _isSaving = false; notifyListeners(); }
  }

  Future<bool> uploadLogo({
    required String token,
    required dynamic restaurantId,
    required String fileName,
    required List<int> bytes,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final version = (_restaurant?['version'] as num?)?.toInt();
      if (version == null) {
        _error = 'Restaurant version is missing. Refresh restaurant data and try again.';
        return false;
      }
      await _api.uploadLogo(
        token: token,
        restaurantId: restaurantId,
        restaurantVersion: version,
        fileName: fileName,
        bytes: bytes,
      );
      await loadSettings(token: token, restaurantId: restaurantId);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> uploadCoverImage({
    required String token,
    required dynamic restaurantId,
    required String fileName,
    required List<int> bytes,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      final version = (_restaurant?['version'] as num?)?.toInt();
      if (version == null) {
        _error = 'Restaurant version is missing. Refresh restaurant data and try again.';
        return false;
      }
      await _api.uploadCoverImage(token: token, restaurantId: restaurantId, restaurantVersion: version, fileName: fileName, bytes: bytes);
      await loadSettings(token: token, restaurantId: restaurantId.toString());
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> removeCoverImage({required String token, required dynamic restaurantId}) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      final version = (_restaurant?['version'] as num?)?.toInt();
      if (version == null) return false;
      await _api.removeDocumentType(token: token, restaurantId: restaurantId, restaurantVersion: version, documentType: 'COVER_IMAGE');
      await loadSettings(token: token, restaurantId: restaurantId.toString());
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> removeLogo({
    required String token,
    required dynamic restaurantId,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final version = (_restaurant?['version'] as num?)?.toInt();
      if (version == null) {
        _error = 'Restaurant version is missing. Refresh restaurant data and try again.';
        return false;
      }
      await _api.removeLogo(
        token: token,
        restaurantId: restaurantId,
        restaurantVersion: version,
      );
      await loadSettings(token: token, restaurantId: restaurantId);
      return true;
    } catch (e) {
      _error = _parseDioError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  List<dynamic> _extractList(dynamic value) {
    if (value is List) return value;
    final map = _asMap(value);
    if (map == null) return const <dynamic>[];
    final content = map['content'] ?? map['items'] ?? map['categories'] ?? map['payload'];
    if (content is List) return content;
    if (content is Map) {
      final nested = content['content'] ?? content['items'] ?? content['categories'];
      if (nested is List) return nested;
    }
    return const <dynamic>[];
  }

  String _parseDioError(Object e) {
    if (e is DioException && e.response?.data is Map) {
      final data = e.response!.data as Map;
      final msg = data['message'] ?? data['error'] ?? data['errorCode'];
      final errors = data['errors'];
      if (errors is List && errors.isNotEmpty) {
        return '$msg: ${errors.join(', ')}';
      }
      if (msg != null) return msg.toString();
    }
    return e.toString();
  }
}
