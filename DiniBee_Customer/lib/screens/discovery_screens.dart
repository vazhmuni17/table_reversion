import 'dart:async';
import 'package:flutter/material.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../core/onboarding_preferences.dart';
import '../core/theme_controller.dart';
import '../data/models.dart';
import '../core/app_constants.dart';
import '../widgets/common_widgets.dart';
import '../data/repositories/discovery_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/restaurant_likes_service.dart';
import '../core/app_notification_service.dart';
class CuisineSelectionScreen extends StatefulWidget {
  const CuisineSelectionScreen({super.key});

  @override
  State<CuisineSelectionScreen> createState() => _CuisineSelectionScreenState();
}

class _CuisineSelectionScreenState extends State<CuisineSelectionScreen> {
  final Set<String> _selected = <String>{'Indian'};

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned.fill(
            child: Image.asset(
              'assets/images/cuisines.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: ResponsiveBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Top Navigation Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      TextButton(
                        onPressed: _continue,
                        child: const Text('Skip',
                            style: TextStyle(
                              color: AppColors.goldDeep,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            )),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text.rich(
                            TextSpan(
                              text: 'Choose your\nfavorite ',
                              children: <InlineSpan>[
                                TextSpan(
                                  text: 'cuisine',
                                  style: TextStyle(color: AppColors.goldDeep),
                                ),
                              ],
                            ),
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 26,
                              height: 1.2,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Select your favorite cuisine\nto get better experience.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).textTheme.bodySmall?.color,
                                  height: 1.35,
                                ),
                          ),
                          const SizedBox(height: 24),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: AppConstants.cuisines.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.82,
                            ),
                            itemBuilder: (context, index) {
                              final cuisine = AppConstants.cuisines[index];
                              final selected = _selected.contains(cuisine.name);
                              return _CuisineCard(
                                cuisine: cuisine,
                                selected: selected,
                                onTap: () {
                                  setState(() {
                                    if (selected) {
                                      _selected.remove(cuisine.name);
                                    } else {
                                      _selected.add(cuisine.name);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Bottom NEXT Button & Pagination Dots
                  SafeArea(
                    top: false,
                    child: Column(
                      children: <Widget>[
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _continue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.gold,
                              foregroundColor: const Color(0xFF1E1500),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                letterSpacing: 0.6,
                              ),
                            ),
                            child: const Text('NEXT'),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List<Widget>.generate(
                            4,
                            (index) => Container(
                              width: index == 0 ? 8 : 6,
                              height: index == 0 ? 8 : 6,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: index == 0
                                    ? AppColors.gold
                                    : (dark
                                        ? const Color(0xFF4A4D53)
                                        : const Color(0xFFD6D3CA)),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _continue() async {
    await OnboardingPreferences.completeCuisineSelection();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
  }
}

class _CuisineCard extends StatelessWidget {
  const _CuisineCard({
    required this.cuisine,
    required this.selected,
    required this.onTap,
  });

  final CuisineChoice cuisine;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected
              ? (dark ? const Color(0xFF2A2414) : const Color(0xFFFFFDF5))
              : (dark ? const Color(0xFF1E2125) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppColors.gold
                : (dark ? const Color(0xFF32363D) : const Color(0xFFEAE7E0)),
            width: selected ? 1.8 : 1,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: selected
                  ? AppColors.gold.withValues(alpha: 0.22)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: selected ? 8 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                      child: Image.asset(
                        cuisine.image,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: CategoryIcon(
                            name: cuisine.name,
                            size: 28,
                            color: AppColors.goldDeep,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          CategoryIcon(
                            name: cuisine.name,
                            size: 18,
                            color: AppColors.goldDeep,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            cuisine.name,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 11.5,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected
                                  ? AppColors.goldDeep
                                  : (dark
                                      ? Colors.white
                                      : const Color(0xFF1F2125)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (selected)
              const Positioned(
                top: 7,
                right: 7,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 3,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(3.5),
                    child: Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: Color(0xFF201700),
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Restaurant>> _restaurantsFuture;
  int _unreadNotificationCount = 0;
  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();
    _restaurantsFuture = DiscoveryRepository().searchRestaurants();
    _fetchNotificationCount();
    // Keep the bell badge in sync with owner-side DiniTicket status changes.
    // This is in-app polling; native push still depends on Firebase being enabled.
    _notificationTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _fetchNotificationCount(),
    );
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchNotificationCount() async {
    try {
      final count = await NotificationRepository().getUnreadCount();
      if (mounted) setState(() => _unreadNotificationCount = count);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      drawer: const _BookEatDrawer(),
      body: SafeArea(
        child: ResponsiveBody(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: CustomScrollView(
            slivers: <Widget>[
              // Top Bar: Logo & Notification
              SliverToBoxAdapter(
                child: Row(
                  children: <Widget>[
                    Builder(
                      builder: (context) => IconButton(
                        onPressed: Scaffold.of(context).openDrawer,
                        icon: const Icon(Icons.menu_rounded),
                      ),
                    ),
                    const Expanded(child: BrandMark(compact: true)),
                    ValueListenableBuilder<int>(
                      valueListenable: CustomerNotificationService.instance.unreadCount,
                      builder: (context, count, _) {
                        return IconButton(
                          onPressed: () async {
                            await Navigator.pushNamed(context, AppRoutes.notifications);
                            CustomerNotificationService.instance.pollOnce();
                          },
                          icon: count > 0
                              ? Badge(
                                  label: Text('$count'),
                                  backgroundColor: AppColors.goldDeep,
                                  child: const Icon(Icons.notifications_none_rounded),
                                )
                              : const Icon(Icons.notifications_none_rounded),
                        );
                      },
                    ),
                  ],
                ),
              ),

              // Location Bar
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(4, 4, 4, 14),
                  child: Row(children: <Widget>[
                    Icon(Icons.location_on_outlined, color: AppColors.goldDeep, size: 18),
                    SizedBox(width: 6),
                    Text('Select location', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Icon(Icons.keyboard_arrow_down_rounded, size: 16),
                  ]),
                ),
              ),

              // "What would you like to do today?" Title
              const SliverToBoxAdapter(
                child: Text(
                  'What would you like to do today?',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              // 3-Option Unified Card (Matching Reference Image: Dine In, Takeaway, DineTicket)
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF1E2125) : const Color(0xFFFFFDF8),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: dark ? Colors.white12 : const Color(0xFFFFECC8),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: <Widget>[
                      // 1. DINE IN
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.pushNamed(context, AppRoutes.restaurants),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFD69E00),
                                    width: 1.5,
                                  ),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: dark
                                        ? [const Color(0xFF332412), const Color(0xFF261808)]
                                        : [const Color(0xFFFFF7ED), const Color(0xFFFFEED6)],
                                  ),
                                ),
                                child: Center(
                                  child: Image.asset(
                                    'assets/images/dine_in_table.png',
                                    width: 30,
                                    height: 30,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.table_restaurant_rounded,
                                      size: 26,
                                      color: Color(0xFFD69E00),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Dine In',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: dark ? Colors.white : const Color(0xFF1F2125),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Book a table & dine',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w500,
                                  color: dark ? Colors.white60 : const Color(0xFF7A7D85),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFD69E00),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Divider 1
                      Container(
                        width: 1,
                        height: 110,
                        color: dark ? Colors.white12 : const Color(0xFFFFE8D0),
                      ),

                      // 2. TAKEAWAY
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.pushNamed(context, AppRoutes.takeawayType),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFD69E00),
                                    width: 1.5,
                                  ),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: dark
                                        ? [const Color(0xFF332412), const Color(0xFF261808)]
                                        : [const Color(0xFFFFF7ED), const Color(0xFFFFEED6)],
                                  ),
                                ),
                                child: Center(
                                  child: Image.asset(
                                    'assets/images/takeaway_bag.png',
                                    width: 30,
                                    height: 30,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.shopping_bag_rounded,
                                      size: 26,
                                      color: Color(0xFFD69E00),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Takeaway',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: dark ? Colors.white : const Color(0xFF1F2125),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Order ahead & pick up',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w500,
                                  color: dark ? Colors.white60 : const Color(0xFF7A7D85),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFD69E00),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Divider 2
                      Container(
                        width: 1,
                        height: 110,
                        color: dark ? Colors.white12 : const Color(0xFFFFE8D0),
                      ),

                      // 3. DINITICKET
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.pushNamed(context, AppRoutes.dineTicket),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFD69E00),
                                    width: 1.5,
                                  ),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: dark
                                        ? [const Color(0xFF332412), const Color(0xFF261808)]
                                        : [const Color(0xFFFFF7ED), const Color(0xFFFFEED6)],
                                  ),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.confirmation_number_rounded,
                                    size: 26,
                                    color: Color(0xFFD69E00),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'DineTicket',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: dark ? Colors.white : const Color(0xFF1F2125),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Pre-book & token queue',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w500,
                                  color: dark ? Colors.white60 : const Color(0xFF7A7D85),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFD69E00),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 18)),

              // Banner: "Delicious food, your way!"
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF1E2125) : const Color(0xFFFFFDF5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.gold.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Delicious food,\nyour way!',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                height: 1.25,
                                color: dark ? Colors.white : const Color(0xFF1F2125),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Reserve a table or order takeaway in just a few clicks.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: dark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () => Navigator.pushNamed(context, AppRoutes.restaurants),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: dark ? AppColors.gold : AppColors.goldDeep),
                                foregroundColor: dark ? AppColors.gold : AppColors.goldDeep,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              iconAlignment: IconAlignment.end,
                              icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                              label: const Text('Explore Restaurants', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // Popular Restaurants Horizontal Section
              SliverToBoxAdapter(
                child: Row(
                  children: <Widget>[
                    const Text('Popular Restaurants', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, AppRoutes.restaurants),
                      child: const Text('View All >', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.goldDeep)),
                    ),
                  ],
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              SliverToBoxAdapter(
                child: SizedBox(
                  height: 218,
                  child: FutureBuilder<List<Restaurant>>(
                    future: _restaurantsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final restaurants = snapshot.data ?? [];
                      if (restaurants.isEmpty) {
                        return const Center(child: Text('No popular restaurants found.'));
                      }
                      return ListenableBuilder(
                        listenable: RestaurantLikesService.instance,
                        builder: (context, _) {
                          // Sort by most likes descending so the restaurant with the most likes is first place
                          final sorted = RestaurantLikesService.instance.sortByLikes(restaurants);
                          return ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: sorted.length.clamp(0, 8),
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final restaurant = sorted[index];
                              return RestaurantSmallCard(
                                restaurant: restaurant,
                                isTopRanked: index == 0,
                                rank: index + 1,
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.restaurantDetail,
                                  arguments: restaurant,
                                ),
                              );
                            },
                          );
                        },
                      );
                    }
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),


              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 0),
    );
  }
}



class RestaurantListScreen extends StatefulWidget {
  const RestaurantListScreen({super.key});

  @override
  State<RestaurantListScreen> createState() => _RestaurantListScreenState();
}

class _RestaurantListScreenState extends State<RestaurantListScreen> {
  String _vegFilterOption = 'all';
  late Future<List<Restaurant>> _restaurantsFuture;

  @override
  void initState() {
    super.initState();
    // Dine-in discovery must explicitly request the backend's RESTAURANT service.
    _restaurantsFuture = DiscoveryRepository().searchRestaurants(serviceType: 'DINE_IN');
  }

  void _openVegFilter() {
    showVegFilterModalSheet(
      context,
      currentOption: _vegFilterOption,
      onApply: (newOption) {
        setState(() {
          _vegFilterOption = newOption;
        });
      },
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _restaurantsFuture = DiscoveryRepository().searchRestaurants(serviceType: 'DINE_IN');
    });
    await _restaurantsFuture;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Restaurant>>(
      future: _restaurantsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        final allRestaurants = snapshot.data ?? [];
        
        final filteredRestaurants = allRestaurants.where((r) {
          if (_vegFilterOption == 'pure_veg') {
            return r.cuisine.toLowerCase().contains('indian') ||
                r.name.toLowerCase().contains('spice') ||
                r.cuisine.toLowerCase().contains('veg');
          }
          if (_vegFilterOption == 'pure_non_veg') {
            return r.cuisine.toLowerCase().contains('italian') ||
                r.cuisine.toLowerCase().contains('japanese') ||
                r.cuisine.toLowerCase().contains('seafood') ||
                r.name.toLowerCase().contains('fork') ||
                r.name.toLowerCase().contains('sakura');
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Restaurants'),
            actions: <Widget>[
              IconButton(
                onPressed: _openVegFilter,
                icon: const Icon(Icons.tune_rounded, color: AppColors.goldDeep),
              ),
            ],
          ),
          body: ResponsiveBody(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
            child: RefreshIndicator(
              onRefresh: _refresh,
              color: AppColors.goldDeep,
              child: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: SearchBox(
                    onFilterTap: _openVegFilter,
                    vegFilterActive: _vegFilterOption == 'pure_veg',
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
                const SliverToBoxAdapter(child: SizedBox(height: 13)),
                SliverToBoxAdapter(
                  child: HeroRestaurantBanner(
                    onBook: () =>
                        Navigator.pushNamed(context, AppRoutes.bookingDateTime),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    child: Row(
                      children: <Widget>[
                        Text.rich(
                          TextSpan(
                            text: '${filteredRestaurants.length} ',
                            style: const TextStyle(
                                color: AppColors.goldDeep,
                                fontWeight: FontWeight.w800),
                            children: const <InlineSpan>[
                              TextSpan(
                                text: 'Restaurants',
                                style: TextStyle(
                                    color: null, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text('Sort by: ',
                            style: Theme.of(context).textTheme.bodySmall),
                        const Text(
                          'Popular',
                          style: TextStyle(
                              color: AppColors.goldDeep,
                              fontWeight: FontWeight.w700),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
                SliverList.separated(
                  itemCount: filteredRestaurants.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final restaurant = filteredRestaurants[index];
                    return RestaurantListCard(
                      restaurant: restaurant,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.restaurantDetail,
                        arguments: restaurant,
                      ),
                    );
                  },
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 18)),
              ],
            ),
          ),
        ),
          bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 1),
        );
      }
    );
  }
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: ResponsiveBody(
        child: ListenableBuilder(
          listenable: RestaurantLikesService.instance,
          builder: (context, _) {
            return FutureBuilder<List<Restaurant>>(
              future: DiscoveryRepository().searchRestaurants(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allRestaurants = snapshot.data ?? [];
                final favoriteRestaurants = allRestaurants
                    .where((r) => RestaurantLikesService.instance.isLiked(r.id))
                    .toList();

                if (favoriteRestaurants.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.favorite_border_rounded, size: 54, color: Colors.grey.shade400),
                          const SizedBox(height: 14),
                          const Text(
                            'No favorite restaurants yet',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tap the heart icon on any restaurant to add it to your favorites.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(top: 12, bottom: 24),
                  itemCount: favoriteRestaurants.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final restaurant = favoriteRestaurants[index];
                    return RestaurantListCard(
                      restaurant: restaurant,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.restaurantDetail,
                        arguments: restaurant,
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 3),
    );
  }
}

class _BookEatDrawer extends StatelessWidget {
  const _BookEatDrawer();

  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.of(context);
    return Drawer(
      child: SafeArea(
        child: Column(
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 18, 22, 24),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: BrandMark(compact: true)),
            ),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Home'),
              onTap: () => Navigator.pushNamedAndRemoveUntil(
                  context, AppRoutes.home, (_) => false),
            ),
            ListTile(
              leading: const Icon(Icons.restaurant_outlined),
              title: const Text('Restaurants'),
              onTap: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.restaurants,
                (_) => false,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.access_time_rounded),
              title: const Text('Waitlist'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.waitlist);
              },
            ),
            ListTile(
              leading: const Icon(Icons.local_offer_outlined),
              title: const Text('Offers & rewards'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.offers);
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_none_rounded),
              title: const Text('Notifications'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.notifications);
              },
            ),
            ListTile(
              leading: const Icon(Icons.workspace_premium_rounded, color: AppColors.goldDeep),
              title: const Text('DiniBee VIP Membership', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.goldDeep)),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.vipMembership);
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_outline_rounded),
              title: const Text('Help & support'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.raiseIssueCategory);
              },
            ),
            const Spacer(),
            SwitchListTile.adaptive(
              value: controller.isDark,
              onChanged: controller.setDarkMode,
              activeTrackColor: AppColors.gold,
              secondary:
                  Icon(controller.isDark ? Icons.dark_mode : Icons.light_mode),
              title: Text(controller.isDark ? 'Dark theme' : 'Light theme'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
