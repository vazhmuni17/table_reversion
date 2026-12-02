import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/business_service.dart';
import '../data/owner_session_repository.dart';
import '../models/owner_session.dart';

class OwnerSessionProvider extends ChangeNotifier {
  OwnerSessionProvider(this._repository) {
    unawaited(restore());
  }

  final OwnerSessionRepository _repository;

  OwnerSession? _session;

  bool _isRestoring = true;
  bool _isAuthenticating = false;

  Object? _lastError;

  // ============================================================
  // GETTERS
  // ============================================================

  OwnerSession? get session => _session;

  String? get token => _session?.token;

  bool get isRestoring => _isRestoring;

  bool get isAuthenticating => _isAuthenticating;

  bool get isAuthenticated {
    final currentSession = _session;

    if (currentSession == null) {
      return false;
    }

    return currentSession.token.trim().isNotEmpty;
  }

  bool get isApproved => _session?.isApproved ?? false;

  Object? get lastError => _lastError;

  ApprovalStatus? get approvalStatus => _session?.approvalStatus;

  Set<BusinessService> get services => const <BusinessService>{
        BusinessService.dineIn,
        BusinessService.takeaway,
        BusinessService.diniTicket,
      };

  bool get hasRestaurant => true;

  bool get hasTakeaway => true;

  bool get hasDiniTicket => true;

  Future<void> applyRefreshedTokens(String accessToken, String refreshToken) async {
    final current = _session;
    if (current == null || accessToken.trim().isEmpty) return;
    final updated = OwnerSession(
      token: accessToken.trim(),
      refreshToken: refreshToken.trim().isEmpty ? current.refreshToken : refreshToken.trim(),
      ownerId: current.ownerId,
      restaurantId: current.restaurantId,
      restaurantName: current.restaurantName,
      approvalStatus: current.approvalStatus,
      services: current.services,
    );
    _session = updated;
    await _repository.saveSession(updated);
    notifyListeners();
  }

  // ============================================================
  // RESTORE SAVED SESSION
  // ============================================================

  Future<void> restore() async {
    _isRestoring = true;
    _lastError = null;

    try {
      final restoredSession = await _repository.restore();

      _session = restoredSession;
      _lastError = null;
    } catch (error) {
      _session = null;
      _lastError = error;
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  Future<String?> sendMobileOtp(String phone) async {
    try { _lastError=null; return await _repository.sendMobileOtp(phone); } catch(e) { _lastError=e; notifyListeners(); return null; }
  }
  Future<OwnerSession?> verifyMobileOtp({required String challengeId, required String code}) async {
    try { final value=await _repository.verifyMobileOtp(challengeId:challengeId, code:code); _session=value; _lastError=null; notifyListeners(); return value; } catch(e) { _lastError=e; notifyListeners(); return null; }
  }

  // ============================================================
  // EMAIL + PASSWORD LOGIN
  // ============================================================

  Future<OwnerSession?> authenticate({
    required String identifier,
    required String password,
  }) async {
    if (_isAuthenticating) {
      return null;
    }

    _isAuthenticating = true;
    _lastError = null;

    notifyListeners();

    try {
      final authenticatedSession = await _repository.login(
        identifier: identifier.trim(),
        password: password,
      );

      _session = authenticatedSession;
      _lastError = null;

      return authenticatedSession;
    } catch (error) {
      _session = null;
      _lastError = error;

      return null;
    } finally {
      _isAuthenticating = false;
      notifyListeners();
    }
  }

  // ============================================================
  // ONBOARDING / REGISTRATION SESSION
  // ============================================================
  //
  // Call this after owner registration returns an OwnerSession.
  //
  // IMPORTANT:
  // This only gives the owner an authenticated onboarding session.
  //
  // It DOES NOT mean that the restaurant is approved.
  //
  // Dashboard access must still depend on:
  //
  // isApproved == true
  //
  // ============================================================

  void setOnboardingSession(OwnerSession session) {
    _session = session;
    _lastError = null;

    notifyListeners();
  }

  // ============================================================
  // REGISTER OWNER (during onboarding)
  // ============================================================
  //
  // Called when the owner fills out the onboarding form and
  // has not yet created an account. Uses the email + password
  // collected in Step 1 to create the owner account and get
  // an onboarding JWT.
  // ============================================================

  Future<OwnerSession?> registerOwner({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    if (_isAuthenticating) {
      return null;
    }

    _isAuthenticating = true;
    _lastError = null;

    notifyListeners();

    try {
      final session = await _repository.registerOwner(
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: email.trim(),
        password: password,
        phoneNumber: phoneNumber,
      );

      _session = session;
      _lastError = null;

      return session;
    } catch (error) {
      _lastError = error;
      return null;
    } finally {
      _isAuthenticating = false;
      notifyListeners();
    }
  }

  // ============================================================
  // SET SESSION
  // ============================================================
  //
  // Generic method for replacing the current owner session.
  // ============================================================

  void setSession(OwnerSession session) {
    _session = session;
    _lastError = null;

    notifyListeners();
  }

  // ============================================================
  // UPDATE SESSION
  // ============================================================
  //
  // Use after receiving refreshed owner / restaurant information
  // from the backend.
  //
  // Example:
  //
  // SUBMITTED -> UNDER_REVIEW -> APPROVED
  //
  // ============================================================

  void updateSession(OwnerSession session) {
    _session = session;
    _lastError = null;

    notifyListeners();
  }

  // ============================================================
  // REMOVE SESSION FROM MEMORY
  // ============================================================

  void clearSession() {
    _session = null;
    _lastError = null;

    notifyListeners();
  }

  // ============================================================
  // CLEAR ERROR
  // ============================================================

  void clearError() {
    if (_lastError == null) {
      return;
    }

    _lastError = null;

    notifyListeners();
  }

  // ============================================================
  // REFRESH / RESTORE CURRENT SESSION
  // ============================================================

  Future<OwnerSession?> refreshSession() async {
    _isRestoring = true;
    _lastError = null;

    notifyListeners();

    try {
      final restoredSession = await _repository.restore();

      _session = restoredSession;
      _lastError = null;

      return restoredSession;
    } catch (error) {
      _lastError = error;

      return null;
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  // ============================================================
  // CHECK WHETHER SERVICE IS ENABLED
  // ============================================================

  bool hasService(BusinessService service) {
    return services.contains(service);
  }

  // ============================================================
  // RESTAURANT SERVICE
  // ============================================================

  bool get restaurantServiceEnabled {
    return services.contains(
      BusinessService.dineIn,
    );
  }

  // ============================================================
  // TAKEAWAY SERVICE
  // ============================================================

  bool get takeawayServiceEnabled {
    return services.contains(
      BusinessService.takeaway,
    );
  }

  // ============================================================
  // DINITICKET SERVICE
  // ============================================================

  bool get diniTicketServiceEnabled {
    return services.contains(
      BusinessService.diniTicket,
    );
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> logout() async {
    _lastError = null;

    try {
      await _repository.logout();
    } catch (error) {
      _lastError = error;
    } finally {
      _session = null;
      _isAuthenticating = false;
      _isRestoring = false;

      notifyListeners();
    }
  }

  // ============================================================
  // CHANGE PASSWORD
  // ============================================================

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final currentToken = token;
    if (currentToken == null || currentToken.trim().isEmpty) {
      return false;
    }

    _lastError = null;
    notifyListeners();

    try {
      await _repository.changePassword(
        token: currentToken,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      
      // Backend revokes all tokens on password change, so we must logout locally.
      await logout();
      return true;
    } catch (error) {
      _lastError = error;
      notifyListeners();
      return false;
    }
  }
}