import 'package:flutter/material.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_theme.dart';
import 'widgets/gold_coin_widget.dart';
import '../provider/loyalty_provider.dart';

class ReviewSuccessScreen extends StatelessWidget {
  const ReviewSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final loyalty = LoyaltyProvider.of(context);
    final earnedPoints = loyalty.lastReviewEarnedPoints;

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFFCFCFD),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(
                      children: <Widget>[
                        const SizedBox(height: 32),

                        // Large Gold Loyalty/Reward Coin with Confetti
                        _buildCelebrationCoinHeader(),
                        const SizedBox(height: 28),

                        // Title & Subtitle
                        const Text(
                          'Thank You!',
                          style: TextStyle(
                            fontFamily: 'BookEatSans',
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: AppColors.goldDeep,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          loyalty.lastReviewWasUpdate
                              ? 'Your updated review is now live.'
                              : 'Your review has been submitted.',
                          style: TextStyle(
                            fontFamily: 'BookEatSans',
                            fontSize: 14.5,
                            color: dark ? Colors.white70 : const Color(0xFF5A5C60),
                          ),
                        ),
                        const SizedBox(height: 36),

                        // Points Earned Notification
                        Text(
                          earnedPoints > 0
                              ? 'You earned'
                              : (loyalty.lastReviewWasUpdate ? 'Live Status' : 'Verified'),
                          style: TextStyle(
                            fontFamily: 'BookEatSans',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          earnedPoints > 0
                              ? '+$earnedPoints Points'
                              : (loyalty.lastReviewWasUpdate ? 'Review Updated' : 'Review Submitted'),
                          style: const TextStyle(
                            fontFamily: 'BookEatSans',
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: AppColors.goldDeep,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          earnedPoints > 0
                              ? 'for your review • Wallet Balance: ${loyalty.account.pointsBalance} Pts'
                              : loyalty.lastReviewPointNote ??
                                  'Wallet Balance: ${loyalty.account.pointsBalance} Pts',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'BookEatSans',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: dark ? Colors.white70 : const Color(0xFF4A4D54),
                          ),
                        ),
                        if (earnedPoints == 0 && loyalty.lastReviewPointNote != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Wallet Balance: ${loyalty.account.pointsBalance} Pts',
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),

                        // Stacked Gold Coins
                        const GoldCoinWidget(size: 64, isStacked: true),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Action Buttons
                    Column(
                      children: <Widget>[
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () async {
                              await loyalty.loadBackendRewards();
                              if (!context.mounted) return;
                              Navigator.pushReplacementNamed(
                                context,
                                AppRoutes.loyaltyDashboard,
                              );
                            },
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
                            child: const Text('VIEW MY POINTS'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () {
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              AppRoutes.home,
                              (_) => false,
                            );
                          },
                          child: const Text(
                            'CONTINUE EXPLORING',
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.goldDeep,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCelebrationCoinHeader() {
    return SizedBox(
      height: 120,
      width: 160,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          // Confetti Elements
          Positioned(
            top: 10,
            left: 20,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                  color: Color(0xFFF5B800), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            top: 20,
            right: 22,
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                  color: Color(0xFF81C784), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            bottom: 16,
            left: 24,
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                  color: Color(0xFF64B5F6), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            bottom: 12,
            right: 20,
            child: Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                  color: Color(0xFFBA68C8), shape: BoxShape.circle),
            ),
          ),

          // Main Gold Coin
          const GoldCoinWidget(size: 88, isStacked: false, showStar: true),
        ],
      ),
    );
  }
}
