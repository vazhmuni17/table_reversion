import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/business_service.dart';
import '../data/owner_onboarding_api.dart';
import '../models/restaurant_onboarding_model.dart';

class OnboardingProvider extends ChangeNotifier {
  OnboardingProvider({
    required Dio dio,
    required String baseUrl,
  }) : _api = OwnerOnboardingApi(
          dio: dio,
          baseUrl: baseUrl,
        );

  final OwnerOnboardingApi _api;

  // ============================================================
  // ONBOARDING STATE
  // ============================================================

  int _currentStep = 0;

  bool _isSaving = false;
  bool _isSubmitting = false;

  String? _errorMessage;
  String? _businessServicesError;

  String? _token;

  Map<String, dynamic>? _lastSubmissionPayload;

  static const int totalSteps = 12;

  final RestaurantOnboardingModel data =
      RestaurantOnboardingModel();

  // ============================================================
  // GETTERS
  // ============================================================

  int get currentStep => _currentStep;

  bool get isSaving => _isSaving;

  bool get isSubmitting => _isSubmitting;

  bool get isLoading => _isSaving || _isSubmitting;

  String? get errorMessage => _errorMessage;

  String? get businessServicesError =>
      _businessServicesError;

  Map<String, dynamic>? get lastSubmissionPayload =>
      _lastSubmissionPayload;

  String? get restaurantId => data.restaurantId;

  int? get version => data.version;

  String get approvalStatus => data.approvalStatus;

  bool get hasRestaurant =>
      data.restaurantId != null &&
      data.restaurantId!.trim().isNotEmpty;

  bool get hasToken =>
      _token != null && _token!.trim().isNotEmpty;

  // ============================================================
  // AUTH TOKEN
  // ============================================================

  void setToken(String token) {
    _token = token.trim();
    notifyListeners();
  }

  void clearToken() {
    _token = null;
    notifyListeners();
  }

  String _requireToken() {
    final token = _token?.trim();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Owner authentication is required. Please login again.',
      );
    }

    return token;
  }

  // ============================================================
  // COMMON STATE
  // ============================================================

  void refresh() {
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _startSaving() {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
  }

  void _stopSaving() {
    _isSaving = false;
    notifyListeners();
  }

  void _setError(Object error) {
    var message = error.toString();

    if (message.startsWith('Exception: ')) {
      message = message.substring(
        'Exception: '.length,
      );
    }

    _errorMessage = message;

    debugPrint(
      'ONBOARDING ERROR: $_errorMessage',
    );
  }

  // ============================================================
  // BACKEND RESPONSE STATE
  // ============================================================

  void _updateBackendState(
    Map<String, dynamic> response,
  ) {
    final dynamic rawId =
        response['id'] ?? response['restaurantId'];

    final dynamic rawVersion =
        response['version'];

    final dynamic rawApprovalStatus =
        response['approvalStatus'];

    final String? id =
        rawId?.toString();

    int? backendVersion;

    if (rawVersion is int) {
      backendVersion = rawVersion;
    } else if (rawVersion != null) {
      backendVersion =
          int.tryParse(rawVersion.toString());
    }

    if (id == null || id.isEmpty || backendVersion == null || backendVersion < 0 || rawApprovalStatus == null) {
      throw StateError('Backend response is missing restaurant ID, version or status.');
    }
    if (hasRestaurant && id != data.restaurantId) {
      throw StateError('Backend returned a different restaurant.');
    }
    data.updateBackendState(
      restaurantId: id,
      version: backendVersion,
      approvalStatus:
          rawApprovalStatus?.toString(),
    );

    debugPrint(
      'Restaurant backend state -> '
      'id=${data.restaurantId}, '
      'version=${data.version}, '
      'status=${data.approvalStatus}',
    );
  }

  String _requireRestaurantId() {
    final id = data.restaurantId;

    if (id == null || id.trim().isEmpty) {
      throw Exception(
        'Restaurant has not been created yet.',
      );
    }

    return id;
  }

  // ============================================================
  // STEP NAVIGATION
  // ============================================================

  List<int> get applicableSteps {
    final steps = <int>[0, 1, 2, 3];
    if (data.selectedServices.contains(BusinessService.dineIn)) {
      steps.addAll([4, 5]);
    }
    if (data.selectedServices.contains(BusinessService.takeaway)) {
      steps.add(6);
    }
    if (data.selectedServices.isNotEmpty) {
      steps.add(7);
    }
    steps.addAll([8, 9, 10, 11]);
    return steps;
  }

  void nextStep() {
    if (isLoading) return;
    final steps = applicableSteps;
    final currentIndex = steps.indexOf(_currentStep);
    
    if (currentIndex != -1 && currentIndex < steps.length - 1) {
      _currentStep = steps[currentIndex + 1];
      notifyListeners();
    }
  }

  void previousStep() {
    if (isLoading) return;
    final steps = applicableSteps;
    final currentIndex = steps.indexOf(_currentStep);
    
    if (currentIndex > 0) {
      _currentStep = steps[currentIndex - 1];
      notifyListeners();
    }
  }

  void goToStep(int index) {
    if (isLoading) return;
    if (applicableSteps.contains(index)) {
      _currentStep = index;
      notifyListeners();
    }
  }

  // ============================================================
  // RESTAURANT TYPE
  //
  // IMPORTANT:
  // Backend RestaurantRequests.CreateRestaurant expects ONE
  // RestaurantType enum, not multiple restaurant types.
  // ============================================================

  void setRestaurantType(String value) {
    data.restaurantType = value;
    notifyListeners();
  }

  void toggleRestaurantType(String value) {
    if (data.restaurantType == value) {
      data.restaurantType = '';
    } else {
      data.restaurantType = value;
    }

    notifyListeners();
  }

  bool isRestaurantTypeSelected(String value) {
    return data.restaurantType == value;
  }

  // ============================================================
  // CUISINE
  // ============================================================

  void setCuisine(String value) {
    toggleCuisine(value);
  }

  void toggleCuisine(String value) {
    final list = data.cuisineType.isEmpty
        ? <String>[]
        : data.cuisineType
            .split(', ')
            .where((s) => s.isNotEmpty)
            .toList();

    if (list.contains(value)) {
      list.remove(value);
    } else {
      list.add(value);
    }

    data.cuisineType = list.join(', ');

    notifyListeners();
  }

  bool isCuisineSelected(String value) {
    if (data.cuisineType.isEmpty) {
      return false;
    }

    return data.cuisineType
        .split(', ')
        .contains(value);
  }

  // ============================================================
  // IMAGES
  // ============================================================

  void setLogo(String path) {
    data.logoPath = path;
    notifyListeners();
  }

  void setCoverImage(String path) {
    data.coverImagePath = path;
    notifyListeners();
  }

  // ============================================================
  // BUSINESS SERVICES
  // ============================================================

  bool get isAllServicesSelected =>
      data.selectedServices.length ==
      BusinessService.values.length;

  void toggleAllBusinessServices() {
    if (isAllServicesSelected) {
      data.selectedServices.clear();
    } else {
      data.selectedServices =
          Set<BusinessService>.from(
        BusinessService.values,
      );
    }

    if (data.selectedServices.isNotEmpty) {
      _businessServicesError = null;
    }

    notifyListeners();
  }

  void toggleBusinessService(
    BusinessService service,
  ) {
    if (data.selectedServices.contains(service)) {
      data.selectedServices.remove(service);
    } else {
      data.selectedServices.add(service);
    }

    if (data.selectedServices.isNotEmpty) {
      _businessServicesError = null;
    }

    notifyListeners();
  }

  bool isBusinessServiceSelected(
    BusinessService service,
  ) {
    return data.selectedServices.contains(service);
  }

  bool validateBusinessServices() {
    final valid =
        data.selectedServices.isNotEmpty;

    _businessServicesError = valid
        ? null
        : 'Please select at least one business service.';

    notifyListeners();

    return valid;
  }

  // ============================================================
  // TAKEAWAY
  // ============================================================

  void setTakeawayEnabled(bool value) {
    data.takeawayEnabled = value;
    notifyListeners();
  }

  // ============================================================
  // TABLES
  // ============================================================

  void addTable(RestaurantTableModel table) {
    data.tables.add(table);
    notifyListeners();
  }

  void removeTable(int index) {
    if (index < 0 ||
        index >= data.tables.length) {
      return;
    }

    data.tables.removeAt(index);
    notifyListeners();
  }

  // ============================================================
  // MENU
  // ============================================================

  void addMenuCategory(
    MenuCategoryModel category,
  ) {
    data.menuCategories.add(category);
    notifyListeners();
  }

  // ============================================================
  // STAFF
  // ============================================================

  void addStaff(StaffMemberModel member) {
    data.staff.add(member);
    notifyListeners();
  }

  // ============================================================
  // CREATE RESTAURANT
  // ============================================================

  Future<bool> createRestaurant() async {
    if (hasRestaurant) {
      return true;
    }

    try {
      _startSaving();

      final token = _requireToken();

      final response =
          await _api.createRestaurant(
        data.toCreateRestaurantRequest(),
        token: token,
      );

      _updateBackendState(response);

      if (data.restaurantId == null ||
          data.restaurantId!.trim().isEmpty) {
        throw Exception(
          'Restaurant was created but backend did not return restaurant ID.',
        );
      }

      if (data.version == null) {
        throw Exception(
          'Restaurant was created but backend did not return version.',
        );
      }

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // RESTAURANT DETAILS
  // ============================================================

  Future<bool> saveRestaurantDetails() async {
    try {
      _startSaving();

      final token = _requireToken();

      if (!hasRestaurant) {
        final response =
            await _api.createRestaurant(
          data.toCreateRestaurantRequest(),
          token: token,
        );

        _updateBackendState(response);
      }

      final restaurantId =
          _requireRestaurantId();

      if (data.version == null) {
        throw Exception(
          'Restaurant version is missing.',
        );
      }

      final request =
          data.toOnboardingRequest();

      request['version'] = data.version;

      final response =
          await _api.saveDetails(
        restaurantId,
        request,
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // LOCATION
  // ============================================================

  Future<bool> saveLocation() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      if (data.version == null) {
        throw Exception(
          'Restaurant version is missing before saving location.',
        );
      }

      final response =
          await _api.saveLocation(
        restaurantId,
        data.toLocationRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // BUSINESS INFORMATION
  // ============================================================

  Future<bool> saveBusinessInfo() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      if (data.version == null) {
        throw Exception(
          'Restaurant version is missing before saving business information.',
        );
      }

      final response =
          await _api.saveBusinessInfo(
        restaurantId,
        data.toBusinessInfoRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // OPERATING HOURS
  // ============================================================

  Future<bool> saveOperatingHours() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveOperatingHours(
        restaurantId,
        data.toOperatingHoursRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // BUSINESS SERVICES
  // ============================================================

  Future<bool> saveServices() async {
    if (!validateBusinessServices()) {
      return false;
    }

    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveServices(
        restaurantId,
        data.toServicesRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // TABLE SETUP
  // ============================================================

  Future<bool> saveTableSetup() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveTableSetup(
        restaurantId,
        data.toTableSetupRequest(),
        token: token,
      );

      _updateBackendState(response);

      // Keep onboarding table planning and Phase-4 live tables synchronized.
      final liveResponse = await _api.getLiveTables(restaurantId, token: token);
      final liveData = liveResponse['data'];
      final liveContent = liveData is Map ? liveData['content'] : null;
      final existingNumbers = <String>{};
      if (liveContent is List) {
        for (final raw in liveContent) {
          if (raw is Map && raw['tableNumber'] != null) {
            existingNumbers.add(raw['tableNumber'].toString().trim().toLowerCase());
          }
        }
      }
      var currentVersion = data.requireVersion();
      var index = 0;
      for (final table in data.tables) {
        final number = table.tableNumber.trim();
        if (number.isEmpty || existingNumbers.contains(number.toLowerCase())) { index++; continue; }
        final created = await _api.createLiveTable(restaurantId, {
          'restaurantVersion': currentVersion,
          'tableNumber': number,
          'tableName': number,
          'capacity': table.capacity,
          'minimumGuests': 1,
          'maximumGuests': table.capacity,
          'floor': 0,
          'section': table.location.trim().isEmpty ? null : table.location.trim(),
          'shape': 'RECTANGLE',
          'xPosition': (index % 5) * 140.0,
          'yPosition': (index ~/ 5) * 110.0,
          'width': 120.0,
          'height': 80.0,
          'rotation': 0.0,
          'active': table.available,
        }, token: token);
        final resource = created['data'];
        if (resource is Map && resource['restaurantVersion'] is num) {
          currentVersion = (resource['restaurantVersion'] as num).toInt();
          data.updateBackendState(version: currentVersion);
        }
        existingNumbers.add(number.toLowerCase());
        index++;
      }

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // RESERVATION SETTINGS
  // ============================================================

  Future<bool> saveReservationSettings() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveReservationSettings(
        restaurantId,
        data.toReservationSettingsRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // TAKEAWAY SETTINGS
  // ============================================================

  Future<bool> saveTakeawaySettings() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveTakeawaySettings(
        restaurantId,
        data.toTakeawaySettingsRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // DINITICKET SETTINGS
  // ============================================================

  Future<bool> saveDiniTicketSettings() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveDiniTicketSettings(
        restaurantId,
        data.toDiniTicketSettingsRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // MENU SETUP
  // ============================================================

  Future<bool> saveMenuSetup() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveMenuSetup(
        restaurantId,
        data.toMenuSetupRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // PAYMENT / SETTLEMENT
  // ============================================================

  Future<bool> savePaymentDetails() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveSettlementProfile(
        restaurantId,
        data.toSettlementProfileRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // POLICIES
  // ============================================================

  Future<bool> savePolicies() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.savePolicies(
        restaurantId,
        data.toPoliciesRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // TEAM ACCESS
  // ============================================================

  Future<bool> saveTeamAccess() async {
    try {
      _startSaving();

      final token = _requireToken();
      final restaurantId =
          _requireRestaurantId();

      final response =
          await _api.saveTeamAccess(
        restaurantId,
        data.toTeamAccessRequest(),
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }

  // ============================================================
  // SAVE ALL + SUBMIT
  //
  // IMPORTANT:
  // NO silent catch (_) {}.
  //
  // If any backend section fails:
  // 1. stop immediately
  // 2. preserve error
  // 3. don't show submission success
  // 4. don't navigate to dashboard
  // ============================================================

  Future<bool> saveAllAndSubmit() async {
    if (isLoading) return false;
    try { data.validateSubmission(); } catch (e) { _setError(e); return false; }
    if (!validateBusinessServices()) {
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final token = _requireToken();

      // ----------------------------------------------------------
      // Ensure restaurant exists
      // ----------------------------------------------------------

      if (!hasRestaurant) {
        final existing = await _api.findExistingRestaurant(token: token);
        if (existing != null) _updateBackendState(existing);
      }
      if (!hasRestaurant) {
        final createResponse =
            await _api.createRestaurant(
          data.toCreateRestaurantRequest(),
          token: token,
        );

        _updateBackendState(createResponse);
      }

      final restaurantId =
          _requireRestaurantId();

      if (data.version == null) {
        throw Exception(
          'Restaurant version is missing.',
        );
      }

      // ----------------------------------------------------------
      // Helper
      // ----------------------------------------------------------

      Future<void> runStep(
        String stepName,
        Future<Map<String, dynamic>> Function() request,
      ) async {
        debugPrint(
          'Saving onboarding step: $stepName '
          '(version=${data.version})',
        );

        try {
          final response = await request();

          _updateBackendState(response);

          debugPrint(
            '$stepName saved successfully. '
            'New version=${data.version}',
          );
        } catch (error) {
          var message = error.toString();

          if (message.startsWith('Exception: ')) {
            message =
                message.substring('Exception: '.length);
          }

          throw Exception(
            '$stepName could not be saved: $message',
          );
        }
      }

      // ==========================================================
      // 1. RESTAURANT DETAILS
      // ==========================================================

      await runStep(
        'Restaurant details',
        () {
          final request =
              data.toOnboardingRequest();

          request['version'] = data.version;

          return _api.saveDetails(
            restaurantId,
            request,
            token: token,
          );
        },
      );

      // ==========================================================
      // 2. LOCATION
      // ==========================================================

      await runStep(
        'Location',
        () => _api.saveLocation(
          restaurantId,
          data.toLocationRequest(),
          token: token,
        ),
      );

      // ==========================================================
      // 3. BUSINESS INFORMATION
      // ==========================================================

      await runStep(
        'Business information',
        () => _api.saveBusinessInfo(
          restaurantId,
          data.toBusinessInfoRequest(),
          token: token,
        ),
      );

      // ==========================================================
      // 4. OPERATING HOURS
      // ==========================================================

      await runStep(
        'Operating hours',
        () => _api.saveOperatingHours(
          restaurantId,
          data.toOperatingHoursRequest(),
          token: token,
        ),
      );

      // ==========================================================
      // 5. SERVICES
      // ==========================================================

      await runStep(
        'Business services',
        () => _api.saveServices(
          restaurantId,
          data.toServicesRequest(),
          token: token,
        ),
      );

      // ==========================================================
      // 6. TABLE SETUP
      // ==========================================================

      if (data.tables.isNotEmpty) {
        await runStep(
          'Table setup',
          () => _api.saveTableSetup(
            restaurantId,
            data.toTableSetupRequest(),
            token: token,
          ),
        );
      }

      // ==========================================================
      // 7. RESERVATION SETTINGS
      // ==========================================================

      await runStep(
        'Reservation settings',
        () => _api.saveReservationSettings(
          restaurantId,
          data.toReservationSettingsRequest(),
          token: token,
        ),
      );

      // ==========================================================
      // 8. TAKEAWAY
      // ==========================================================

      final takeawaySelected =
          data.selectedServices.contains(
        BusinessService.takeaway,
      );

      if (takeawaySelected) {
        await runStep(
          'Takeaway settings',
          () => _api.saveTakeawaySettings(
            restaurantId,
            data.toTakeawaySettingsRequest(),
            token: token,
          ),
        );
      }

      // ==========================================================
      // 9. DINITICKET
      // ==========================================================

      final diniTicketSelected =
          data.selectedServices.contains(
        BusinessService.diniTicket,
      );

      if (diniTicketSelected) {
        await runStep(
          'DiniTicket settings',
          () => _api.saveDiniTicketSettings(
            restaurantId,
            data.toDiniTicketSettingsRequest(),
            token: token,
          ),
        );
      }

      // ==========================================================
      // 10. MENU SETUP
      // ==========================================================

      await runStep(
        'Menu setup',
        () => _api.saveMenuSetup(
          restaurantId,
          data.toMenuSetupRequest(),
          token: token,
        ),
      );

      // ==========================================================
      // 11. PAYMENT / SETTLEMENT
      // ==========================================================

      await runStep(
        'Payment details',
        () => _api.saveSettlementProfile(
          restaurantId,
          data.toSettlementProfileRequest(),
          token: token,
        ),
      );

      // ==========================================================
      // 12. POLICIES
      // ==========================================================

      await runStep(
        'Policies',
        () => _api.savePolicies(
          restaurantId,
          data.toPoliciesRequest(),
          token: token,
        ),
      );

      // ==========================================================
      // 13. TEAM ACCESS
      // ==========================================================

      await runStep(
        'Team access',
        () => _api.saveTeamAccess(
          restaurantId,
          data.toTeamAccessRequest(),
          token: token,
        ),
      );

      await runStep('Complete onboarding form', () => _api.saveForm(
        restaurantId, data.toFormRequest(), token: token));
      for (final entry in data.uploads.entries.toList()) {
        final number = switch (entry.key) {
          'BUSINESS_REGISTRATION' => data.registrationNumber.trim(),
          'FSSAI' => data.fssaiNumber.trim(),
          'GST' => data.gstNumber.trim().toUpperCase(),
          'PAN' => data.panNumber.trim().toUpperCase(),
          _ => entry.key,
        };
        await runStep('${entry.key} upload', () => _api.upload(restaurantId,
          entry.key, number, data.requireVersion(), entry.value, token: token));
        // Remove only acknowledged uploads; retries cannot duplicate completed files.
        data.uploads.remove(entry.key);
      }

      // ==========================================================
      // FINAL SUBMIT
      // ==========================================================

      if (data.version == null) {
        throw Exception(
          'Restaurant version is missing before final submission.',
        );
      }

      await runStep(
        'Restaurant submission',
        () => _api.submitRestaurant(
          restaurantId,
          token: token,
          version: data.version,
        ),
      );

      if (data.approvalStatus != 'SUBMITTED') {
        throw StateError('The backend has not confirmed submission. Please retry.');
      }
      _lastSubmissionPayload = data.toOnboardingRequest();

      debugPrint(
        'Restaurant submitted successfully. '
        'status=${data.approvalStatus}, '
        'version=${data.version}',
      );

      return true;
    } catch (error) {
      _setError(error);

      debugPrint(
        'SAVE ALL AND SUBMIT FAILED: $_errorMessage',
      );

      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // ============================================================
  // FINAL SUBMISSION
  //
  // Keep for compatibility, but route it through saveAllAndSubmit
  // so UI cannot accidentally skip persistence.
  // ============================================================

  Future<bool> submitForVerification() {
    return saveAllAndSubmit();
  }

  // ============================================================
  // RESTORE RESTAURANT
  // ============================================================

  Future<bool> restoreRestaurant(
    dynamic restaurantId,
  ) async {
    try {
      _startSaving();

      final token = _requireToken();

      final response =
          await _api.getRestaurant(
        restaurantId,
        token: token,
      );

      _updateBackendState(response);

      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      _stopSaving();
    }
  }
}