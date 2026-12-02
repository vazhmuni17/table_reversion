import 'package:flutter/material.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_theme.dart';
import '../provider/loyalty_provider.dart';
import 'widgets/membership_card.dart';
import 'widgets/reward_card.dart';

class LoyaltyDashboardScreen extends StatefulWidget {
  const LoyaltyDashboardScreen({super.key});

  @override
  State<LoyaltyDashboardScreen> createState() => _LoyaltyDashboardScreenState();
}

class _LoyaltyDashboardScreenState extends State<LoyaltyDashboardScreen> {
  bool _initialLoadRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialLoadRequested) return;
    _initialLoadRequested = true;
    final provider = LoyaltyProvider.of(context, listen: false);
    Future.microtask(provider.loadBackendRewards);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final provider = LoyaltyProvider.of(context);
    final account = provider.account;
    final rewards = provider.rewards;

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFFCFCFD),
      appBar: AppBar(
        title: const Text('Loyalty & Rewards'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.notifications);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Gold Gradient Membership Card
              MembershipCard(
                account: account,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.howToEarnPoints);
                },
              ),
              const SizedBox(height: 20),

              // Quick Action Navigation Buttons (Points History & How to Earn)
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.pointsHistory);
                      },
                      icon: const Icon(Icons.history_rounded,
                          size: 18, color: AppColors.goldDeep),
                      label: const Text('Points History'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.gold),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'BookEatSans',
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.howToEarnPoints);
                      },
                      icon: const Icon(Icons.stars_rounded,
                          size: 18, color: AppColors.goldDeep),
                      label: const Text('How to Earn'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.gold),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'BookEatSans',
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Section Header: Available Rewards
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Active Rewards & Rules',
                    style: TextStyle(
                      fontFamily: 'BookEatSans',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: dark ? Colors.white : const Color(0xFF10131A),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await LoyaltyProvider.of(context, listen: false).loadBackendRewards();
                    },
                    child: const Text(
                      'Refresh',
                      style: TextStyle(
                        fontFamily: 'BookEatSans',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDeep,
                      ),
                    ),
                  ),
                ],
              ),
              if (provider.backendError != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    provider.backendError!,
                    style: const TextStyle(fontSize: 12, color: Colors.redAccent, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 8),

              // Rewards List
              if (provider.loadingBackend && rewards.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator()))
              else if (rewards.isEmpty && provider.backendError != null)
                Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Center(child: Text(provider.backendError!)))
              else if (rewards.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('No rewards available')))
              else
              ...rewards.map(
                (reward) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: RewardCard(reward: reward),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 3, // Profile / Loyalty selected
        selectedItemColor: AppColors.goldDeep,
        unselectedItemColor: dark ? Colors.white38 : Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushNamedAndRemoveUntil(
                context, AppRoutes.home, (_) => false);
          } else if (index == 1) {
            Navigator.pushNamed(context, AppRoutes.restaurants);
          } else if (index == 2) {
            Navigator.pushNamed(context, AppRoutes.myBookings);
          } else if (index == 3) {
            Navigator.pushNamed(context, AppRoutes.profile);
          }
        },
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_outlined),
            activeIcon: Icon(Icons.restaurant),
            label: 'Restaurants',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
