import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_routes.dart';
import '../../core/app_theme.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../widgets/server_config_dialog.dart';
import '../../widgets/ui_components.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = true;
  bool _obscurePassword = true;
  bool _isOtpMode = false;
  bool _isSendingOtp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isNumericPhone(String value) {
    final clean = value.replaceAll(RegExp(r'[\s\-\+\(\)]'), '');
    return clean.isNotEmpty && RegExp(r'^\d{7,15}$').hasMatch(clean);
  }

  void _handleLogin() {
    if (_isSendingOtp) return;
    final input = _emailController.text.trim();

    if (_isOtpMode || (_isNumericPhone(input) && _passwordController.text.trim().isEmpty)) {
      if (input.isEmpty || !_isNumericPhone(input)) { showAppMessage(context, 'Enter a valid mobile number.'); return; }
      setState(() => _isSendingOtp = true);
      _showOtpVerificationSheet(input).whenComplete(() {
        if (mounted) setState(() => _isSendingOtp = false);
      });
    } else {
      _login();
    }
  }

  Future<void> _login() async {
    if (!_isOtpMode && _formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }
    await _authenticate(
      identifier: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  Future<void> _authenticate({
    required String identifier,
    required String password,
  }) async {
    final session = await context.read<OwnerSessionProvider>().authenticate(
          identifier: identifier,
          password: password,
        );
    if (!mounted) return;
    if (session == null) {
      showAppMessage(context, 'Unable to sign in. Please try again.');
      return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil(
      session.isApproved ? AppRoutes.dashboard : AppRoutes.accountStatus,
      (route) => false,
    );
  }

  Future<void> _showOtpVerificationSheet(String phone) async {
    final provider = context.read<OwnerSessionProvider>();
    String? challengeId = await provider.sendMobileOtp(phone);
    if (challengeId == null) {
      final rawErr = provider.lastError?.toString() ?? '';
      String err;
      if (rawErr.contains('429')) {
        err = 'Too many attempts. Please wait 60 seconds before requesting another OTP.';
      } else {
        err = rawErr.replaceFirst('Exception: ', '').trim();
        if (err.isEmpty) err = 'Unable to send OTP. Check mobile number and backend configuration.';
      }
      if (mounted) showAppMessage(context, err);
      return;
    }
    final otpControllers = List.generate(4, (_) => TextEditingController());
    final focusNodes = List.generate(4, (_) => FocusNode());
    var countdown = 60;
    Timer? countdownTimer;
    bool timerStarted = false;
    var resending = false;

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
                  color: dark ? const Color(0xFF1E2127) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Enter OTP Code', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Sent to $phone'),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(4, (i) => SizedBox(
                        width: 56, height: 58,
                        child: TextField(
                          controller: otpControllers[i],
                          focusNode: focusNodes[i],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 1,
                          decoration: const InputDecoration(counterText: ''),
                          onChanged: (v) {
                            if (v.isNotEmpty && i < 3) focusNodes[i + 1].requestFocus();
                          },
                        ),
                      )),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: (resending || countdown > 0) ? null : () async {
                          setSheetState(() => resending = true);
                          try {
                            final id = await provider.sendMobileOtp(phone);
                            if (id != null) {
                              challengeId = id;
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
                              if (sheetContext.mounted) showAppMessage(sheetContext, 'A new OTP has been sent.');
                            } else {
                              final raw = provider.lastError?.toString() ?? '';
                              if (sheetContext.mounted) {
                                showAppMessage(
                                  sheetContext,
                                  raw.contains('429')
                                      ? 'Please wait 60 seconds before requesting another code.'
                                      : 'Unable to resend OTP.',
                                );
                              }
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
                            color: (resending || countdown > 0) ? Colors.grey : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'VERIFY & LOGIN',
                      onPressed: () async {
                        final code = otpControllers.map((c) => c.text).join();
                        if (code.length != 4) {
                          showAppMessage(sheetContext, 'Enter the 4-digit OTP.');
                          return;
                        }
                        final session = await provider.verifyMobileOtp(challengeId: challengeId!, code: code);
                        if (!mounted) return;
                        if (session == null) {
                          showAppMessage(sheetContext, 'Invalid or expired OTP.');
                          return;
                        }
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          session.isApproved ? AppRoutes.dashboard : AppRoutes.accountStatus,
                          (r) => false,
                        );
                      },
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

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authenticating =
        context.watch<OwnerSessionProvider>().isAuthenticating;
    return Scaffold(
      backgroundColor: AppColors.peachSoft,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
              child: Row(
                children: [
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: AppColors.ink, size: 20),
                      onPressed: _goBack,
                      tooltip: 'Back to Welcome',
                    ),
                  ),
                  const Spacer(),
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: IconButton(
                      icon: const Icon(Icons.dns_outlined, color: AppColors.ink, size: 20),
                      onPressed: () => showServerConfigDialog(context),
                      tooltip: 'Server Configuration',
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: AspectRatio(
                            aspectRatio: 1.72,
                            child: Image.asset('assets/images/login_header.png', fit: BoxFit.cover),
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(0, -8),
                          child: SurfaceCard(
                            radius: 18,
                            padding: const EdgeInsets.all(20),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    height: 42,
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0F1F5),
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
                                                color: !_isOtpMode ? Colors.white : Colors.transparent,
                                                borderRadius: BorderRadius.circular(9),
                                                boxShadow: !_isOtpMode
                                                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)]
                                                    : null,
                                              ),
                                              child: Text(
                                                'Password Login',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: !_isOtpMode ? FontWeight.w700 : FontWeight.w500,
                                                  color: !_isOtpMode ? AppColors.primary : AppColors.body,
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
                                                color: _isOtpMode ? Colors.white : Colors.transparent,
                                                borderRadius: BorderRadius.circular(9),
                                                boxShadow: _isOtpMode
                                                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)]
                                                    : null,
                                              ),
                                              child: Text(
                                                'Mobile OTP Login',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: _isOtpMode ? FontWeight.w700 : FontWeight.w500,
                                                  color: _isOtpMode ? AppColors.primary : AppColors.body,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _isOtpMode ? 'Mobile Phone Number' : 'Email / Phone Number',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: _isOtpMode ? TextInputType.phone : TextInputType.emailAddress,
                                    decoration: InputDecoration(
                                      hintText: _isOtpMode ? 'Enter mobile phone number' : 'Enter email or phone number',
                                      prefixIcon: Icon(_isOtpMode ? Icons.phone_iphone_rounded : Icons.mail_outline_rounded, size: 20),
                                    ),
                                    validator: (value) => value == null || value.trim().isEmpty ? 'Enter email or phone number' : null,
                                  ),
                                  if (!_isOtpMode) ...[
                                    const SizedBox(height: 17),
                                    Row(
                                      children: [
                                        const Expanded(child: Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink))),
                                        TextButton(
                                          onPressed: () => showAppMessage(context, 'Password reset link sent to your registered email.'),
                                          style: TextButton.styleFrom(foregroundColor: AppColors.primary, visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
                                          child: const Text('Forgot Password?', style: TextStyle(fontSize: 11)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      decoration: InputDecoration(
                                        hintText: 'Enter your password',
                                        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                                        suffixIcon: IconButton(
                                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                          icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                                        ),
                                      ),
                                      validator: (value) => value == null || value.length < 6 ? 'Password must contain at least 6 characters' : null,
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: Checkbox(
                                            value: _rememberMe,
                                            activeColor: AppColors.primary,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                            onChanged: (value) => setState(() => _rememberMe = value ?? false),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Text('Remember me', style: TextStyle(fontSize: 12, color: AppColors.ink)),
                                      ],
                                    ),
                                  ] else
                                    const SizedBox(height: 16),
                                  const SizedBox(height: 18),
                                  PrimaryButton(
                                    label: authenticating
                                        ? 'Signing in...'
                                        : _isSendingOtp
                                            ? 'Sending OTP...'
                                            : _isOtpMode
                                                ? 'Get OTP & Login'
                                                : 'Login',
                                    onPressed: (authenticating || _isSendingOtp) ? null : _handleLogin,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const _PartnerLoginLegalFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartnerLoginLegalFooter extends StatelessWidget {
  const _PartnerLoginLegalFooter();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '© 2026 DiniBee. All rights reserved.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: Color(0xFF73767C),
            ),
          ),
          SizedBox(height: 3),
          Text(
            'DiniBee is a brand of Dealit Technologies Private Limited.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: Color(0xFF73767C),
            ),
          ),
        ],
      ),
    );
  }
}
