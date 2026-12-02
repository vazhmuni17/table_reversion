import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthManager {
  GoogleAuthManager._();

  static const String clientId =
      String.fromEnvironment('GOOGLE_CLIENT_ID', defaultValue: '');

  static bool _initialized = false;
  static Future<void>? _initFuture;
  static bool _listenerAttached = false;
  static String? _lastError;
  static void Function(GoogleSignInAccount account)? _onSignedIn;

  static bool get isInitialized => _initialized;
  static String? get lastError => _lastError;

  /// Ensures GoogleSignIn is initialized exactly once per app session.
  static Future<void> ensureInitialized() async {
    if (_initialized) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }

    final future = _doInitialize();
    _initFuture = future;
    try {
      await future;
    } finally {
      _initFuture = null;
    }
  }

  static Future<void> _doInitialize() async {
    _lastError = null;
    try {
      await GoogleSignIn.instance
          .initialize(
            clientId: kIsWeb ? clientId : null,
            serverClientId: kIsWeb ? null : clientId,
          )
          .timeout(const Duration(seconds: 6));
      _initialized = true;
    } on TimeoutException {
      _lastError =
          'Google Sign-In could not load (accounts.google.com unreachable). Check your internet connection, refresh the page, or use Email / Mobile OTP login.';
      debugPrint('GoogleSignIn.instance.initialize timed out (GSI script unreachable)');
    } catch (e) {
      if (e.toString().contains('already been called')) {
        _initialized = true;
      } else {
        _lastError = e.toString();
        debugPrint('GoogleSignIn.instance.initialize info: $e');
      }
    }
  }

  /// Registers the active handler and attaches the authentication events listener once.
  static void listenToAuthEvents(void Function(GoogleSignInAccount account) onSignedIn) {
    _onSignedIn = onSignedIn;
    if (_listenerAttached) return;
    _listenerAttached = true;
    GoogleSignIn.instance.authenticationEvents.listen(
      (event) {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          _onSignedIn?.call(event.user);
        }
      },
      onError: (Object error) {
        debugPrint('Google auth event error: $error');
      },
    );
  }
}
