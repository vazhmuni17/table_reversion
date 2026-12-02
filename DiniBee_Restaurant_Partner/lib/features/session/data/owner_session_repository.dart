import 'package:dio/dio.dart';

import '../models/owner_session.dart';
import 'owner_auth_api.dart';
import 'owner_session_store.dart';

class OwnerSessionRepository {
  const OwnerSessionRepository({
    required this.api,
    required this.store,
  });

  final OwnerAuthApi api;
  final OwnerSessionStore store;


  // ============================================================
  // RESTORE EXISTING OWNER SESSION
  // ============================================================

  Future<OwnerSession?> restore() async {
    final cached = await store.read();

    // No locally saved owner session.
    if (cached == null) {
      return null;
    }

    // Cached session without JWT cannot be used.
    if (cached.token.trim().isEmpty) {
      await store.clear();
      return null;
    }

    try {
      // Get latest owner information from backend.
      //
      // This is important because restaurant approval may have
      // changed:
      //
      // SUBMITTED
      //     ↓
      // UNDER_REVIEW
      //     ↓
      // APPROVED
      //
      final response = await api.refreshSession(cached);

      final refreshedSession =
          OwnerSession.fromLoginResponse(response);

      // Backend should return a valid token/session.
      if (refreshedSession.token.trim().isEmpty) {
        return cached;
      }

      // Save latest approval status, enabled services,
      // restaurant information and JWT.
      await store.write(refreshedSession);

      return refreshedSession;
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 401) {
        await store.clear();
        return null;
      }
      // Keep the cached authenticated session for network/offline resilience.
      return cached;
    }
  }

  // ============================================================
  // OWNER EMAIL + PASSWORD LOGIN
  // ============================================================

  Future<String> sendMobileOtp(String phoneNumber) async {
    final data=await api.sendMobileOtp(phoneNumber: phoneNumber);
    final id=data['challengeId']?.toString() ?? '';
    if(id.isEmpty) throw StateError('Backend did not return OTP challengeId.');
    return id;
  }

  Future<OwnerSession> verifyMobileOtp({required String challengeId, required String code}) async {
    final response=await api.verifyMobileOtp(challengeId: challengeId, code: code);
    final session=OwnerSession.fromLoginResponse(response);
    await store.write(session);
    return session;
  }

  Future<OwnerSession> login({
    required String identifier,
    required String password,
  }) async {
    final cleanIdentifier = identifier.trim();

    if (cleanIdentifier.isEmpty) {
      throw ArgumentError(
        'Email or mobile number is required.',
      );
    }

    if (password.isEmpty) {
      throw ArgumentError(
        'Password is required.',
      );
    }

    final response = await api.login(
      identifier: cleanIdentifier,
      password: password,
    );

    final session =
        OwnerSession.fromLoginResponse(response);

    if (session.token.trim().isEmpty) {
      throw StateError(
        'Backend login succeeded but no access token '
        'was returned.',
      );
    }

    // Persist login session securely.
    await store.write(session);

    return session;
  }

  // ============================================================
  // SAVE ONBOARDING / REGISTRATION SESSION
  // ============================================================
  //
  // This method is used after the backend creates/registers
  // the owner and returns an authenticated onboarding session.
  //
  // IMPORTANT:
  //
  // This DOES NOT mean that the restaurant is APPROVED.
  //
  // It only gives the owner permission to call protected
  // onboarding APIs such as:
  //
  // POST /owner/restaurants
  // PUT  /owner/restaurants/{id}/...
  // POST /owner/restaurants/{id}/submit
  //
  // Dashboard access must still require APPROVED status.
  // ============================================================

  Future<void> saveOnboardingSession(
    OwnerSession session,
  ) async {
    if (session.token.trim().isEmpty) {
      throw ArgumentError(
        'Cannot save onboarding session because '
        'the access token is empty.',
      );
    }

    await store.write(session);
  }

  // ============================================================
  // REGISTER NEW OWNER
  // ============================================================

  Future<OwnerSession> registerOwner({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    final response = await api.registerOwner(
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim().toLowerCase(),
      password: password,
      phoneNumber: phoneNumber,
    );

    final session = OwnerSession.fromLoginResponse(response);

    if (session.token.trim().isEmpty) {
      throw StateError(
        'Owner registration succeeded but no access token was returned.',
      );
    }

    await store.write(session);

    return session;
  }

  // ============================================================
  // SAVE NORMAL OWNER SESSION
  // ============================================================
  //
  // Can be used whenever the backend returns updated owner
  // information.
  //
  // Example:
  //
  // approvalStatus:
  // SUBMITTED -> UNDER_REVIEW -> APPROVED
  //
  // ============================================================

  Future<void> saveSession(
    OwnerSession session,
  ) async {
    if (session.token.trim().isEmpty) {
      throw ArgumentError(
        'Cannot save owner session because '
        'the access token is empty.',
      );
    }

    await store.write(session);
  }

  // ============================================================
  // CREATE SESSION FROM BACKEND RESPONSE
  // ============================================================
  //
  // Useful for owner registration/onboarding.
  //
  // Example:
  //
  // POST /auth/register/owner
  //
  // Backend response
  //       ↓
  // OwnerSession
  //       ↓
  // Secure storage
  //
  // ============================================================

  Future<OwnerSession> saveFromAuthResponse(
    Map<String, dynamic> response,
  ) async {
    final session =
        OwnerSession.fromLoginResponse(response);

    if (session.token.trim().isEmpty) {
      throw StateError(
        'Authentication response does not contain '
        'a valid access token.',
      );
    }

    await store.write(session);

    return session;
  }

  // ============================================================
  // GET CACHED SESSION
  // ============================================================

  Future<OwnerSession?> getCachedSession() async {
    final session = await store.read();

    if (session == null) {
      return null;
    }

    if (session.token.trim().isEmpty) {
      return null;
    }

    return session;
  }

  // ============================================================
  // CHECK WHETHER A SAVED SESSION EXISTS
  // ============================================================

  Future<bool> hasSavedSession() async {
    final session = await store.read();

    return session != null &&
        session.token.trim().isNotEmpty;
  }

  // ============================================================
  // CLEAR SAVED SESSION
  // ============================================================

  Future<void> clearSession() async {
    await store.clear();
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> logout() async {
    await store.clear();
  }

  // ============================================================
  // CHANGE PASSWORD
  // ============================================================

  Future<void> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  }) async {
    await api.changePassword(
      token: token,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}