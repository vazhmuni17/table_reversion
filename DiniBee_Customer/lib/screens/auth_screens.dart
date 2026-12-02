import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:dio/dio.dart';

import '../app.dart';
import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../core/google_auth_manager.dart';
import '../core/onboarding_preferences.dart';
import '../data/repositories/auth_repository.dart';
import '../widgets/common_widgets.dart';

/// Navigates to [baseRoute] after login/signup succeeds, and immediately pushes
/// [AppRoutes.groupBookingJoin] if the user arrived via a group invite link.
Future<void> _navigateAfterAuthSuccess(
  NavigatorState? navigator, {
  required String baseRoute,
}) async {
  final pendingGroupCode = await GroupInviteDeepLinkStore.consumePendingCode();
  final nav = globalNavigatorKey.currentState ??
      ((navigator != null && navigator.mounted) ? navigator : null);
  if (nav == null) return;

  nav.pushNamedAndRemoveUntil(baseRoute, (_) => false);

  if (pendingGroupCode != null && pendingGroupCode.isNotEmpty) {
    nav.pushNamed(
      AppRoutes.groupBookingJoin,
      arguments: pendingGroupCode,
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? Colors.black : Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned.fill(
            child: Image.asset(
              'assets/images/welcome_full_backdrop.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 52).clamp(0.0, double.infinity),
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        children: <Widget>[
                          const SizedBox(height: 12),
                          const BrandMark(centered: true),
                          const SizedBox(height: 14),
                          Text(
                            'Dine So Fine',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 15,
                              height: 1.35,
                              fontWeight: FontWeight.w400,
                              color: dark
                                  ? Colors.white70
                                  : const Color(0xFF5A5C60),
                            ),
                          ),
                          const Spacer(),
                          Image.asset(
                            'assets/images/plat.png',
                            width: double.infinity,
                            height: 260,
                            fit: BoxFit.contain,
                          ),
                          const Spacer(),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: () =>
                                  Navigator.pushNamed(context, AppRoutes.login),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.gold,
                                foregroundColor: const Color(0xFF1E1500),
                                elevation: 3,
                                shadowColor: AppColors.gold.withValues(alpha: 0.35),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                textStyle: const TextStyle(
                                  fontFamily: 'BookEatSans',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              child: const Text('GET STARTED'),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const _OrDivider(),
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                'Already have an account? ',
                                style: TextStyle(
                                  fontFamily: 'BookEatSans',
                                  fontSize: 13.5,
                                  color: dark
                                      ? Colors.white70
                                      : const Color(0xFF6B6E74),
                                ),
                              ),
                              GestureDetector(
                                onTap: () =>
                                    Navigator.pushNamed(context, AppRoutes.login),
                                child: const Text(
                                  'Login',
                                  style: TextStyle(
                                    fontFamily: 'BookEatSans',
                                    color: AppColors.gold,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscure = true;
  bool _isOtpMode = false;
  bool _isLoggingIn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureGoogleSignInInitialized(context, createIfMissing: false);
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isNumericPhone(String text) {
    final clean = text.replaceAll(RegExp(r'[\s\-\+\(\)]'), '');
    return clean.isNotEmpty && RegExp(r'^\d{7,15}$').hasMatch(clean);
  }

  Future<void> _handleLogin() async {
    if (_isLoggingIn) return;
    final input = _identifierController.text.trim();

    if (_isOtpMode) {
      if (!_isNumericPhone(input)) {
        showBookEatMessage(context, 'Enter a valid mobile number.');
        return;
      }
      setState(() => _isLoggingIn = true);
      try {
        final challenge = await AuthRepository().sendMobileOtp(input);
        if (!mounted) return;
        await _showOtpVerificationSheet(input, challenge);
      } catch (e) {
        if (mounted) {
          showBookEatMessage(context, e.toString().replaceFirst('Exception: ', ''));
        }
      } finally {
        if (mounted) setState(() => _isLoggingIn = false);
      }
      return;
    }

    await _login();
  }

  Future<void> _showOtpVerificationSheet(
    String phone,
    MobileOtpChallenge initialChallenge,
  ) async {
    final otpControllers = List.generate(4, (_) => TextEditingController());
    final focusNodes = List.generate(4, (_) => FocusNode());
    var challenge = initialChallenge;
    var verifying = false;
    var resending = false;
    var countdown = 60;
    Timer? countdownTimer;
    bool timerStarted = false;

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) {
          final dark = Theme.of(sheetContext).brightness == Brightness.dark;
          return StatefulBuilder(
            builder: (sheetContext, setSheetState) {
              if (!timerStarted) {
                timerStarted = true;
                countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
                  if (countdown > 0) {
                    setSheetState(() => countdown--);
                  } else {
                    t.cancel();
                  }
                });
              }
              return Container(
                padding: EdgeInsets.fromLTRB(
                  24, 20, 24, MediaQuery.of(sheetContext).viewInsets.bottom + 24,
                ),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1B1C22) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42, height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.sms_outlined, color: AppColors.goldDeep, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Enter OTP Code', style: TextStyle(
                            fontFamily: 'BookEatSans', fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: dark ? Colors.white : const Color(0xFF1E1500),
                          )),
                          const SizedBox(height: 2),
                          Text('Sent to $phone', style: TextStyle(
                            fontFamily: 'BookEatSans', fontSize: 12.5,
                            color: dark ? Colors.white70 : const Color(0xFF6B6E74),
                          )),
                        ],
                      )),
                    ]),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(4, (index) => SizedBox(
                        width: 58, height: 58,
                        child: TextField(
                          controller: otpControllers[index],
                          focusNode: focusNodes[index],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 1,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800,
                            color: dark ? Colors.white : Colors.black87),
                          decoration: InputDecoration(
                            counterText: '', filled: true,
                            fillColor: dark ? const Color(0xFF2A2B32) : const Color(0xFFF5F6F8),
                            contentPadding: EdgeInsets.zero,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColors.gold, width: 2),
                            ),
                          ),
                          onChanged: (value) {
                            if (value.isNotEmpty && index < 3) focusNodes[index + 1].requestFocus();
                            if (value.isEmpty && index > 0) focusNodes[index - 1].requestFocus();
                          },
                        ),
                      )),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: (resending || countdown > 0) ? null : () async {
                          setSheetState(() => resending = true);
                          try {
                            challenge = await AuthRepository().sendMobileOtp(phone);
                            for (final c in otpControllers) { c.clear(); }
                            countdown = 60;
                            countdownTimer?.cancel();
                            countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
                              if (countdown > 0) {
                                setSheetState(() => countdown--);
                              } else {
                                t.cancel();
                              }
                            });
                            if (sheetContext.mounted) showBookEatMessage(sheetContext, 'A new OTP has been sent.');
                          } catch (e) {
                            if (sheetContext.mounted) {
                              final msg = e.toString().replaceFirst('Exception: ', '');
                              showBookEatMessage(sheetContext, msg.contains('429') ? 'Please wait 60 seconds before requesting another OTP.' : msg);
                            }
                          } finally {
                            if (sheetContext.mounted) setSheetState(() => resending = false);
                          }
                        },
                        child: Text(
                          resending
                              ? 'Sending...'
                              : countdown > 0
                                  ? 'Resend in ${countdown}s'
                                  : 'Resend Code',
                          style: TextStyle(
                            color: (resending || countdown > 0) ? Colors.grey : AppColors.goldDeep,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity, height: 50,
                      child: ElevatedButton(
                        onPressed: verifying ? null : () async {
                          final code = otpControllers.map((c) => c.text).join();
                          if (!RegExp(r'^\d{4}$').hasMatch(code)) {
                            showBookEatMessage(sheetContext, 'Enter the 4-digit OTP.');
                            return;
                          }
                          setSheetState(() => verifying = true);
                          final result = await AuthRepository().verifyMobileOtp(challenge.challengeId, code);
                          if (!sheetContext.mounted) return;
                          if (!result.success) {
                            setSheetState(() => verifying = false);
                            showBookEatMessage(sheetContext, result.errorMessage ?? 'OTP verification failed.');
                            return;
                          }
                          Navigator.pop(sheetContext);
                          if (!mounted) return;
                          final nav = Navigator.of(context);
                          final needsCuisineSelection = await OnboardingPreferences.needsCuisineSelection();
                          if (!mounted) return;
                          await _navigateAfterAuthSuccess(
                            nav,
                            baseRoute: needsCuisineSelection ? AppRoutes.cuisines : AppRoutes.home,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: const Color(0xFF1E1500),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: verifying
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Color(0xFF1E1500)))
                            : const Text('VERIFY & LOGIN', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    } finally {
      countdownTimer?.cancel();
      for (final c in otpControllers) { c.dispose(); }
      for (final f in focusNodes) { f.dispose(); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: _AuthBackdrop(
        mode: AuthBackdropMode.login,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Transform.translate(
                      offset: const Offset(0, -12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Center(child: BrandMark(centered: true)),
                          const SizedBox(height: 6),
                          Center(
                            child: Text(
                              'Dine so fine',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w500,
                                    color: Theme.of(context).textTheme.bodySmall?.color,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Welcome back!',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Login to continue your delicious journey',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    // Login Mode Toggle (Email/Password vs Mobile OTP)
                    Container(
                      height: 44,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF26272F) : const Color(0xFFF0F1F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _isOtpMode = false),
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: !_isOtpMode
                                      ? (dark ? const Color(0xFF383944) : Colors.white)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                  boxShadow: !_isOtpMode
                                      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)]
                                      : null,
                                ),
                                child: Text(
                                  'Password Login',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: !_isOtpMode ? FontWeight.w800 : FontWeight.w500,
                                    color: !_isOtpMode
                                        ? AppColors.goldDeep
                                        : (dark ? Colors.white60 : Colors.black54),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _isOtpMode = true),
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _isOtpMode
                                      ? (dark ? const Color(0xFF383944) : Colors.white)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                  boxShadow: _isOtpMode
                                      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)]
                                      : null,
                                ),
                                child: Text(
                                  'Mobile OTP Login',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: _isOtpMode ? FontWeight.w800 : FontWeight.w500,
                                    color: _isOtpMode
                                        ? AppColors.goldDeep
                                        : (dark ? Colors.white60 : Colors.black54),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _identifierController,
                      keyboardType: _isOtpMode ? TextInputType.phone : TextInputType.emailAddress,
                      decoration: InputDecoration(
                        hintText: _isOtpMode ? 'Mobile Phone Number' : 'Email Address',
                        prefixIcon: Icon(
                          _isOtpMode ? Icons.phone_iphone_rounded : Icons.person_outline_rounded,
                          color: AppColors.goldDeep,
                        ),
                      ),
                    ),
                    if (!_isOtpMode) ...[
                      const SizedBox(height: 14),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.goldDeep),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppColors.goldDeep,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => showBookEatMessage(
                            context,
                            'Password reset link will be sent to your email.',
                          ),
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ] else
                      const SizedBox(height: 18),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoggingIn ? null : _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: const Color(0xFF1E1500),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'BookEatSans',
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: 0.6,
                          ),
                        ),
                        child: _isLoggingIn
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Color(0xFF1E1500),
                                ),
                              )
                            : Text(_isOtpMode ? 'GET OTP & LOGIN' : 'LOGIN'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const _OrDivider(),
                    const SizedBox(height: 20),
                    const _LoginSocialCards(),
                    const SizedBox(height: 28),
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            "Don't have an account? ",
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pushNamed(context, AppRoutes.signUp),
                            child: const Text(
                              'Sign up',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.goldDeep,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    const _LoginLegalFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _login() async {
    if (_isLoggingIn) return;

    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || (!_isOtpMode && password.isEmpty)) {
      showBookEatMessage(context, 'Please enter your credentials.');
      return;
    }

    setState(() => _isLoggingIn = true);
    final nav = Navigator.of(context);

    try {
      final result = await AuthRepository().login(identifier, password);

      if (!mounted) return;

      if (!result.success) {
        showBookEatMessage(
            context, result.errorMessage ?? 'Login failed. Please check your credentials.');
        return;
      }

      final needsCuisineSelection = await OnboardingPreferences.needsCuisineSelection();
      if (!mounted) return;
      await _navigateAfterAuthSuccess(
        nav,
        baseRoute: needsCuisineSelection ? AppRoutes.cuisines : AppRoutes.home,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingIn = false);
      }
    }
  }
}

class _LoginLegalFooter extends StatelessWidget {
  const _LoginLegalFooter();

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? Colors.white60
        : const Color(0xFF777A80);
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '© 2026 DiniBee. All rights reserved.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'BookEatSans',
                fontSize: 11.5,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: muted,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'DiniBee is a brand of Dealit Technologies Private Limited.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'BookEatSans',
                fontSize: 10.5,
                height: 1.35,
                color: muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _passwordHidden = true;
  bool _confirmHidden = true;
  bool _accepted = false;
  bool _isSubmitting = false;
  String _countryCode = '+91';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureGoogleSignInInitialized(context, createIfMissing: true);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _AuthBackdrop(
        mode: AuthBackdropMode.signUp,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const Expanded(child: SizedBox()),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Center(child: BrandMark(compact: true, centered: true)),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        'Make your table reservation\neasily in few clicks',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              height: 1.25,
                            ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text('Create your account',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            )),
                    const SizedBox(height: 3),
                    Text('Sign up to get started',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline_rounded,
                            color: AppColors.goldDeep),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'Email Address',
                        prefixIcon: Icon(Icons.mail_outline_rounded,
                            color: AppColors.goldDeep),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        hintText: 'Phone Number',
                        prefixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const SizedBox(width: 12),
                            const Icon(Icons.phone_outlined,
                                color: AppColors.goldDeep, size: 20),
                            const SizedBox(width: 4),
                            PopupMenuButton<String>(
                              initialValue: _countryCode,
                              tooltip: 'Select country code',
                              onSelected: (String code) {
                                setState(() {
                                  _countryCode = code;
                                });
                              },
                              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                                const PopupMenuItem(value: '+91', child: Text('🇮🇳 +91 (India)')),
                                const PopupMenuItem(value: '+1', child: Text('🇺🇸 +1 (US/Canada)')),
                                const PopupMenuItem(value: '+44', child: Text('🇬🇧 +44 (UK)')),
                                const PopupMenuItem(value: '+971', child: Text('🇦🇪 +971 (UAE)')),
                                const PopupMenuItem(value: '+65', child: Text('🇸🇬 +65 (Singapore)')),
                                const PopupMenuItem(value: '+61', child: Text('🇦🇺 +61 (Australia)')),
                              ],
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8.0),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _countryCode,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700, fontSize: 13),
                                    ),
                                    const Icon(Icons.keyboard_arrow_down_rounded,
                                        size: 18, color: AppColors.goldDeep),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const SizedBox(
                              height: 20,
                              child: VerticalDivider(width: 1, thickness: 1),
                            ),
                            const SizedBox(width: 10),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: _passwordHidden,
                      decoration: InputDecoration(
                        hintText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded,
                            color: AppColors.goldDeep),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                              () => _passwordHidden = !_passwordHidden),
                          icon: Icon(
                            _passwordHidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.goldDeep,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _confirmController,
                      obscureText: _confirmHidden,
                      decoration: InputDecoration(
                        hintText: 'Confirm Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded,
                            color: AppColors.goldDeep),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _confirmHidden = !_confirmHidden),
                          icon: Icon(
                            _confirmHidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.goldDeep,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: _accepted,
                            activeColor: AppColors.gold,
                            onChanged: (value) =>
                                setState(() => _accepted = value ?? false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text.rich(
                            const TextSpan(
                              text: 'I agree to the ',
                              children: <InlineSpan>[
                                TextSpan(
                                  text: 'Terms of Service',
                                  style: TextStyle(
                                      color: AppColors.goldDeep,
                                      fontWeight: FontWeight.w700),
                                ),
                                TextSpan(text: ' and '),
                                TextSpan(
                                  text: 'Privacy Policy',
                                  style: TextStyle(
                                      color: AppColors.goldDeep,
                                      fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _signUp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: const Color(0xFF1E1500),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: 0.6,
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Color(0xFF1E1500),
                                ),
                              )
                            : const Text('SIGN UP'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _OrDivider(),
                    const SizedBox(height: 16),
                    const _SignUpSocialButtons(),
                    const SizedBox(height: 18),
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            'Already have an account? ',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pushReplacementNamed(
                                context, AppRoutes.login),
                            child: const Text(
                              'Login',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.goldDeep,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _LoginLegalFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _signUp() async {
    if (_isSubmitting) return;

    if (!_accepted) {
      showBookEatMessage(context, 'Please accept the terms to continue.');
      return;
    }
    final rawName = _nameController.text.trim();
    final email = _emailController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (rawName.isEmpty || email.isEmpty || rawPhone.isEmpty || password.isEmpty) {
      showBookEatMessage(context, 'Please fill in all fields.');
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      showBookEatMessage(context, 'Please enter a valid email address.');
      return;
    }

    if (password.length < 8) {
      showBookEatMessage(context, 'Password must be at least 8 characters long.');
      return;
    }

    if (password != confirm) {
      showBookEatMessage(context, 'Passwords do not match.');
      return;
    }

    // Name splitting: ensure lastName is never blank (backend requires @NotBlank)
    final nameTokens = rawName.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final firstName = nameTokens.isNotEmpty ? nameTokens.first : rawName;
    final lastName = nameTokens.length > 1 ? nameTokens.sublist(1).join(' ') : firstName;

    // Strict E.164 phone formatting (^\+[1-9][0-9]{7,14}$)
    final digitsOnly = rawPhone.replaceAll(RegExp(r'\D'), '');
    String e164Phone;
    if (rawPhone.startsWith('+')) {
      e164Phone = '+$digitsOnly';
    } else {
      final cleanDigits = digitsOnly.startsWith('0') ? digitsOnly.replaceFirst(RegExp(r'^0+'), '') : digitsOnly;
      final codeDigits = _countryCode.replaceAll(RegExp(r'\D'), '');
      e164Phone = '+$codeDigits$cleanDigits';
    }

    final phoneRegex = RegExp(r'^\+[1-9][0-9]{7,14}$');
    if (!phoneRegex.hasMatch(e164Phone)) {
      showBookEatMessage(context, 'Please enter a valid phone number (e.g. +91 9876543210).');
      return;
    }

    setState(() => _isSubmitting = true);
    final nav = Navigator.of(context);

    try {
      final result = await AuthRepository().register(firstName, lastName, email, e164Phone, password);

      if (!mounted) return;

      if (!result.success) {
        showBookEatMessage(context, result.errorMessage ?? 'Registration failed. Please check your details.');
        return;
      }

      await OnboardingPreferences.startNewUserOnboarding();
      if (!mounted) return;
      await _navigateAfterAuthSuccess(
        nav,
        baseRoute: AppRoutes.cuisines,
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}

enum AuthBackdropMode { welcome, login, signUp }

class _AuthBackdrop extends StatelessWidget {
  const _AuthBackdrop({
    required this.child,
    this.mode = AuthBackdropMode.login,
  });

  final Widget child;
  final AuthBackdropMode mode;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? Colors.black : Colors.white,
          ),
        ),
        Positioned.fill(
          child: Image.asset(
            mode == AuthBackdropMode.welcome
                ? 'assets/images/welcome_full_backdrop.png'
                : 'assets/images/login_full_backdrop.png',
            fit: BoxFit.cover,
          ),
        ),
        if (dark && mode != AuthBackdropMode.welcome)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.60),
            ),
          ),
        child,
      ],
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final lineColor = dark ? const Color(0xFF2C2F34) : const Color(0xFFE2DFD7);
    final textColor = dark ? const Color(0xFF7A7D84) : const Color(0xFF8C8F96);

    return Row(
      children: <Widget>[
        Expanded(child: Container(height: 1, color: lineColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'OR',
            style: TextStyle(
              fontFamily: 'BookEatSans',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Expanded(child: Container(height: 1, color: lineColor)),
      ],
    );
  }
}

bool _isGoogleSigningIn = false;
bool _googleCreateIfMissing = true;
Future<void>? _activeGoogleSignInFuture;

Future<void> _ensureGoogleSignInInitialized(
  BuildContext? context, {
  bool createIfMissing = true,
}) async {
  _googleCreateIfMissing = createIfMissing;
  final messenger = context != null ? ScaffoldMessenger.maybeOf(context) : null;
  final navigator = context != null ? Navigator.maybeOf(context) : null;
  await GoogleAuthManager.ensureInitialized();
  GoogleAuthManager.listenToAuthEvents((account) {
    _handleGoogleAccount(
      account,
      messenger: messenger,
      navigator: navigator,
      createIfMissing: _googleCreateIfMissing,
    );
  });
}

Map<String, dynamic>? _decodeGoogleIdToken(String? token) {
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

(String firstName, String lastName) _splitGoogleDisplayName(String? rawName) {
  final trimmed = (rawName ?? '').trim();
  if (trimmed.isEmpty) return ('Google', 'User');
  final parts = trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return ('Google', 'User');
  final first = parts.first;
  final last = parts.length > 1 ? parts.sublist(1).join(' ') : 'User';
  return (first, last);
}

Future<Map<String, String>?> _fetchGoogleUserInfoFromAccessToken(String accessToken) async {
  final dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
  ));

  try {
    final res = await dio.get(
      'https://www.googleapis.com/oauth2/v3/userinfo',
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );
    if (res.statusCode == 200 && res.data is Map) {
      final data = res.data as Map;
      final email = (data['email'] ?? '').toString().trim();
      var firstName = (data['given_name'] ?? '').toString().trim();
      var lastName = (data['family_name'] ?? '').toString().trim();
      if (firstName.isEmpty || lastName.isEmpty) {
        final split = _splitGoogleDisplayName(data['name']?.toString());
        if (firstName.isEmpty) firstName = split.$1;
        if (lastName.isEmpty) lastName = split.$2;
      }
      if (email.isNotEmpty) {
        return {
          'email': email,
          'firstName': firstName.isNotEmpty ? firstName : 'Google',
          'lastName': lastName.isNotEmpty ? lastName : 'User',
        };
      }
    }
  } catch (e) {
    debugPrint('Google userinfo lookup failed: $e');
  }

  try {
    final tokenRes = await dio.get(
      'https://oauth2.googleapis.com/tokeninfo',
      queryParameters: {'access_token': accessToken},
    );
    if (tokenRes.statusCode == 200 && tokenRes.data is Map) {
      final data = tokenRes.data as Map;
      final email = (data['email'] ?? '').toString().trim();
      if (email.isNotEmpty) {
        return {
          'email': email,
          'firstName': 'Google',
          'lastName': 'User',
        };
      }
    }
  } catch (e) {
    debugPrint('Google tokeninfo lookup failed: $e');
  }

  return const {};
}

void _showGoogleSnack(ScaffoldMessengerState? messenger, String message) {
  final target = (messenger != null && messenger.mounted)
      ? messenger
      : globalScaffoldMessengerKey.currentState;
  if (target == null) return;
  target.hideCurrentSnackBar();
  target.showSnackBar(SnackBar(content: Text(message)));
}

void _showNoAccountDialog(
  NavigatorState? navigator,
  ScaffoldMessengerState? messenger,
  String displayEmail,
  String promptMessage,
) {
  final dialogContext = (navigator != null && navigator.mounted)
      ? navigator.context
      : globalNavigatorKey.currentContext;
  if (dialogContext == null) {
    final snackTarget = (messenger != null && messenger.mounted)
        ? messenger
        : globalScaffoldMessengerKey.currentState;
    snackTarget?.showSnackBar(
      SnackBar(
        content: Text(promptMessage),
        action: SnackBarAction(
          label: 'Sign Up',
          onPressed: () {
            final nav = globalNavigatorKey.currentState ??
                ((navigator != null && navigator.mounted) ? navigator : null);
            nav?.pushNamed(AppRoutes.signUp);
          },
        ),
      ),
    );
    return;
  }

  unawaited(
    showDialog<void>(
      context: dialogContext,
      builder: (ctx) => AlertDialog(
        title: const Text('No Account Found'),
        content: Text(
          'No DiniBee account found for $displayEmail.\nPlease go to Sign Up to create your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              final nav = globalNavigatorKey.currentState ??
                  ((navigator != null && navigator.mounted) ? navigator : null);
              nav?.pushNamed(AppRoutes.signUp);
            },
            child: const Text('Go to Sign Up'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _completeGoogleLogin({
  ScaffoldMessengerState? messenger,
  NavigatorState? navigator,
  String? idToken,
  String? email,
  required String firstName,
  required String lastName,
  bool createIfMissing = true,
}) async {
  if (_activeGoogleSignInFuture != null) {
    await _activeGoogleSignInFuture;
    return;
  }
  final completer = Completer<void>();
  _activeGoogleSignInFuture = completer.future;

  try {
    final cleanEmail = (email ?? '').trim();
    final cleanIdToken = (idToken ?? '').trim();

    if (cleanEmail.isEmpty && cleanIdToken.isEmpty) {
      _showGoogleSnack(
        messenger,
        'Google did not return an email address for this account. Please try again.',
      );
      return;
    }

    _showGoogleSnack(messenger, 'Signing in with Google...');

    final result = await AuthRepository().loginWithGoogle(
      idToken: cleanIdToken.isNotEmpty ? cleanIdToken : null,
      email: cleanEmail.isNotEmpty ? cleanEmail : null,
      firstName: firstName,
      lastName: lastName,
      createIfMissing: createIfMissing,
    );

    if (!result.success) {
      if (result.accountNotFound) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}

        final snackTarget = (messenger != null && messenger.mounted)
            ? messenger
            : globalScaffoldMessengerKey.currentState;
        snackTarget?.hideCurrentSnackBar();

        final displayEmail = cleanEmail.isNotEmpty ? cleanEmail : 'this Google account';
        final promptMessage =
            result.errorMessage ??
            'No account found for $displayEmail. Please go to Sign Up.';

        _showNoAccountDialog(navigator, messenger, displayEmail, promptMessage);
        return;
      }

      _showGoogleSnack(
        messenger,
        result.errorMessage ?? 'Google sign-in failed. Please try again.',
      );
      return;
    }

    final needsCuisineSelection = await OnboardingPreferences.needsCuisineSelection();
    _showGoogleSnack(
      messenger,
      'Signed in as ${cleanEmail.isNotEmpty ? cleanEmail : "Google user"}',
    );

    final route = needsCuisineSelection ? AppRoutes.cuisines : AppRoutes.home;
    await _navigateAfterAuthSuccess(
      navigator,
      baseRoute: route,
    );
  } finally {
    _activeGoogleSignInFuture = null;
    if (!completer.isCompleted) {
      completer.complete();
    }
  }
}

Future<void> _handleGoogleAccount(
  GoogleSignInAccount account, {
  ScaffoldMessengerState? messenger,
  NavigatorState? navigator,
  bool createIfMissing = true,
}) async {
  final String? idToken = account.authentication.idToken;
  final jwt = _decodeGoogleIdToken(idToken);

  String email = account.email.trim();
  if (email.isEmpty && jwt != null && jwt['email'] != null) {
    email = jwt['email'].toString().trim();
  }
  if (email.isEmpty && account.id.contains('@')) {
    email = account.id.trim();
  }

  String rawName = (account.displayName ?? '').trim();
  if (rawName.isEmpty && jwt != null && jwt['name'] != null) {
    rawName = jwt['name'].toString().trim();
  }

  var (firstName, lastName) = _splitGoogleDisplayName(rawName);
  if (jwt != null) {
    if (jwt['given_name'] != null && jwt['given_name'].toString().trim().isNotEmpty) {
      firstName = jwt['given_name'].toString().trim();
    }
    if (jwt['family_name'] != null && jwt['family_name'].toString().trim().isNotEmpty) {
      lastName = jwt['family_name'].toString().trim();
    }
  }

  String? fallbackAccessToken;
  if (email.isEmpty && (idToken == null || idToken.trim().isEmpty)) {
    try {
      final authz = await account.authorizationClient.authorizeScopes(['email', 'profile']);
      final token = authz.accessToken;
      if (token.isNotEmpty) {
        fallbackAccessToken = token;
        final profile = await _fetchGoogleUserInfoFromAccessToken(token);
        if (profile != null && profile['email'] != null && profile['email']!.isNotEmpty) {
          email = profile['email']!;
          firstName = profile['firstName'] ?? firstName;
          lastName = profile['lastName'] ?? lastName;
        }
      }
    } catch (e) {
      debugPrint('Google account authorizeScopes fallback error: $e');
    }
  }

  await _completeGoogleLogin(
    messenger: messenger,
    navigator: navigator,
    idToken: idToken ?? (email.isEmpty ? fallbackAccessToken : null),
    email: email.isNotEmpty ? email : null,
    firstName: firstName,
    lastName: lastName,
    createIfMissing: createIfMissing,
  );
}

Future<bool> _tryGoogleScopeAuthorizationSignIn({
  ScaffoldMessengerState? messenger,
  NavigatorState? navigator,
  bool createIfMissing = true,
}) async {
  final authz = await GoogleSignIn.instance.authorizationClient.authorizeScopes(['email', 'profile']);
  final token = authz.accessToken.trim();
  if (token.isEmpty) {
    return false;
  }

  final profile = await _fetchGoogleUserInfoFromAccessToken(token);
  final email = (profile?['email'] ?? '').trim();
  final firstName = (profile?['firstName'] ?? '').trim().isNotEmpty ? profile!['firstName']! : 'Google';
  final lastName = (profile?['lastName'] ?? '').trim().isNotEmpty ? profile!['lastName']! : 'User';

  await _completeGoogleLogin(
    messenger: messenger,
    navigator: navigator,
    idToken: email.isEmpty ? token : null,
    email: email.isNotEmpty ? email : null,
    firstName: firstName,
    lastName: lastName,
    createIfMissing: createIfMissing,
  );
  return true;
}

const MethodChannel _androidAuthChannel = MethodChannel('tech.dinibee/auth');

enum _LegacyGoogleOutcome { succeeded, canceled, failed }

bool _isGoogleCancelException(Object error) {
  if (error is GoogleSignInException) {
    final msg = (error.description ?? '').toLowerCase();
    return error.code == GoogleSignInExceptionCode.canceled && !msg.contains('reauth');
  }
  if (error is PlatformException) {
    if (error.code == 'LEGACY_GOOGLE_12501' || error.code == 'LEGACY_GOOGLE_13') {
      return true;
    }
  }
  final s = error.toString().toLowerCase();
  return (s.contains('canceled') ||
          s.contains('cancelled') ||
          s.contains('popup_closed') ||
          s.contains('user_closed')) &&
      !s.contains('reauth');
}

String _describeGoogleError(Object error) {
  if (error is GoogleSignInException) {
    final desc = (error.description ?? '').trim();
    return desc.isNotEmpty ? '${error.code.name}: $desc' : error.code.name;
  }
  if (error is PlatformException) {
    final msg = (error.message ?? '').trim();
    return msg.isNotEmpty ? '${error.code}: $msg' : error.code;
  }
  return error.toString();
}

Future<({
  _LegacyGoogleOutcome outcome,
  Object? error,
})> _tryLegacyAndroidGoogleSignIn({
  ScaffoldMessengerState? messenger,
  NavigatorState? navigator,
  bool createIfMissing = true,
}) async {
  Future<Map<String, dynamic>?> invokeLegacy(String? serverClientId) {
    return _androidAuthChannel.invokeMapMethod<String, dynamic>(
      'signInLegacy',
      <String, dynamic>{
        if (serverClientId != null && serverClientId.isNotEmpty)
          'serverClientId': serverClientId,
      },
    );
  }

  Map<String, dynamic>? payload;
  Object? legacyError;

  try {
    payload = await invokeLegacy(GoogleAuthManager.clientId);
  } on PlatformException catch (e) {
    if (_isGoogleCancelException(e)) {
      return (outcome: _LegacyGoogleOutcome.canceled, error: null);
    }
    legacyError = e;
    debugPrint('Legacy Android Google Sign-In (with serverClientId) failed: $e');

    // If Play Services rejected the cross-project serverClientId (10 / 12500),
    // retry email+profile Android OAuth sign-in without serverClientId.
    if (e.code == 'LEGACY_GOOGLE_10' || e.code == 'LEGACY_GOOGLE_12500') {
      try {
        payload = await invokeLegacy(null);
        legacyError = null;
      } on PlatformException catch (retryErr) {
        if (_isGoogleCancelException(retryErr)) {
          return (outcome: _LegacyGoogleOutcome.canceled, error: null);
        }
        legacyError = retryErr;
        debugPrint('Legacy Android Google Sign-In (email-only) failed: $retryErr');
      } catch (retryErr) {
        legacyError = retryErr;
      }
    }
  } catch (e) {
    legacyError = e;
    debugPrint('Legacy Android Google Sign-In error: $e');
  }

  if (payload == null) {
    return (outcome: _LegacyGoogleOutcome.failed, error: legacyError);
  }

  final idToken = (payload['idToken'] ?? '').toString().trim();
  final email = (payload['email'] ?? '').toString().trim();
  var firstName = (payload['firstName'] ?? '').toString().trim();
  var lastName = (payload['lastName'] ?? '').toString().trim();
  if (firstName.isEmpty || lastName.isEmpty) {
    final split = _splitGoogleDisplayName(payload['displayName']?.toString());
    if (firstName.isEmpty) firstName = split.$1;
    if (lastName.isEmpty) lastName = split.$2;
  }

  if (email.isEmpty && idToken.isEmpty) {
    return (
      outcome: _LegacyGoogleOutcome.failed,
      error: Exception('Google Sign-In returned an empty account payload.'),
    );
  }

  await _completeGoogleLogin(
    messenger: messenger,
    navigator: navigator,
    idToken: idToken.isNotEmpty ? idToken : null,
    email: email.isNotEmpty ? email : null,
    firstName: firstName,
    lastName: lastName,
    createIfMissing: createIfMissing,
  );
  return (outcome: _LegacyGoogleOutcome.succeeded, error: null);
}

Future<Map<String, String>> _readAndroidSigningInfo() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return const {};
  }
  try {
    final info = await _androidAuthChannel.invokeMapMethod<String, dynamic>('getSigningInfo');
    if (info == null) return const {};
    return {
      'packageName': (info['packageName'] ?? '').toString().trim(),
      'sha1': (info['sha1'] ?? '').toString().trim(),
    };
  } catch (_) {
    return const {};
  }
}

void _showGoogleSignInError(
  ScaffoldMessengerState? messenger,
  NavigatorState? navigator,
  Object error, {
  Object? secondaryError,
  Map<String, String> signingInfo = const {},
}) {
  final raw = _describeGoogleError(error);
  final secondaryRaw = secondaryError != null ? _describeGoogleError(secondaryError) : '';
  final combinedLower = '$raw $secondaryRaw'.toLowerCase();
  final isConfigCode = (error is GoogleSignInException &&
          (error.code == GoogleSignInExceptionCode.providerConfigurationError ||
              error.code == GoogleSignInExceptionCode.clientConfigurationError)) ||
      (error is PlatformException &&
          (error.code == 'LEGACY_GOOGLE_10' || error.code == 'LEGACY_GOOGLE_12500'));
  final hasDeveloperErrorCode =
      RegExp(r'(^|\D)(10|16|28444|12500)(\D|$)').hasMatch(combinedLower);

  if (combinedLower.contains('origin_mismatch')) {
    _showGoogleSnack(
      messenger,
      'Google Sign-In domain is not authorized for ${Uri.base.origin}. Use dinibee.tech or add this origin in Google Cloud Console.',
    );
    return;
  }

  if (!kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      (isConfigCode ||
          hasDeveloperErrorCode ||
          combinedLower.contains('reauth') ||
          combinedLower.contains('developer console') ||
          combinedLower.contains('providerconfiguration') ||
          combinedLower.contains('provider configuration') ||
          combinedLower.contains('clientconfiguration'))) {
    final pkg = (signingInfo['packageName'] ?? '').isNotEmpty
        ? signingInfo['packageName']!
        : 'tech.dinibee.customer';
    final sha1 = signingInfo['sha1'] ?? '';

    final dialogContext = globalNavigatorKey.currentContext ??
        ((navigator != null && navigator.mounted) ? navigator.context : null);
    if (dialogContext != null) {
      unawaited(
        showDialog<void>(
          context: dialogContext,
          builder: (ctx) => AlertDialog(
            title: const Text('Google Sign-In Setup Details'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Google Error: $raw'),
                  if (secondaryRaw.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Fallback Error: $secondaryRaw'),
                  ],
                  const SizedBox(height: 12),
                  SelectableText('Package: $pkg'),
                  if (sha1.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    SelectableText('Active APK SHA-1:\n$sha1'),
                  ],
                  const SizedBox(height: 6),
                  const SelectableText(
                    'Google Cloud Project Client ID:\n${GoogleAuthManager.clientId}',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Checklist:\n'
                    '1. Add this exact Package & Active APK SHA-1 under the SAME Google Cloud Project as the Client ID above.\n'
                    '2. Set OAuth Consent Screen to Published (or add this email under Test users).\n'
                    '3. If the error mentions [16] / reauth, clear Google Play Services storage/cache on this device.',
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
            actions: [
              if (sha1.isNotEmpty)
                TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: sha1));
                    _showGoogleSnack(messenger, 'Copied APK SHA-1 to clipboard.');
                  },
                  child: const Text('Copy SHA-1'),
                ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      );
      return;
    }

    final shaNote = sha1.isNotEmpty ? ' | SHA-1: $sha1' : '';
    _showGoogleSnack(
      messenger,
      'Google Sign-In failed ($raw). Package: $pkg$shaNote',
    );
    return;
  }

  if (combinedLower.contains('no credential')) {
    _showGoogleSnack(
      messenger,
      'No Google account available on this device ($raw). Please add a Google account or use Email / Mobile OTP login.',
    );
  } else {
    _showGoogleSnack(messenger, 'Google Sign-In failed: $raw');
  }
}

Future<void> _handleGoogleSignIn(
  BuildContext context, {
  bool createIfMissing = true,
}) async {
  if (_isGoogleSigningIn) return;
  _isGoogleSigningIn = true;
  _googleCreateIfMissing = createIfMissing;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final navigator = Navigator.maybeOf(context);
  try {
    await _ensureGoogleSignInInitialized(context, createIfMissing: createIfMissing);
    if (!GoogleAuthManager.isInitialized) {
      _showGoogleSnack(
        messenger,
        GoogleAuthManager.lastError ??
            'Google Sign-In is unavailable right now. Please check your internet connection or use Email / Mobile OTP login.',
      );
      return;
    }

    // Web: google_sign_in_web does not support authenticate(); use authorizeScopes + userinfo.
    if (kIsWeb) {
      final completed = await _tryGoogleScopeAuthorizationSignIn(
        messenger: messenger,
        navigator: navigator,
        createIfMissing: createIfMissing,
      );
      if (!completed) {
        _showGoogleSnack(
          messenger,
          'Google did not return an authorization token. Please try again.',
        );
      }
      return;
    }

    // Mobile (Android / iOS): try Credential Manager authenticate() first.
    GoogleSignInAccount? account;
    Object? primaryError;
    if (GoogleSignIn.instance.supportsAuthenticate()) {
      try {
        account = await GoogleSignIn.instance.authenticate(
          scopeHint: const ['email', 'profile'],
        );
      } catch (authError) {
        if (_isGoogleCancelException(authError)) {
          return;
        }
        primaryError = authError;
        debugPrint('Google authenticate() error: $authError');
      }
    } else {
      try {
        account = await GoogleSignIn.instance.attemptLightweightAuthentication();
      } catch (lightError) {
        if (_isGoogleCancelException(lightError)) {
          return;
        }
        primaryError = lightError;
        debugPrint('Google attemptLightweightAuthentication() error: $lightError');
      }
    }

    if (account != null) {
      await _handleGoogleAccount(
        account,
        messenger: messenger,
        navigator: navigator,
        createIfMissing: createIfMissing,
      );
      return;
    }

    Object? secondaryError;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}

      final legacy = await _tryLegacyAndroidGoogleSignIn(
        messenger: messenger,
        navigator: navigator,
        createIfMissing: createIfMissing,
      );
      if (legacy.outcome == _LegacyGoogleOutcome.succeeded ||
          legacy.outcome == _LegacyGoogleOutcome.canceled) {
        return;
      }
      secondaryError = legacy.error;
    }

    // Only try authorizeScopes if legacy Android sign-in wasn't run or didn't fail with developer error (10 / 12500).
    final skipScopeFallback = secondaryError is PlatformException &&
        (secondaryError.code == 'LEGACY_GOOGLE_10' ||
            secondaryError.code == 'LEGACY_GOOGLE_12500');
    if (!skipScopeFallback) {
      try {
        final completed = await _tryGoogleScopeAuthorizationSignIn(
          messenger: messenger,
          navigator: navigator,
          createIfMissing: createIfMissing,
        );
        if (completed) {
          return;
        }
      } catch (scopeError) {
        if (_isGoogleCancelException(scopeError)) {
          return;
        }
        secondaryError ??= scopeError;
        primaryError ??= scopeError;
        debugPrint('Google authorizeScopes fallback error: $scopeError');
      }
    }

    if (primaryError != null || secondaryError != null) {
      final signingInfo = await _readAndroidSigningInfo();
      _showGoogleSignInError(
        messenger,
        navigator,
        primaryError ?? secondaryError!,
        secondaryError: primaryError != null ? secondaryError : null,
        signingInfo: signingInfo,
      );
    } else {
      _showGoogleSnack(messenger, 'Google Sign-In did not return an account. Please try again.');
    }
  } catch (e) {
    if (_isGoogleCancelException(e)) {
      return;
    }
    debugPrint('Google sign-in error: $e');
    final signingInfo = await _readAndroidSigningInfo();
    _showGoogleSignInError(messenger, navigator, e, signingInfo: signingInfo);
  } finally {
    _isGoogleSigningIn = false;
  }
}

Future<void> _handleAppleSignIn(BuildContext context) async {
  final nav = Navigator.maybeOf(context);
  try {
    final isApplePlatform = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS);

    if (!isApplePlatform) {
      showBookEatMessage(context, 'Sign in with Apple is supported on Apple iOS devices.');
      return;
    }

    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final String? identityToken = credential.identityToken;
    final String authorizationCode = credential.authorizationCode;
    final String? email = credential.email;
    final String? firstName = credential.givenName;
    final String? lastName = credential.familyName;
    final String userIdentifier = credential.userIdentifier ?? '';

    final result = await AuthRepository().loginWithApple(
      identityToken: identityToken,
      authorizationCode: authorizationCode,
      email: email,
      firstName: firstName,
      lastName: lastName,
      userIdentifier: userIdentifier,
    );

    if (!context.mounted) return;

    if (!result.success) {
      showBookEatMessage(context, result.errorMessage ?? 'Apple sign-in failed.');
      return;
    }

    final needsCuisineSelection = await OnboardingPreferences.needsCuisineSelection();
    if (context.mounted) {
      showBookEatMessage(context, 'Signed in with Apple');
    }
    await _navigateAfterAuthSuccess(
      nav,
      baseRoute: needsCuisineSelection ? AppRoutes.cuisines : AppRoutes.home,
    );
  } on SignInWithAppleAuthorizationException catch (e) {
    if (e.code == AuthorizationErrorCode.canceled) {
      return;
    }
    if (context.mounted) {
      showBookEatMessage(context, 'Apple Sign-In: ${e.code.name}');
    }
  } on SignInWithAppleCredentialsException catch (e) {
    if (context.mounted) {
      showBookEatMessage(context, 'Apple Sign-In: ${e.message}');
    }
  } catch (e) {
    if (context.mounted) {
      showBookEatMessage(context, 'Apple Sign-In: $e');
    }
  }
}

class _LoginSocialCards extends StatelessWidget {
  const _LoginSocialCards();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: <Widget>[
        Expanded(
          child: _SocialIconOnlyButton(
            semanticLabel: 'Google login',
            onTap: () => _handleGoogleSignIn(context, createIfMissing: false),
            child: const _GoogleLogoIcon(size: 22),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SocialIconOnlyButton(
            semanticLabel: 'Apple login',
            onTap: () => _handleAppleSignIn(context),
            child: Icon(Icons.apple_rounded, size: 22, color: dark ? Colors.white : Colors.black87),
          ),
        ),
      ],
    );
  }
}

class _SignUpSocialButtons extends StatelessWidget {
  const _SignUpSocialButtons();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: <Widget>[
        Expanded(
          child: _SocialIconOnlyButton(
            semanticLabel: 'Google sign up',
            onTap: () => _handleGoogleSignIn(context, createIfMissing: true),
            child: const _GoogleLogoIcon(size: 22),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SocialIconOnlyButton(
            semanticLabel: 'Apple sign up',
            onTap: () => _handleAppleSignIn(context),
            child: Icon(
              Icons.apple_rounded,
              size: 22,
              color: dark ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

class _GoogleLogoIcon extends StatelessWidget {
  const _GoogleLogoIcon({this.size = 22.0});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    final Paint paint = Paint()..style = PaintingStyle.fill;

    // 1. Blue: Right arc & horizontal bar (#4285F4)
    paint.color = const Color(0xFF4285F4);
    final Path bluePath = Path()
      ..moveTo(22.56, 12.25)
      ..cubicTo(22.56, 11.47, 22.49, 10.72, 22.36, 10.0)
      ..lineTo(12.0, 10.0)
      ..lineTo(12.0, 14.26)
      ..lineTo(17.92, 14.26)
      ..cubicTo(17.66, 15.63, 16.88, 16.79, 15.71, 17.57)
      ..lineTo(15.71, 20.34)
      ..lineTo(19.28, 20.34)
      ..cubicTo(21.36, 18.42, 22.56, 15.6, 22.56, 12.25)
      ..close();
    canvas.drawPath(bluePath, paint);

    // 2. Green: Bottom arc (#34A853)
    paint.color = const Color(0xFF34A853);
    final Path greenPath = Path()
      ..moveTo(12.0, 23.0)
      ..cubicTo(14.97, 23.0, 17.46, 22.02, 19.28, 20.34)
      ..lineTo(15.71, 17.57)
      ..cubicTo(14.73, 18.23, 13.48, 18.63, 12.0, 18.63)
      ..cubicTo(9.14, 18.63, 6.71, 16.7, 5.84, 14.1)
      ..lineTo(2.18, 14.1)
      ..lineTo(2.18, 16.94)
      ..cubicTo(3.99, 20.53, 7.7, 23.0, 12.0, 23.0)
      ..close();
    canvas.drawPath(greenPath, paint);

    // 3. Yellow: Left-bottom arc (#FBBC05)
    paint.color = const Color(0xFFFBBC05);
    final Path yellowPath = Path()
      ..moveTo(5.84, 14.09)
      ..cubicTo(5.62, 13.43, 5.49, 12.73, 5.49, 12.0)
      ..cubicTo(5.49, 11.27, 5.62, 10.57, 5.84, 9.91)
      ..lineTo(5.84, 7.06)
      ..lineTo(2.18, 7.06)
      ..cubicTo(1.43, 8.55, 1.0, 10.22, 1.0, 12.0)
      ..cubicTo(1.0, 13.78, 1.43, 15.45, 2.18, 16.94)
      ..lineTo(5.03, 14.72)
      ..lineTo(5.84, 14.09)
      ..close();
    canvas.drawPath(yellowPath, paint);

    // 4. Red: Top arc (#EA4335)
    paint.color = const Color(0xFFEA4335);
    final Path redPath = Path()
      ..moveTo(12.0, 5.38)
      ..cubicTo(13.62, 5.38, 15.06, 5.94, 16.21, 7.02)
      ..lineTo(19.36, 3.87)
      ..cubicTo(17.45, 2.09, 14.97, 1.0, 12.0, 1.0)
      ..cubicTo(7.7, 1.0, 3.99, 3.47, 2.18, 7.06)
      ..lineTo(5.84, 9.9)
      ..cubicTo(6.71, 7.3, 9.14, 5.38, 12.0, 5.38)
      ..close();
    canvas.drawPath(redPath, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SocialIconOnlyButton extends StatelessWidget {
  const _SocialIconOnlyButton({
    required this.child,
    required this.semanticLabel,
    required this.onTap,
  });

  final Widget child;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline.withValues(alpha: 0.35);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          side: BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Center(child: child),
      ),
    );
  }
}