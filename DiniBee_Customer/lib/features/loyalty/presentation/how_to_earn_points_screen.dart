import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../provider/loyalty_provider.dart';

class HowToEarnPointsScreen extends StatefulWidget {
  const HowToEarnPointsScreen({super.key});

  @override
  State<HowToEarnPointsScreen> createState() => _HowToEarnPointsScreenState();
}

class _HowToEarnPointsScreenState extends State<HowToEarnPointsScreen> {
  bool _requestedLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requestedLoad) return;
    _requestedLoad = true;
    final provider = LoyaltyProvider.of(context, listen: false);
    if (!provider.hasLoadedBackend && !provider.loadingBackend) {
      Future.microtask(provider.loadBackendRewards);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final provider = LoyaltyProvider.of(context);
    final conversionRate = provider.account.conversionRate;
    final expiryMonths = provider.account.expiryMonths;
    final rules = provider.earnRules;

    final greenColor = dark ? const Color(0xFF4CAF50) : const Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFFCFCFD),
      appBar: AppBar(
        title: const Text('How to Earn Points'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: provider.loadBackendRewards,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Earning Methods Card (Live from backend)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2127) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: dark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFF0F0F5),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: provider.loadingBackend && rules.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : rules.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: Text(
                                provider.backendError ??
                                    'No active earning rules configured on server yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'BookEatSans',
                                  fontSize: 13,
                                  color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                                ),
                              ),
                            ),
                          )
                        : Column(
                            children: <Widget>[
                              for (int i = 0; i < rules.length; i++) ...[
                                if (i > 0) const Divider(height: 16),
                                _buildEarnMethodItem(
                                  icon: _iconForRule(rules[i].discountType),
                                  title: rules[i].title,
                                  pointsText: '+${rules[i].pointsRequired} Points',
                                  greenColor: greenColor,
                                  dark: dark,
                                ),
                              ],
                            ],
                          ),
              ),
              const SizedBox(height: 28),

              // Section: About Points
              Text(
                'About Points',
                style: TextStyle(
                  fontFamily: 'BookEatSans',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: dark ? Colors.white : const Color(0xFF10131A),
                ),
              ),
              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF191B20)
                      : const Color(0xFFFFFDF5),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: <Widget>[
                    _buildInfoRow(
                      icon: Icons.monetization_on_outlined,
                      text: conversionRate > 0
                          ? '1 Point = ₹${conversionRate.toStringAsFixed(conversionRate % 1 == 0 ? 0 : 2)}'
                          : 'Points are tracked live with your DiniBee wallet.',
                      dark: dark,
                    ),
                    const SizedBox(height: 14),
                    _buildInfoRow(
                      icon: Icons.card_giftcard_outlined,
                      text:
                          'Use points to redeem exciting offers & discounts.',
                      dark: dark,
                    ),
                    const SizedBox(height: 14),
                    _buildInfoRow(
                      icon: Icons.hourglass_empty_rounded,
                      text:
                          'Points are valid for $expiryMonths months from the date of earning.',
                      dark: dark,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEarnMethodItem({
    required IconData icon,
    required String title,
    required String pointsText,
    required Color greenColor,
    required bool dark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: <Widget>[
          // Gold Circular Icon Background
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.gold.withValues(alpha: 0.15),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.4),
              ),
            ),
            child: Icon(
              icon,
              color: AppColors.goldDeep,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),

          // Title
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontFamily: 'BookEatSans',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: dark ? Colors.white : const Color(0xFF10131A),
              ),
            ),
          ),

          // Points in Green
          Text(
            pointsText,
            style: TextStyle(
              fontFamily: 'BookEatSans',
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: greenColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String text,
    required bool dark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 16,
            color: AppColors.goldDeep,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'BookEatSans',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: dark ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF3B3E45),
            ),
          ),
        ),
      ],
    );
  }

  IconData _iconForRule(String ruleType) {
    return switch (ruleType.toLowerCase()) {
      'review' => Icons.rate_review_outlined,
      'first_booking' => Icons.celebration_outlined,
      'spend' => Icons.receipt_long_outlined,
      'referral' => Icons.people_outline_rounded,
      'birthday' => Icons.cake_outlined,
      _ => Icons.stars_rounded,
    };
  }
}
