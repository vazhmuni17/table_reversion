import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import 'gold_coin_widget.dart';

class LoyaltyPointsCard extends StatelessWidget {
  final int points;
  final String description;

  const LoyaltyPointsCard({
    super.key,
    required this.points,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2127) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.3),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'You earned',
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '+$points Points',
                  style: const TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.goldDeep,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: dark ? Colors.white70 : const Color(0xFF4A4D54),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const GoldCoinWidget(size: 48, isStacked: true),
        ],
      ),
    );
  }
}
