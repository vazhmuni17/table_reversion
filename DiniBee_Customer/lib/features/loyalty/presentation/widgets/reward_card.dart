import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../models/reward_model.dart';
import '../../provider/loyalty_provider.dart';

class RewardCard extends StatelessWidget {
  final RewardModel reward;

  const RewardCard({
    super.key,
    required this.reward,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2127) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.3),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          // Gold Ticket Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.4),
              ),
            ),
            child: const Icon(
              Icons.confirmation_number_rounded,
              color: AppColors.goldDeep,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  reward.title,
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: dark ? Colors.white : const Color(0xFF10131A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reward.subTitle,
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 12,
                    color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${reward.pointsRequired} Points',
                  style: const TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.goldDeep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Redeem Button
          SizedBox(
            height: 38,
            child: ElevatedButton(
              onPressed: reward.discountType != 'redemption' ? null : () => _handleRedeem(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: reward.isRedeemed ? Colors.grey : AppColors.gold,
                foregroundColor: const Color(0xFF1E1500),
                elevation: reward.isRedeemed ? 0 : 2,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'BookEatSans',
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  letterSpacing: 0.5,
                ),
              ),
              child: Text(
                reward.discountType == 'review'
                    ? 'EARN BY REVIEW'
                    : reward.discountType != 'redemption'
                        ? 'AUTO EARN'
                        : (reward.isRedeemed ? 'REDEEMED' : 'REDEEM'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleRedeem(BuildContext context) {
    final provider = LoyaltyProvider.of(context, listen: false);
    final userBalance = provider.account.pointsBalance;

    if (reward.isRedeemed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Coupon already redeemed: ${reward.couponCode ?? "ACTIVE"}'),
          backgroundColor: AppColors.goldDeep,
        ),
      );
      return;
    }

    if (userBalance < reward.pointsRequired) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Insufficient Points'),
          content: Text(
            'You need ${reward.pointsRequired} points to redeem this reward. Your current balance is $userBalance points.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK', style: TextStyle(color: AppColors.goldDeep)),
            ),
          ],
        ),
      );
      return;
    }

    // Confirmation Dialog
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Redeem ${reward.title}?'),
        content: Text(
          'This will deduct ${reward.pointsRequired} points from your balance to generate your discount coupon.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: const Color(0xFF1E1500),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final code = await provider.redeemReward(reward);
              if (!context.mounted) return;
              if (code == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      provider.lastRedeemError ?? 'Unable to redeem reward right now.',
                    ),
                  ),
                );
                return;
              }
              showDialog<void>(
                context: context,
                builder: (dialogCtx) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  title: const Text('Points Redeemed!'),
                  content: Text(
                    'Your points have been converted to your DiniBee wallet balance (₹${provider.walletBalance.toStringAsFixed(2)}).',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogCtx),
                      child: const Text('DONE',
                          style: TextStyle(color: AppColors.goldDeep)),
                    ),
                  ],
                ),
              );
            },
            child: const Text('CONFIRM REDEEM'),
          ),
        ],
      ),
    );
  }
}
