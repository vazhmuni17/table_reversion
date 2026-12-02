import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_routes.dart';
import 'pay_bill_screen.dart';
import '../core/app_theme.dart';
import '../data/models.dart';
import '../widgets/backend_image.dart';
import '../data/repositories/seat_availability_repository.dart';
import '../data/repositories/discovery_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/restaurant_likes_service.dart';

class RestaurantDetailScreen extends StatefulWidget {
  const RestaurantDetailScreen({
    super.key,
    this.initialRestaurant,
    this.restaurantId,
  });

  final Restaurant? initialRestaurant;
  final String? restaurantId;

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  Restaurant? _restaurant;
  bool _isLoadingRestaurant = false;
  String? _loadedRestaurantId;

  Future<SeatAvailabilitySnapshot>? _availabilityFuture;
  String? _availabilityRestaurantId;
  DateTime _availabilityDate = DateTime.now();
  Future<Restaurant?>? _detailFuture;
  String? _detailRestaurantId;
  Future<List<CustomerReview>>? _reviewsFuture;
  String? _reviewsRestaurantId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveRestaurant();
  }

  void _resolveRestaurant() {
    if (_restaurant != null) return;

    if (widget.initialRestaurant != null) {
      _restaurant = widget.initialRestaurant;
      BookingDraftState.instance.restaurant = _restaurant;
      return;
    }

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Restaurant) {
      _restaurant = args;
      BookingDraftState.instance.restaurant = _restaurant;
      return;
    }

    String? id = widget.restaurantId;
    if (id == null || id.isEmpty) {
      if (args is String && args.isNotEmpty) {
        id = args;
      }
    }

    if (id == null || id.isEmpty) {
      final routeName = ModalRoute.of(context)?.settings.name ?? '';
      final uri = Uri.tryParse(routeName);
      if (uri != null && uri.queryParameters.containsKey('id')) {
        id = uri.queryParameters['id'];
      }
    }

    if (id == null || id.isEmpty) {
      if (Uri.base.queryParameters.containsKey('id')) {
        id = Uri.base.queryParameters['id'];
      }
    }

    if (id == null || id.isEmpty) {
      final frag = Uri.base.fragment;
      final fragUri = Uri.tryParse(frag.startsWith('/') ? frag : '/$frag');
      if (fragUri != null && fragUri.queryParameters.containsKey('id')) {
        id = fragUri.queryParameters['id'];
      }
    }

    if (id != null && id.isNotEmpty) {
      _fetchRestaurantById(id);
    } else {
      _fetchFallbackRestaurant();
    }
  }

  Future<void> _fetchRestaurantById(String id) async {
    if (_isLoadingRestaurant || _loadedRestaurantId == id) return;
    setState(() {
      _isLoadingRestaurant = true;
      _loadedRestaurantId = id;
    });

    try {
      final rest = await DiscoveryRepository().getRestaurant(id);
      if (!mounted) return;
      if (rest != null) {
        setState(() {
          _restaurant = rest;
          _isLoadingRestaurant = false;
        });
        BookingDraftState.instance.restaurant = rest;
      } else {
        await _fetchFallbackRestaurant();
      }
    } catch (_) {
      if (!mounted) return;
      await _fetchFallbackRestaurant();
    }
  }

  Future<void> _fetchFallbackRestaurant() async {
    try {
      final list = await DiscoveryRepository().searchRestaurants();
      if (!mounted) return;
      if (list.isNotEmpty) {
        setState(() {
          _restaurant = list.first;
          _isLoadingRestaurant = false;
        });
        BookingDraftState.instance.restaurant = list.first;
      } else {
        setState(() => _isLoadingRestaurant = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingRestaurant = false);
    }
  }

  void _shareRestaurant(Restaurant restaurant) {
    final base = Uri.base;
    final origin = (kIsWeb && base.origin.isNotEmpty && !base.origin.startsWith('file:') && !base.origin.contains('dinibee.tech'))
        ? base.origin
        : 'https://play.google.com/store/apps/details?id=tech.dinibee.customer';
    final shareUrl = kIsWeb && origin.startsWith('http') && !origin.contains('play.google.com')
        ? '$origin/#${AppRoutes.restaurantDetail}?id=${restaurant.id}'
        : 'https://play.google.com/store/apps/details?id=tech.dinibee.customer&referrer=restaurant%3D${restaurant.id}';

    Clipboard.setData(ClipboardData(text: shareUrl));
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Restaurant link copied to clipboard! Share with friends.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ShareRestaurantSheet(restaurant: restaurant, shareUrl: shareUrl),
    );
  }

  Future<Restaurant?> _details(String restaurantId) {
    if (_detailFuture == null || _detailRestaurantId != restaurantId) {
      _detailRestaurantId = restaurantId;
      _detailFuture = DiscoveryRepository().getRestaurant(restaurantId);
    }
    return _detailFuture!;
  }

  Future<List<CustomerReview>> _reviews(String restaurantId) {
    if (_reviewsFuture == null || _reviewsRestaurantId != restaurantId) {
      _reviewsRestaurantId = restaurantId;
      _reviewsFuture = ReviewRepository().getRestaurantReviews(restaurantId);
    }
    return _reviewsFuture!;
  }

  void _refreshReviews(String restaurantId) {
    setState(() {
      _detailRestaurantId = restaurantId;
      _detailFuture = DiscoveryRepository().getRestaurant(restaurantId);
      _reviewsRestaurantId = restaurantId;
      _reviewsFuture = ReviewRepository().getRestaurantReviews(restaurantId);
    });
  }

  String _displayType(String value) {
    if (value.trim().isEmpty) return 'â€”';
    return value.toLowerCase().split('_').map((e) => e.isEmpty ? e : '${e[0].toUpperCase()}${e.substring(1)}').join(' ');
  }

  String _displayTime(String value) {
    if (value.trim().isEmpty) return 'â€”';
    final p = value.split(':');
    if (p.length < 2) return value;
    final h = int.tryParse(p[0]); final m = int.tryParse(p[1]);
    if (h == null || m == null) return value;
    final hour = h % 12 == 0 ? 12 : h % 12;
    return '$hour:${m.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  }

  Future<SeatAvailabilitySnapshot> _availability(String restaurantId) {
    if (_availabilityFuture == null || _availabilityRestaurantId != restaurantId) {
      _availabilityRestaurantId = restaurantId;
      _availabilityFuture = SeatAvailabilityRepository().forDate(restaurantId, _availabilityDate);
    }
    return _availabilityFuture!;
  }

  void _refreshAvailability(String restaurantId, {DateTime? date}) {
    setState(() {
      if (date != null) _availabilityDate = DateTime(date.year, date.month, date.day);
      _availabilityRestaurantId = restaurantId;
      _availabilityFuture = SeatAvailabilityRepository().forDate(restaurantId, _availabilityDate);
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoadingRestaurant) {
      return Scaffold(
        backgroundColor: dark ? AppColors.darkBackground : const Color(0xFFF7F7F9),
        appBar: AppBar(title: const Text('Restaurant Details')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text('Loading restaurant details...', style: TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
    }

    final restaurant = _restaurant;
    if (restaurant == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Restaurant Details')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.storefront_outlined, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              const Text('Restaurant not found'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : const Color(0xFFF7F7F9),
      body: Stack(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: CustomScrollView(
              slivers: <Widget>[
              // Header Cover Photo Card with Actions
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: <Widget>[
                        SizedBox(
                          height: 175,
                          width: double.infinity,
                          child: BackendImage(restaurant.coverImage.isNotEmpty ? restaurant.coverImage : restaurant.image, fit: BoxFit.cover),
                        ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.center,
                                colors: <Color>[
                                  Colors.black.withValues(alpha: 0.65),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: <Widget>[
                                CircleAvatar(
                                  backgroundColor: Colors.black38,
                                  radius: 18,
                                  child: IconButton(
                                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 18),
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                ),
                                const Spacer(),
                                ListenableBuilder(
                                  listenable: RestaurantLikesService.instance,
                                  builder: (context, _) {
                                    final isLiked = RestaurantLikesService.instance.isLiked(restaurant.id);
                                    return CircleAvatar(
                                      backgroundColor: Colors.black45,
                                      radius: 19,
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        icon: Icon(
                                          isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                          color: isLiked ? Colors.redAccent : Colors.white,
                                          size: 19,
                                        ),
                                        onPressed: () async {
                                          final nowLiked = await RestaurantLikesService.instance.toggleLike(
                                            restaurant.id,
                                            restaurantName: restaurant.name,
                                          );
                                          final count = RestaurantLikesService.instance.getLikesCount(restaurant.id);
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                nowLiked
                                                    ? 'â¤ï¸ Liked ${restaurant.name}! ($count total likes)'
                                                    : 'Unliked ${restaurant.name}',
                                              ),
                                              behavior: SnackBarBehavior.floating,
                                              duration: const Duration(seconds: 2),
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                CircleAvatar(
                                  backgroundColor: Colors.black45,
                                  radius: 19,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(Icons.share_outlined, color: Colors.white, size: 19),
                                    onPressed: () => _shareRestaurant(restaurant),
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
              ),

              // Restaurant Info Card (Clean Spacing Below Banner)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF1E2125) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.07),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: BackendImage(restaurant.logoImage.isNotEmpty ? restaurant.logoImage : restaurant.image, width: 54, height: 54, fit: BoxFit.cover),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      restaurant.name,
                                      style: TextStyle(
                                        fontFamily: 'BookEatSerif',
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: dark ? Colors.white : const Color(0xFF1F2125),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${restaurant.cuisine} â€¢ ${restaurant.diningStyle}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: dark ? Colors.white60 : Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(height: 1),
                          const SizedBox(height: 14),

                          // Location on the left; review/rating on the right.
                          Row(
                            children: <Widget>[
                              Icon(Icons.location_on_outlined, size: 17, color: dark ? Colors.white60 : Colors.black45),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  [restaurant.distance, restaurant.waitTime].where((e) => e.trim().isNotEmpty).join('  '),
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12.5, color: dark ? Colors.white60 : Colors.black54),
                                ),
                              ),
                              FutureBuilder<Restaurant?>(
                                future: _details(restaurant.id),
                                builder: (context, snap) {
                                  final live = snap.data;
                                  final rating = live?.rating ?? restaurant.rating;
                                  final count = live?.reviewCount ?? restaurant.reviewCount;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: const Color(0xFFFFF8E7), borderRadius: BorderRadius.circular(8)),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                                      const Icon(Icons.star_rounded, size: 16, color: Colors.amber),
                                      const SizedBox(width: 4),
                                      Text('${rating.toStringAsFixed(1)} ($count)', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF8C6200))),
                                    ]),
                                  );
                                },
                              ),
                              const SizedBox(width: 6),
                              ListenableBuilder(
                                listenable: RestaurantLikesService.instance,
                                builder: (context, _) {
                                  final likes = RestaurantLikesService.instance.getLikesCount(restaurant.id);
                                  final isLiked = RestaurantLikesService.instance.isLiked(restaurant.id);
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isLiked ? Colors.red.withValues(alpha: 0.1) : (dark ? Colors.white10 : const Color(0xFFF1F5F9)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                          size: 14,
                                          color: isLiked ? Colors.redAccent : Colors.grey,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '$likes Likes',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: isLiked ? Colors.redAccent : (dark ? Colors.white70 : Colors.black87),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          if (restaurant.priceLevel.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 8),
                            Text(
                              '${restaurant.priceLevel} price level',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: dark ? Colors.white : Colors.black87),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

              // Live restaurant profile details from backend onboarding data.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: FutureBuilder<Restaurant?>(
                    future: _details(restaurant.id),
                    builder: (context, snap) {
                      final r = snap.data;
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const SizedBox(height: 54, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
                      }
                      if (r == null) return const SizedBox.shrink();
                      final hours = r.closedToday ? 'Closed today' : '${_displayTime(r.openingTime)} - ${_displayTime(r.closingTime)}';
                      final type = _displayType(r.restaurantType);
                      final place = r.city.trim().isEmpty ? r.address.trim() : r.city.trim();
                      final cuisineLine = <String>[r.cuisine.trim(), type].where((e) => e.isNotEmpty && e != 'â€”').join(' â€¢ ');
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(color: dark ? const Color(0xFF1E2125) : Colors.white, borderRadius: BorderRadius.circular(18)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                          if (cuisineLine.isNotEmpty) Text(cuisineLine, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: dark ? Colors.white70 : const Color(0xFF555B73))),
                          if (cuisineLine.isNotEmpty) const SizedBox(height: 9),
                          Row(children:<Widget>[
                            Icon(Icons.location_on_rounded, size: 17, color: dark ? AppColors.gold : AppColors.goldDeep),
                            const SizedBox(width:6),
                            Expanded(child:Text(place.isEmpty ? 'â€”' : place, maxLines:1, overflow:TextOverflow.ellipsis, style:TextStyle(fontSize:13,color:dark?Colors.white70:const Color(0xFF555B73)))),
                            const SizedBox(width:14),
                            Icon(Icons.schedule_rounded, size:17, color:dark?AppColors.gold:AppColors.goldDeep),
                            const SizedBox(width:6),
                            Flexible(child:Text(r.closedToday ? 'Closed today' : 'Open â€¢ $hours', maxLines:1, overflow:TextOverflow.ellipsis, style:TextStyle(fontSize:13,fontWeight:FontWeight.w600,color:dark?Colors.white70:const Color(0xFF555B73)))),
                          ]),
                          if (r.address.trim().isNotEmpty && r.address.trim() != place) ...<Widget>[
                            const SizedBox(height:8),
                            Row(crossAxisAlignment:CrossAxisAlignment.start,children:<Widget>[
                              Icon(Icons.map_outlined,size:16,color:dark?Colors.white54:Colors.black45),const SizedBox(width:6),
                              Expanded(child:Text(r.address.trim(),maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:12,color:dark?Colors.white60:Colors.black54))),
                            ]),
                          ],
                        ]),
                      );
                    },
                  ),
                ),
              ),

              // Live date-scoped availability: backend only. Reservations on another date never change this date's counts.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FutureBuilder<SeatAvailabilitySnapshot>(
                    future: _availability(restaurant.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: CircularProgressIndicator()));
                      if (snapshot.hasError) return _AvailabilityMessage(icon: Icons.cloud_off_outlined,message: 'Unable to load live seat availability.',action: 'Retry',onPressed: () => _refreshAvailability(restaurant.id));
                      final live=snapshot.data!;
                      final total=live.categories.fold<int>(0,(sum,c)=>sum+c.totalTables);
                      final booked=live.categories.fold<int>(0,(sum,c)=>sum+c.bookedTables);
                      final free=live.categories.fold<int>(0,(sum,c)=>sum+c.availableTables);
                      final pct=total==0?0.0:(booked/total).clamp(0.0,1.0);
                      final today=DateTime.now(); final tomorrow=DateTime(today.year,today.month,today.day+1);
                      bool same(DateTime a,DateTime b)=>a.year==b.year&&a.month==b.month&&a.day==b.day;
                      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:<Widget>[
                        Row(children:[const Icon(Icons.chair_outlined,color:AppColors.goldDeep,size:20),const SizedBox(width:8),Text('Live Seat Availability',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800,color:dark?Colors.white:Colors.black)),const Spacer(),IconButton(onPressed:()=>_refreshAvailability(restaurant.id),icon:const Icon(Icons.refresh_rounded))]),
                        const SizedBox(height:10),
                        Row(children:[ChoiceChip(label:const Text('Today'),selected:same(_availabilityDate,today),onSelected:(_)=>_refreshAvailability(restaurant.id,date:today)),const SizedBox(width:8),ChoiceChip(label:const Text('Tomorrow'),selected:same(_availabilityDate,tomorrow),onSelected:(_)=>_refreshAvailability(restaurant.id,date:tomorrow)),const Spacer(),TextButton.icon(onPressed:()async{final d=await showDatePicker(context:context,initialDate:_availabilityDate,firstDate:DateTime(today.year,today.month,today.day),lastDate:today.add(const Duration(days:90)));if(d!=null)_refreshAvailability(restaurant.id,date:d);},icon:const Icon(Icons.calendar_month_outlined,size:17),label:Text('${_availabilityDate.day}/${_availabilityDate.month}'))]),
                        const SizedBox(height:12),
                        Row(children:[Expanded(child:_StatBox(label:'Total Tables',value:'$total',color:dark?const Color(0xFF2A2D32):const Color(0xFFF9FAFB),textColor:dark?Colors.white:Colors.black87)),const SizedBox(width:8),Expanded(child:_StatBox(label:'Booked Tables',value:'$booked',color:dark?const Color(0xFF2D1B1B):const Color(0xFFFEF3F2),textColor:const Color(0xFFD92D20))),const SizedBox(width:8),Expanded(child:_StatBox(label:'Available Tables',value:'$free',color:dark?const Color(0xFF13261C):const Color(0xFFECFDF3),textColor:const Color(0xFF12B76A)))]),
                        const SizedBox(height:10),ClipRRect(borderRadius:BorderRadius.circular(4),child:LinearProgressIndicator(value:pct,minHeight:7,backgroundColor:const Color(0xFF12B76A),color:const Color(0xFFD92D20))),const SizedBox(height:7),Row(children:[Text('${(pct*100).round()}% booked',style:Theme.of(context).textTheme.bodySmall),const Spacer(),const Icon(Icons.circle,size:8,color:Color(0xFF12B76A)),const SizedBox(width:4),const Text('Updated just now',style:TextStyle(fontSize:11.5,color:Color(0xFF12B76A),fontWeight:FontWeight.w600))]),
                        const SizedBox(height:22),Text('BY SEAT CATEGORY',style:TextStyle(fontSize:13,fontWeight:FontWeight.w800,letterSpacing:.8,color:dark?Colors.white60:Colors.black54)),const SizedBox(height:12),
                        if(live.categories.isEmpty)_AvailabilityMessage(icon:Icons.event_busy_outlined,message:'No active tables configured for this restaurant.') else ...live.categories.map((c)=>Padding(padding:const EdgeInsets.only(bottom:12),child:_SeatCategoryCard(title:'${c.capacity} Seater',subtitle:'${c.totalTables} ${c.totalTables==1?'table':'tables'}',badgeText:c.availableTables==0?'Full':'${c.availableTables} ${c.availableTables==1?'table':'tables'} free',badgeColor:const Color(0xFFECFDF3),badgeTextColor:c.availableTables==0?const Color(0xFFD92D20):const Color(0xFF12B76A),total:'${c.totalTables}',booked:'${c.bookedTables}',free:'${c.availableTables}',bookedPercent:c.totalTables==0?0:(c.bookedTables/c.totalTables).clamp(0.0,1.0),isFull:c.availableTables==0,onBook:null)))
                      ]);
                    },
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // Live Customer Reviews from backend
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FutureBuilder<List<CustomerReview>>(
                    future: _reviews(restaurant.id),
                    builder: (context, snapshot) {
                      final items = snapshot.data ?? const <CustomerReview>[];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: [
                              const Icon(Icons.rate_review_outlined, color: AppColors.goldDeep, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Customer Reviews',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: dark ? Colors.white : Colors.black,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: () => _refreshReviews(restaurant.id),
                                icon: const Icon(Icons.refresh_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (snapshot.connectionState == ConnectionState.waiting)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                            )
                          else if (snapshot.hasError)
                            _AvailabilityMessage(
                              icon: Icons.cloud_off_outlined,
                              message: 'Unable to load customer reviews right now.',
                              action: 'Retry',
                              onPressed: () => _refreshReviews(restaurant.id),
                            )
                          else if (items.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: dark ? const Color(0xFF1E2125) : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                'No customer reviews yet. Complete a booking or order to be the first to review!',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: dark ? Colors.white60 : Colors.black54,
                                ),
                              ),
                            )
                          else
                            ...items.map((rev) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _ReviewCard(review: rev),
                                )),
                        ],
                      );
                    },
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
          ),

          // Bottom Floating Sticky Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2125) : Colors.white,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            restaurant.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FutureBuilder<SeatAvailabilitySnapshot>(
                            future: _availability(restaurant.id),
                            builder: (_, snap) {
                              final live = snap.data;
                              final availableTables = live?.categories.fold<int>(0,(sum,c)=>sum+c.availableTables);
                              final text = live != null ? '$availableTables tables free â€¢ ${_availabilityDate.day}/${_availabilityDate.month}' : 'Live availability';
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(Icons.circle, size: 7, color: Color(0xFF12B76A)),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      text,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF12B76A), fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        OutlinedButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => PayBillScreen(restaurantId: restaurant.id, restaurantName: restaurant.name),
                          )),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFB78A00),
                            side: const BorderSide(color: Color(0xFFD8AC18)),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            minimumSize: const Size(0, 40),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Pay Bill', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(
                          onPressed: () async {
                            BookingDraftState.instance.restaurant = restaurant;
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setString('bookeat_booking_restaurant_id', restaurant.id);
                            if (!context.mounted) return;
                            Navigator.pushNamed(context, AppRoutes.bookingType);
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            backgroundColor: const Color(0xFF3F405E),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Book Table',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Top Status Bar Scrim to prevent content from overlapping status bar icons
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: MediaQuery.of(context).padding.top,
              color: dark ? AppColors.darkBackground : const Color(0xFFF7F7F9),
            ),
          ),
        ],
      ),
    );
  }
}



class _RestaurantInfoRow extends StatelessWidget {
  const _RestaurantInfoRow({required this.icon, required this.label, required this.value});
  final IconData icon; final String label; final String value;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      Icon(icon, size: 19, color: AppColors.goldDeep), const SizedBox(width: 10),
      SizedBox(width: 118, child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: dark ? Colors.white70 : Colors.black54))),
      Expanded(child: Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: dark ? Colors.white : Colors.black87))),
    ]);
  }
}


class _AvailabilityMessage extends StatelessWidget {
  const _AvailabilityMessage({required this.icon, required this.message, this.action, this.onPressed});
  final IconData icon;
  final String message;
  final String? action;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
    child: Row(children: <Widget>[
      Icon(icon, color: AppColors.goldDeep), const SizedBox(width: 12),
      Expanded(child: Text(message)),
      if (action != null) TextButton(onPressed: onPressed, child: Text(action!)),
    ]),
  );
}

class _ChipTag extends StatelessWidget {
  const _ChipTag({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2A2D32) : const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, color: dark ? Colors.white : Colors.black87, fontWeight: FontWeight.w500),
      ),
    );
  }
}


class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
    required this.textColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: dark ? Colors.white70 : Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}


class _SeatCategoryCard extends StatelessWidget {
  const _SeatCategoryCard({
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.total,
    required this.booked,
    required this.free,
    required this.bookedPercent,
    this.isFull = false,
    this.onBook,
  });

  final String title;
  final String subtitle;
  final String badgeText;
  final Color badgeColor;
  final Color badgeTextColor;
  final String total;
  final String booked;
  final String free;
  final double bookedPercent;
  final bool isFull;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2125) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isFull
              ? const Color(0xFFD92D20).withValues(alpha: 0.5)
              : (dark ? AppColors.gold.withValues(alpha: 0.25) : const Color(0xFFEAECF0)),
          width: isFull ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.people_alt_outlined, color: AppColors.goldDeep, size: 22),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: dark ? badgeTextColor.withValues(alpha: 0.15) : badgeColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: badgeTextColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(child: _StatBox(label: 'Total', value: total, color: dark ? const Color(0xFF2A2D32) : const Color(0xFFF9FAFB), textColor: dark ? Colors.white : Colors.black87)),
              const SizedBox(width: 8),
              Expanded(child: _StatBox(label: 'Booked', value: booked, color: dark ? const Color(0xFF2D1B1B) : const Color(0xFFFEF3F2), textColor: const Color(0xFFD92D20))),
              const SizedBox(width: 8),
              Expanded(child: _StatBox(label: 'Free', value: free, color: isFull ? (dark ? const Color(0xFF2D1B1B) : const Color(0xFFFEF3F2)) : (dark ? const Color(0xFF13261C) : const Color(0xFFECFDF3)), textColor: isFull ? const Color(0xFFD92D20) : const Color(0xFF12B76A))),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: bookedPercent,
              minHeight: 6,
              backgroundColor: const Color(0xFF12B76A),
              color: const Color(0xFFD92D20),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(
                '${(bookedPercent * 100).toInt()}% booked',
                style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54),
              ),
              const Spacer(),
              Icon(Icons.circle, size: 8, color: isFull ? const Color(0xFFD92D20) : const Color(0xFF12B76A)),
              const SizedBox(width: 4),
              Text(
                isFull ? 'Seats Full' : 'Updated now',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: isFull ? const Color(0xFFD92D20) : const Color(0xFF12B76A)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final CustomerReview review;

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final subBadges = <String>[
      if (review.foodRating != null) 'Food ${review.foodRating}/5',
      if (review.serviceRating != null) 'Service ${review.serviceRating}/5',
      if (review.ambienceRating != null) 'Ambience ${review.ambienceRating}/5',
    ];
    final dateText = _formatDate(review.createdAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2125) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.gold.withValues(alpha: 0.16),
                child: Text(
                  review.customerName.isNotEmpty ? review.customerName[0].toUpperCase() : 'D',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.goldDeep,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      review.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: dark ? Colors.white : const Color(0xFF1F2125),
                      ),
                    ),
                    if (dateText.isNotEmpty)
                      Text(
                        dateText,
                        style: TextStyle(
                          fontSize: 11,
                          color: dark ? Colors.white54 : Colors.black45,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(Icons.star_rounded, size: 15, color: Colors.amber),
                    const SizedBox(width: 3),
                    Text(
                      '${review.rating}.0',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF8C6200),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (subBadges.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: subBadges
                  .map(
                    (b) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: dark ? Colors.white10 : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        b,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: dark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (review.comment.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              review.comment.trim(),
              style: TextStyle(
                fontSize: 13,
                height: 1.38,
                color: dark ? Colors.white.withValues(alpha: 0.88) : const Color(0xFF2B2F38),
              ),
            ),
          ],
          if (review.ownerReply != null && review.ownerReply!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF262A30) : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Restaurant Reply',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.goldDeep,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    review.ownerReply!.trim(),
                    style: TextStyle(
                      fontSize: 12,
                      color: dark ? Colors.white70 : const Color(0xFF474B54),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShareRestaurantSheet extends StatefulWidget {
  const _ShareRestaurantSheet({
    required this.restaurant,
    required this.shareUrl,
  });

  final Restaurant restaurant;
  final String shareUrl;

  @override
  State<_ShareRestaurantSheet> createState() => _ShareRestaurantSheetState();
}

class _ShareRestaurantSheetState extends State<_ShareRestaurantSheet> {
  bool _copied = false;

  void _copy() {
    Clipboard.setData(ClipboardData(text: widget.shareUrl));
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link copied to clipboard! Share with friends.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _shareWhatsApp() async {
    final text = 'Check out ${widget.restaurant.name} on DiniBee!\n\n'
        '• Direct Restaurant Link:\n${widget.shareUrl}\n\n'
        '• Download DiniBee App on Google Play Store:\nhttps://play.google.com/store/apps/details?id=tech.dinibee.customer';
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _copy();
      }
    } catch (_) {
      _copy();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2125) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.share_rounded, color: AppColors.goldDeep, size: 22),
              const SizedBox(width: 8),
              const Text(
                'Share Restaurant',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF282C34) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: BackendImage(
                      widget.restaurant.logoImage.isNotEmpty
                          ? widget.restaurant.logoImage
                          : widget.restaurant.image,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.restaurant.name,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.restaurant.cuisine,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 14, color: AppColors.gold),
                          const SizedBox(width: 2),
                          Text(
                            '${widget.restaurant.rating} (${widget.restaurant.reviewCount})',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 8),
                          ListenableBuilder(
                            listenable: RestaurantLikesService.instance,
                            builder: (context, _) {
                              final count = RestaurantLikesService.instance.getLikesCount(widget.restaurant.id);
                              if (count <= 0) return const SizedBox.shrink();
                              return Row(
                                children: [
                                  const Icon(Icons.favorite_rounded, size: 12, color: Colors.redAccent),
                                  const SizedBox(width: 2),
                                  Text(
                                    '$count ${count == 1 ? "like" : "likes"}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF14171A) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.link_rounded, size: 20, color: AppColors.goldDeep),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.shareUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _copy,
                  icon: Icon(_copied ? Icons.check_circle_rounded : Icons.copy_rounded, size: 15),
                  label: Text(_copied ? 'COPIED' : 'COPY'),
                  style: TextButton.styleFrom(
                    foregroundColor: _copied ? AppColors.success : AppColors.goldDeep,
                    backgroundColor: _copied
                        ? AppColors.success.withValues(alpha: 0.12)
                        : AppColors.gold.withValues(alpha: 0.15),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF14171A) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.shop_rounded, size: 20, color: AppColors.goldDeep),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'https://play.google.com/store/apps/details?id=tech.dinibee.customer',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontFamily: 'monospace'),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(
                      text: 'https://play.google.com/store/apps/details?id=tech.dinibee.customer',
                    ));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Play Store link copied!'),
                        duration: Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: const Text('PLAY STORE'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.goldDeep,
                    backgroundColor: AppColors.gold.withValues(alpha: 0.15),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 10.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _shareWhatsApp,
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('SHARE VIA WHATSAPP'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Anyone clicking this link will open ${widget.restaurant.name} directly!',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
