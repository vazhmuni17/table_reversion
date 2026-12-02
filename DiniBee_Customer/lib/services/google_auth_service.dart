import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../app.dart';
import '../core/app_routes.dart';
import '../core/onboarding_preferences.dart';
import '../data/repositories/auth_repository.dart';
import '../widgets/common_widgets.dart';

class GoogleAuthService {
  GoogleAuthService._();

  static const String clientId =
      String.fromEnvironment('GOOGLE_CLIENT_ID', defaultValue: '');

  static bool _initialized = false;
  static Completer<void>? _initCompleter;
  static StreamSubscription<GoogleSignInAuthenticationEvent>? _eventSubscription;

  static Future<void> ensureInitialized([BuildContext? context]) async {
    if (_initialized) return;
    if (_initCompleter != null) {
      return _initCompleter!.future;
    }

    _initCompleter = Completer<void>();
    try {
      await GoogleSignIn.instance.initialize(
        clientId: kIsWeb ? clientId : null,
        serverClientId: kIsWeb ? null : clientId,
      );
      _initialized = true;

      _eventSubscription?.cancel();
      _eventSubscription = GoogleSignIn.instance.authenticationEvents.listen((event) {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          final targetContext = context ?? globalNavigatorKey.currentContext;
          if (targetContext != null && targetContext.mounted) {
            handleSignInAccount(targetContext, event.user);
          }
        }
      });
      if (_initCompleter != null && !_initCompleter!.isCompleted) {
        _initCompleter!.complete();
      }
    } catch (e) {
      if (e.toString().contains('already been called')) {
        _initialized = true;
        if (_initCompleter != null && !_initCompleter!.isCompleted) {
          _initCompleter!.complete();
        }
      } else {
        if (_initCompleter != null && !_initCompleter!.isCompleted) {
          _initCompleter!.completeError(e);
        }
        debugPrint('Google Sign In initialize error: $e');
      }
    }
  }

  static Future<void>? _activeHandlingFuture;

  static Map<String, dynamic>? _decodeToken(String? token) {
    if (token == null || !token.contains('.')) return null;
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(decoded);
      return map is Map<String, dynamic> ? map : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> handleSignInAccount(BuildContext context, GoogleSignInAccount account) async {
    if (_activeHandlingFuture != null) {
      await _activeHandlingFuture;
      return;
    }
    final completer = Completer<void>();
    _activeHandlingFuture = completer.future;

    try {
      final String? idToken = account.authentication.idToken;
      final jwt = _decodeToken(idToken);

      String email = account.email.trim();
      if (email.isEmpty && jwt != null && jwt['email'] != null) {
        email = jwt['email'].toString().trim();
      }

      String rawName = (account.displayName ?? '').trim();
      if (rawName.isEmpty && jwt != null && jwt['name'] != null) {
        rawName = jwt['name'].toString().trim();
      }

      final names = rawName.isNotEmpty ? rawName.split(' ') : <String>[];
      String firstName = names.isNotEmpty ? names.first : 'Google';
      String lastName = names.length > 1 ? names.sublist(1).join(' ') : 'User';

      if (jwt != null) {
        if (jwt['given_name'] != null && jwt['given_name'].toString().trim().isNotEmpty) {
          firstName = jwt['given_name'].toString().trim();
        }
        if (jwt['family_name'] != null && jwt['family_name'].toString().trim().isNotEmpty) {
          lastName = jwt['family_name'].toString().trim();
        }
      }

      final targetContext = (context.mounted) ? context : globalNavigatorKey.currentContext;
      if (targetContext != null) {
        showBookEatMessage(targetContext, 'Signing in with Google...');
      }

      final result = await AuthRepository().loginWithGoogle(
        idToken: idToken,
        email: email.isNotEmpty ? email : null,
        firstName: firstName,
        lastName: lastName,
      );

      final activeContext = (context.mounted) ? context : globalNavigatorKey.currentContext;
      if (!result.success) {
        if (activeContext != null) {
          showBookEatMessage(activeContext, result.errorMessage ?? 'Google sign-in failed.');
        }
        return;
      }

      final needsCuisineSelection = await OnboardingPreferences.needsCuisineSelection();
      if (activeContext != null) {
        showBookEatMessage(activeContext, 'Signed in as ${email.isNotEmpty ? email : "Google user"}');
      }
      final nav = globalNavigatorKey.currentState;
      if (nav != null) {
        nav.pushNamedAndRemoveUntil(
          needsCuisineSelection ? AppRoutes.cuisines : AppRoutes.home,
          (_) => false,
        );
      } else if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          needsCuisineSelection ? AppRoutes.cuisines : AppRoutes.home,
          (_) => false,
        );
      }
    } finally {
      _activeHandlingFuture = null;
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  static Future<void> triggerNativeSignIn(BuildContext context) async {
    try {
      await ensureInitialized(context);
      if (GoogleSignIn.instance.supportsAuthenticate()) {
        final GoogleSignInAccount account = await GoogleSignIn.instance.authenticate(
          scopeHint: const ['email', 'profile'],
        );
        if (context.mounted) {
          await handleSignInAccount(context, account);
        }
      } else {
        final account = await GoogleSignIn.instance.attemptLightweightAuthentication();
        if (account != null && context.mounted) {
          await handleSignInAccount(context, account);
        }
      }
    } on GoogleSignInException catch (e) {
      final msg = e.description ?? e.toString();
      if (e.code == GoogleSignInExceptionCode.canceled && !msg.toLowerCase().contains('reauth')) {
        return;
      }
      if (context.mounted) {
        if (msg.toLowerCase().contains('reauth') || msg.contains('16')) {
          showBookEatMessage(context, 'Google Sign-In: SHA-1 certificate fingerprint required in Google Cloud Console.');
        } else {
          showBookEatMessage(context, 'Google Sign-In: ${e.description ?? e.code.name}');
        }
      }
    } catch (e) {
      if (context.mounted) {
        showBookEatMessage(context, 'Google Sign-In failed: $e');
      }
    }
  }
}
