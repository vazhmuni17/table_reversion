import 'package:flutter/material.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/theme/app_colors.dart';

class WelcomePanel extends StatelessWidget {
  final VoidCallback? onLoginTap;
  final VoidCallback? onRegisterTap;

  const WelcomePanel({
    super.key,
    this.onLoginTap,
    this.onRegisterTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 380;
        final isShort = constraints.hasBoundedHeight && constraints.maxHeight < 650;
        final heroHeight = isShort ? (isNarrow ? 190.0 : 220.0) : (isNarrow ? 240.0 : 280.0);

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .06),
                blurRadius: 30,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _header(isNarrow),
                  SizedBox(
                    height: heroHeight,
                    width: double.infinity,
                    child: Image.asset(
                      'assets/images/restaurant_owner.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (_, __, ___) {
                        return Container(color: AppColors.lightGold);
                      },
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -22),
                    child: ConstrainedBox(
                      // Guard: never let the card render in a width too small
                      // for its content — avoids the RenderFlex overflow.
                      constraints: const BoxConstraints(minWidth: 240),
                      child: _GetStartedCard(
                        isNarrow: isNarrow,
                        onLoginTap: onLoginTap ?? () {
                          Navigator.of(context).pushNamed(AppRoutes.login);
                        },
                        onRegisterTap: onRegisterTap,
                      ),
                    ),
                  ),
                  _footer(isNarrow),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(bool isNarrow) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isNarrow ? 8 : 14, vertical: 8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Image.asset(
              'assets/images/dinibee_partner_icon.png',
              width: isNarrow ? 34 : 42,
              height: isNarrow ? 34 : 42,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            SizedBox(width: isNarrow ? 6 : 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  const TextSpan(
                    children: [
                      TextSpan(
                        text: 'Dini',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                      TextSpan(
                        text: 'Bee',
                        style: TextStyle(color: AppColors.onboardingOrange),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: isNarrow ? 20 : 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  'RESTAURANT PARTNER',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.language, size: 12),
                  SizedBox(width: 2),
                  Text('EN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                  Icon(Icons.keyboard_arrow_down, size: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _footer(bool isNarrow) {
    return Padding(
      padding: EdgeInsets.fromLTRB(isNarrow ? 10 : 18, 0, isNarrow ? 10 : 18, 18),
      child: const Wrap(
        alignment: WrapAlignment.spaceAround,
        spacing: 8,
        runSpacing: 6,
        children: [
          _TrustItem(
            icon: Icons.shield_outlined,
            text: 'Secure',
          ),
          _TrustItem(
            icon: Icons.verified_outlined,
            text: 'Verified',
          ),
          _TrustItem(
            icon: Icons.star_border,
            text: 'Grow Your Business',
          ),
        ],
      ),
    );
  }
}

class _GetStartedCard extends StatelessWidget {
  final bool isNarrow;
  final VoidCallback? onLoginTap;
  final VoidCallback? onRegisterTap;

  const _GetStartedCard({
    this.isNarrow = false,
    this.onLoginTap,
    this.onRegisterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: isNarrow ? 14 : 22),
      padding: EdgeInsets.all(isNarrow ? 16 : 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .09),
            blurRadius: 28,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Get Started',
            style: TextStyle(
              fontSize: isNarrow ? 20 : 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Choose how you want to continue',
            style: TextStyle(color: AppColors.textSecondary, fontSize: isNarrow ? 12 : 13),
          ),
          SizedBox(height: isNarrow ? 14 : 18),
          _action(
            icon: Icons.person_outline,
            title: 'Restaurant Owner Login',
            description: 'Already have an account? Login to continue.',
            onTap: onLoginTap,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: Text('OR', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 12)),
            ),
          ),
          _action(
            icon: Icons.storefront_outlined,
            title: 'Register Your Restaurant',
            description: 'Create your restaurant account and start managing your business.',
            onTap: onRegisterTap,
          ),
        ],
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required String title,
    required String description,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(isNarrow ? 12 : 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.onboardingOrange, width: 1.2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Fixed-size avatar — does not expand, does not shrink.
              SizedBox(
                width: isNarrow ? 40 : 48,
                height: isNarrow ? 40 : 48,
                child: CircleAvatar(
                  radius: isNarrow ? 20 : 24,
                  backgroundColor: AppColors.onboardingOrange,
                  child: Icon(icon, color: Colors.white, size: isNarrow ? 20 : 24),
                ),
              ),
              SizedBox(width: isNarrow ? 10 : 14),
              // Expanded absorbs all remaining space — prevents overflow.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: isNarrow ? 13 : 14),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: isNarrow ? 11 : 12,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: isNarrow ? 6 : 10),
              // Trailing arrow — fixed size, never causes overflow.
              Icon(Icons.arrow_forward, size: isNarrow ? 18 : 20, color: AppColors.onboardingOrange),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TrustItem({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.onboardingOrange, size: 15),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
