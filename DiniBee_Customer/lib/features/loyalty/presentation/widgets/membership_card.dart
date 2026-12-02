import 'package:flutter/material.dart';

import '../../models/loyalty_account_model.dart';

class MembershipCard extends StatelessWidget {
  final LoyaltyAccountModel account;
  final VoidCallback? onTap;

  const MembershipCard({
    super.key,
    required this.account,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Progress towards next tier (e.g. 1250 / 2000 = 62.5%)
    final totalTierPoints = account.pointsBalance + account.pointsToNextTier;
    final progress = totalTierPoints > 0
        ? (account.pointsBalance / totalTierPoints).clamp(0.0, 1.0)
        : 0.62;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE8A000), // Rich Gold
              Color(0xFFF5A800),
              Color(0xFFD48800),
              Color(0xFFB87200),
            ],
            stops: [0.0, 0.4, 0.75, 1.0],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE8A000).withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Text(
              account.memberTier.isNotEmpty ? account.memberTier.toUpperCase() : 'SILVER',
              style: const TextStyle(
                fontFamily: 'BookEatSans',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: Color(0xFFFFF9E6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatNumber(account.pointsBalance),
              style: const TextStyle(
                fontFamily: 'BookEatSans',
                fontSize: 42,
                fontWeight: FontWeight.w900,
                height: 1.1,
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: Color(0x3D000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Loyalty Points',
              style: TextStyle(
                fontFamily: 'BookEatSans',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFFFFF3D0),
              ),
            ),
            const SizedBox(height: 20),
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: Colors.black.withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                Positioned(
                  right: -10,
                  top: -12,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF3C4),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      size: 16,
                      color: Color(0xFFC67D00),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              account.nextTier.isNotEmpty && account.pointsToNextTier > 0
                  ? '${account.pointsToNextTier} points to reach ${account.nextTier}'
                  : account.pointsBalance >= 1500
                      ? 'Highest membership tier reached!'
                      : '500 points to reach Gold',
              style: TextStyle(
                fontFamily: 'BookEatSans',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.92),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatNumber(int number) {
    return number.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }
}
