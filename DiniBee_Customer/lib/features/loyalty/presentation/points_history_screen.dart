import 'package:flutter/material.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_theme.dart';
import '../provider/loyalty_provider.dart';
import 'widgets/points_transaction_card.dart';

class PointsHistoryScreen extends StatefulWidget {
  const PointsHistoryScreen({super.key});

  @override
  State<PointsHistoryScreen> createState() => _PointsHistoryScreenState();
}

class _PointsHistoryScreenState extends State<PointsHistoryScreen> {
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Earned', 'Redeemed'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      LoyaltyProvider.of(context, listen: false).loadBackendRewards();
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final provider = LoyaltyProvider.of(context);
    final transactions = provider.getFilteredTransactions(_selectedFilter);

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFFCFCFD),
      appBar: AppBar(
        title: const Text('Points History'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SizedBox(height: 12),

            // Filter Tabs (All, Earned, Redeemed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: _filters.map((filter) {
                  final selected = filter == _selectedFilter;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedFilter = filter);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.gold
                                : (dark
                                    ? const Color(0xFF1E2127)
                                    : const Color(0xFFF3F3F8)),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: AppColors.gold
                                          .withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selected
                                  ? const Color(0xFF1E1500)
                                  : (dark
                                      ? Colors.white70
                                      : const Color(0xFF5A5C60)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Transactions List
            Expanded(
              child: transactions.isEmpty
                  ? Center(
                      child: Text(
                        'No transactions found.',
                        style: TextStyle(
                          fontFamily: 'BookEatSans',
                          color:
                              dark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF8C8F96),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        return PointsTransactionCard(
                          transaction: transactions[index],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 3, // Profile highlighted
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
        items: const [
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
