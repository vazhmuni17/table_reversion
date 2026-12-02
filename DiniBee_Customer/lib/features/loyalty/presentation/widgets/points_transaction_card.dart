import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/app_theme.dart';
import '../../models/loyalty_transaction_model.dart';

class PointsTransactionCard extends StatelessWidget {
  final LoyaltyTransactionModel transaction;

  const PointsTransactionCard({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    // COLOR RULE:
    // Positive points -> Green (#2E7D32)
    // Redeemed/deducted points -> Red (#D32F2F)
    final pointsColor = transaction.isEarned
        ? (dark ? const Color(0xFF4CAF50) : const Color(0xFF2E7D32))
        : (dark ? const Color(0xFFEF5350) : const Color(0xFFD32F2F));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2127) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFF0F0F5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.2 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Points Amount Column
          SizedBox(
            width: 68,
            child: Text(
              transaction.pointsFormatted,
              style: TextStyle(
                fontFamily: 'BookEatSans',
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: pointsColor,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Transaction details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  transaction.title,
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: dark ? Colors.white : const Color(0xFF10131A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  transaction.restaurantName,
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: dark ? Colors.white70 : const Color(0xFF5A5C60),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatDate(transaction.timestamp),
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 11,
                    color: dark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF8C8F96),
                  ),
                ),
                if (transaction.couponCode != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF2A281E) : const Color(0xFFFFFBEA),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'CODE: ',
                                    style: TextStyle(
                                      fontFamily: 'BookEatSans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.goldDeep,
                                    ),
                                  ),
                                  Text(
                                    transaction.couponCode!,
                                    style: const TextStyle(
                                      fontFamily: 'BookEatSans',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                      color: AppColors.goldDeep,
                                    ),
                                  ),
                                ],
                              ),
                              if (transaction.validUntil != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    transaction.isCouponActive
                                        ? 'Valid for 2 days (Expires: ${_formatDate(transaction.validUntil!)})'
                                        : 'Expired on ${_formatDate(transaction.validUntil!)}',
                                    style: TextStyle(
                                      fontFamily: 'BookEatSans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: transaction.isCouponActive
                                          ? (dark ? Colors.amber.shade200 : const Color(0xFF8B6B00))
                                          : Colors.red,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: transaction.couponCode!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Copied coupon code: ${transaction.couponCode!}'),
                                backgroundColor: AppColors.goldDeep,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.copy_rounded,
                              size: 15,
                              color: AppColors.goldDeep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    final year = dt.year;

    final hourNum = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final hour = hourNum.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';

    return '$day $month $year, $hour:$minute $period';
  }
}
