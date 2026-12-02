import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../core/app_notification_service.dart';
import '../core/payment/razorpay_checkout.dart';
import '../data/chef_cooking_data.dart';
import '../data/takeaway_bag_data.dart';
import '../data/takeaway_state.dart';
import '../data/repositories/takeaway_repository.dart';
import '../data/repositories/customer_orders_repository.dart';
import '../data/repositories/takeaway_slot_repository.dart';
import '../data/repositories/discovery_repository.dart';
import '../data/repositories/menu_repository.dart';
import '../data/repositories/promotion_repository.dart';
import '../data/repositories/payment_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/models.dart';
import '../widgets/common_widgets.dart';
import '../widgets/backend_image.dart';

// ==========================================
// 1. TAKEAWAY DISCOVERY SCREEN (Screenshot 2)
// ==========================================
class TakeawayDiscoveryScreen extends StatefulWidget {
  const TakeawayDiscoveryScreen({super.key});
  @override State<TakeawayDiscoveryScreen> createState() => _TakeawayDiscoveryScreenState();
}
class _TakeawayDiscoveryScreenState extends State<TakeawayDiscoveryScreen> {
  late Future<List<Restaurant>> _future;
  String _query = '';
  @override void initState(){super.initState();_load();}
  void _load(){_future=DiscoveryRepository().searchRestaurants(serviceType:'TAKEAWAY');}
  void _open(Restaurant r){final c=TakeawayCartController.instance;c.restaurantId=r.id;c.restaurantName=r.name;c.restaurantCuisine=r.cuisine;c.restaurantImage=r.logoImage.isNotEmpty?r.logoImage:r.image;c.restaurantAddress=r.address;c.restaurantCity=r.city;c.pickupInformation=r.address.isNotEmpty?'Pickup at ${r.address}':'Pickup at ${r.name}';c.estimatedTime=r.waitTime;c.clearCart();Navigator.pushNamed(context,AppRoutes.takeawayMenu);}
  @override Widget build(BuildContext context){final dark=Theme.of(context).brightness==Brightness.dark;return Scaffold(
    backgroundColor:dark?AppColors.darkBackground:AppColors.lightBackground,
    appBar:AppBar(leading:IconButton(icon:const Icon(Icons.arrow_back_rounded),onPressed:()=>Navigator.pop(context)),title:const Text('Takeaway',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800))),
    body:RefreshIndicator(onRefresh:()async{setState(_load);await _future;},child:ListView(padding:const EdgeInsets.all(16),children:[
      TextField(onChanged:(v)=>setState(()=>_query=v.trim().toLowerCase()),decoration:const InputDecoration(hintText:'Search for restaurants or cuisines',prefixIcon:Icon(Icons.search_rounded))),
      const SizedBox(height:18),
      InkWell(onTap:()=>Navigator.pushNamed(context,AppRoutes.takeawayOnTheWay),child:Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:const Color(0xFFFFF3E0),borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFFD69E00))),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Pre-Order Takeaway (On the Way)',style:TextStyle(fontSize:16,fontWeight:FontWeight.w900)),SizedBox(height:6),Text('Order on the way. Pick up and go! Select restaurants along your route.'),SizedBox(height:12),Text('Try Takeaway On the Way',style:TextStyle(color:Color(0xFFD69E00),fontWeight:FontWeight.w800))]))),
      const SizedBox(height:22),const Text('Takeaway Restaurants',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),const SizedBox(height:12),
      FutureBuilder<List<Restaurant>>(future:_future,builder:(context,snap){if(snap.connectionState==ConnectionState.waiting)return const Center(child:Padding(padding:EdgeInsets.all(30),child:CircularProgressIndicator()));if(snap.hasError)return _ApiEmpty(message:'Unable to load takeaway restaurants.',onRetry:()=>setState(_load));final all=snap.data??const <Restaurant>[];final rows=all.where((r)=>_query.isEmpty||r.name.toLowerCase().contains(_query)||r.cuisine.toLowerCase().contains(_query)).toList();if(rows.isEmpty)return _ApiEmpty(message:'No active Takeaway restaurants are available.',onRetry:()=>setState(_load));return Column(children:rows.map((r)=>Padding(padding:const EdgeInsets.only(bottom:12),child:_LiveRestaurantCard(restaurant:r,onTap:()=>_open(r)))).toList());})
    ])),bottomNavigationBar:const BookEatBottomNavigation(currentIndex:2));}
}
class _ApiEmpty extends StatelessWidget{const _ApiEmpty({required this.message,required this.onRetry});final String message;final VoidCallback onRetry;@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:30),child:Column(children:[Text(message,textAlign:TextAlign.center),const SizedBox(height:8),TextButton(onPressed:onRetry,child:const Text('Retry'))]));}
class _LiveRestaurantCard extends StatelessWidget {
  const _LiveRestaurantCard({
    required this.restaurant,
    required this.onTap,
  });

  final Restaurant restaurant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final img = restaurant.image;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: BackendImage(
                    restaurant.logoImage.isNotEmpty
                        ? restaurant.logoImage
                        : (restaurant.image.isNotEmpty ? restaurant.image : restaurant.coverImage),
                    fit: BoxFit.cover,
                    width: 72,
                    height: 72,
                    fallbackAsset: 'assets/images/chef_cooking.png',
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurant.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(restaurant.cuisine),
                    const SizedBox(height: 6),
                    Text(
                      '★ ${restaurant.rating.toStringAsFixed(1)} (${restaurant.reviewCount})${restaurant.distance.isEmpty ? '' : '  •  ${restaurant.distance}'}',
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}


// ==========================================
// 2. RESTAURANT TAKEAWAY MENU SCREEN (Screenshot 5)
// ==========================================
class TakeawayMenuScreen extends StatefulWidget {const TakeawayMenuScreen({super.key});@override State<TakeawayMenuScreen> createState()=>_TakeawayMenuScreenState();}
class _TakeawayMenuScreenState extends State<TakeawayMenuScreen>{
  final _cart=TakeawayCartController.instance;
  late Future<List<Dish>> _future;
  String _category='All';

  @override
  void initState(){
    super.initState();
    _future=_cart.restaurantId.isEmpty?Future.value([]):MenuRepository().getRestaurantMenu(_cart.restaurantId,serviceType:'TAKEAWAY');
  }

  @override
  Widget build(BuildContext context){
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(_cart.restaurantName.isEmpty ? 'Takeaway Menu' : _cart.restaurantName),
        actions: const [BookEatCartBadgeIconButton()],
      ),
      body: FutureBuilder<List<Dish>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final menu = snap.data ?? const <Dish>[];
          if (menu.isEmpty) {
            return const Center(
              child: Padding(padding: EdgeInsets.all(24), child: Text('No Takeaway menu items are currently available.')),
            );
          }
          final cats = <String>{'All', ...menu.map((e) => e.category)}.toList();
          final visible = _category == 'All' ? menu : menu.where((e) => e.category == _category).toList();
          return Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  scrollDirection: Axis.horizontal,
                  itemCount: cats.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ChoiceChip(
                    label: Text(cats[i]),
                    selected: _category == cats[i],
                    onSelected: (_) => setState(() => _category = cats[i]),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const Divider(height: 18),
                  itemBuilder: (_, i) {
                    final d = visible[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: BackendImage(d.image, width: 64, height: 64, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  d.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: dark ? Colors.white : Colors.black87,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (d.description.trim().isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    d.description,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: dark ? Colors.white60 : Colors.black54,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '₹${d.price.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color: dark ? Colors.white : Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  minimumSize: const Size(48, 28),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  foregroundColor: AppColors.goldDeep,
                                ),
                                onPressed: () {
                                  _cart.addItem(TakeawayItem(
                                    id: d.id,
                                    name: d.name,
                                    image: d.image,
                                    price: d.price,
                                    isVeg: true,
                                    description: d.description,
                                  ));
                                  setState(() {});
                                },
                                child: const Text('ADD', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (_cart.totalItemCount > 0)
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pushNamed(context, AppRoutes.takeawayCart),
                        child: Text('View Cart • ${_cart.totalItemCount} item(s)'),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 2),
    );
  }
}

class TakeawayCartScreen extends StatelessWidget {
  const TakeawayCartScreen({super.key});

  Future<void> _applyCoupon(BuildContext context, TakeawayCartController cart) async {
    if (cart.restaurantId.isEmpty || cart.items.isEmpty) {
      showBookEatMessage(context, 'Add restaurant items before applying a coupon.');
      return;
    }
    final controller = TextEditingController(text: cart.couponCode);
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Apply Coupon'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Coupon code', hintText: 'Enter coupon code'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Apply')),
        ],
      ),
    );
    controller.dispose();
    if (code == null || code.trim().isEmpty || !context.mounted) return;
    try {
      final quote = await PromotionRepository().validateTakeaway(
        restaurantId: cart.restaurantId,
        code: code,
        amount: cart.subtotal + cart.packagingCharges + cart.taxesAndCharges,
      );
      cart.applyCoupon(code: quote.code, discountAmount: quote.discount);
      if (context.mounted) showBookEatMessage(context, 'Coupon ${quote.code} applied. You saved ₹${quote.discount.toStringAsFixed(0)}.');
    } catch (e) {
      cart.removeCoupon();
      if (context.mounted) showBookEatMessage(context, 'Coupon is invalid, expired, or not eligible for this order.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cart = TakeawayCartController.instance;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Your Cart', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        centerTitle: true,
        actions: <Widget>[
          ListenableBuilder(
            listenable: cart,
            builder: (context, _) => cart.items.isNotEmpty
                ? TextButton(
                    onPressed: () => cart.clearCart(),
                    child: const Text('Clear Cart', style: TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w700, fontSize: 12.5)),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          if (cart.items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.black26),
                  const SizedBox(height: 14),
                  const Text('Your cart is empty', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.takeawayMenu),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: const Color(0xFF1E1500),
                    ),
                    child: const Text('Explore Takeaway Menu', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }

          return Stack(
            children: <Widget>[
              ListView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 120),
                children: <Widget>[
                  // 1. Restaurant Summary Card Header
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                    ),
                    child: Row(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: BackendImage(cart.restaurantImage, width: 50, height: 50, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Text(cart.restaurantName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.stars_rounded, color: AppColors.gold, size: 15),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(cart.restaurantCuisine, style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
                              const SizedBox(height: 4),
                              Row(
                                children: <Widget>[
                                  Icon(Icons.access_time_rounded, size: 12, color: dark ? Colors.white60 : Colors.black45),
                                  const SizedBox(width: 4),
                                  Text(cart.estimatedTime, style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
                                  const SizedBox(width: 8),
                                  Text('•', style: TextStyle(color: dark ? Colors.white38 : Colors.black38)),
                                  const SizedBox(width: 8),
                                  Text(cart.pickupInformation.isNotEmpty ? cart.pickupInformation : 'Pickup at ${cart.restaurantName}', maxLines:2, overflow:TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF12B76A))),
                                ],
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => Navigator.pushNamed(context, AppRoutes.takeawayMenu),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: dark ? AppColors.gold : AppColors.goldDeep),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            minimumSize: const Size(60, 30),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text('Change ✎', style: TextStyle(fontSize: 11, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text('Items (${cart.totalItemCount})', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 10),

                  // 2. Combined Items Card Container (Matching Reference Image)
                  Container(
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                    ),
                    child: Column(
                      children: List.generate(cart.items.length, (i) {
                        final item = cart.items[i];
                        final isLast = i == cart.items.length - 1;

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            border: isLast ? null : Border(bottom: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.2) : AppColors.warmGrayBorder)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: BackendImage(item.image, width: 68, height: 68, fit: BoxFit.cover),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Row(
                                          children: <Widget>[
                                            Expanded(
                                              child: Row(
                                                children: <Widget>[
                                                  Text(item.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                                                  const SizedBox(width: 4),
                                                  const Text('⊡', style: TextStyle(color: Color(0xFF12B76A), fontSize: 12)),
                                                ],
                                              ),
                                            ),
                                            Text('₹${item.price.toInt()}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(item.description, style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54), maxLines: 2, overflow: TextOverflow.ellipsis),
                                        if (item.customizations.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 2),
                                            child: Text('Customizations: ${item.customizations}', style: TextStyle(fontSize: 10.5, color: dark ? Colors.white60 : Colors.black54, fontWeight: FontWeight.w600)),
                                          ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: <Widget>[
                                            OutlinedButton.icon(
                                              onPressed: () => showBookEatMessage(context, 'Instructions for ${item.name}...'),
                                              style: OutlinedButton.styleFrom(
                                                side: BorderSide(color: dark ? AppColors.gold : AppColors.goldDeep),
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                minimumSize: const Size(60, 28),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                              ),
                                              icon: Icon(Icons.edit_note_rounded, size: 14, color: dark ? AppColors.gold : AppColors.goldDeep),
                                              label: Text('Add Instructions', style: TextStyle(fontSize: 10.5, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                                            ),
                                            const Spacer(),
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.end,
                                              children: <Widget>[
                                                Container(
                                                  decoration: BoxDecoration(
                                                    border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.3) : AppColors.warmGrayBorder),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Row(
                                                    children: <Widget>[
                                                      InkWell(
                                                        onTap: () => cart.decrementQuantity(i),
                                                        child: Padding(
                                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                          child: Icon(Icons.remove, size: 14, color: dark ? Colors.white : Colors.black87),
                                                        ),
                                                      ),
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                                        child: Text('${item.quantity}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: dark ? Colors.white : Colors.black87)),
                                                      ),
                                                      InkWell(
                                                        onTap: () => cart.incrementQuantity(i),
                                                        child: Padding(
                                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                          child: Icon(Icons.add, size: 14, color: dark ? Colors.white : Colors.black87),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                InkWell(
                                                  onTap: () => cart.removeItem(i),
                                                  child: Row(
                                                    children: <Widget>[
                                                      Icon(Icons.delete_outline_rounded, size: 13, color: dark ? AppColors.gold : AppColors.goldDeep),
                                                      const SizedBox(width: 2),
                                                      Text('Remove', style: TextStyle(fontSize: 10.5, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Applied coupon is shown only after backend validation.
                  if (cart.couponCode.isNotEmpty && cart.discount > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF13261C) : const Color(0xFFECFDF3),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(children: <Widget>[
                        Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Color(0xFF12B76A), shape: BoxShape.circle), child: const Icon(Icons.percent_rounded, color: Colors.white, size: 14)),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                          Text('You saved ₹${cart.discount.toStringAsFixed(0)} on this order', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: dark ? const Color(0xFF34D399) : const Color(0xFF027A48))),
                          const SizedBox(height: 2),
                          Text('Coupon ${cart.couponCode} applied', style: TextStyle(fontSize: 11, color: dark ? const Color(0xFF34D399) : const Color(0xFF027A48))),
                        ])),
                        TextButton(onPressed: cart.removeCoupon, child: const Text('Remove')),
                      ]),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 4. Bill Summary Card + Attached Packaging Banner
                  Container(
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                    ),
                    child: Column(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: <Widget>[
                              _BillRow(label: 'Subtotal (${cart.totalItemCount} items)', value: '₹${cart.subtotal.toInt()}'),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Flexible(
                                          child: Text(
                                            'Restaurant Packaging Charges',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 12.5, color: dark ? Colors.white : Colors.black87),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(Icons.info_outline_rounded, size: 13, color: dark ? Colors.white60 : Colors.black45),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('₹${cart.packagingCharges.toStringAsFixed(0)}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Flexible(
                                          child: Text(
                                            'GST for Food (5%)',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 12.5, color: dark ? Colors.white : Colors.black87),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(Icons.info_outline_rounded, size: 13, color: dark ? Colors.white60 : Colors.black45),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('₹${cart.foodGst.toInt()}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Flexible(
                                          child: Text(
                                            'Govt. Taxes & Service Fee',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 12.5, color: dark ? Colors.white : Colors.black87),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(Icons.info_outline_rounded, size: 13, color: dark ? Colors.white60 : Colors.black45),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('₹${cart.serviceCharge.toInt()}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87)),
                                ],
                              ),
                              const Divider(height: 20),
                              _BillRow(label: 'To Pay', value: '₹${cart.grandTotal.toInt()}', isBold: true),
                            ],
                          ),
                        ),

                      ],
                    ),
                  ),
                ],
              ),

              // 5. Bottom Fixed Checkout Bar (Matching Reference Image)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                        OutlinedButton.icon(
                          onPressed: () => _applyCoupon(context, cart),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: dark ? AppColors.gold : AppColors.goldDeep),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            minimumSize: const Size(0, 38),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: Icon(Icons.percent_rounded, size: 13, color: dark ? AppColors.gold : AppColors.goldDeep),
                          label: Text('Apply Coupon', style: TextStyle(fontSize: 10.5, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text('₹${cart.grandTotal.toInt()}', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: dark ? Colors.white : Colors.black87)),
                            InkWell(
                              onTap: () => showBookEatMessage(context, 'Bill summary...'),
                              child: Row(
                                children: <Widget>[
                                  Text('View Details', style: TextStyle(fontSize: 10, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                                  Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: dark ? AppColors.gold : AppColors.goldDeep),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pushNamed(context, AppRoutes.takeawayCheckout),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                              minimumSize: const Size(0, 42),
                              backgroundColor: AppColors.gold,
                              foregroundColor: const Color(0xFF1E1500),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text('Proceed to Checkout', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                                  SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_rounded, size: 15),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 2),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({required this.label, required this.value, this.isBold = false});
  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isBold ? 14.5 : 12.5,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w500,
              color: dark ? Colors.white : Colors.black87,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 13,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: dark ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 4. PICKUP DETAILS & CHECKOUT SCREEN (Reference Image: Pickup Details)
// ==========================================
class TakeawayCheckoutScreen extends StatefulWidget {
  const TakeawayCheckoutScreen({super.key});

  @override
  State<TakeawayCheckoutScreen> createState() => _TakeawayCheckoutScreenState();
}

class _TakeawayCheckoutScreenState extends State<TakeawayCheckoutScreen> {
  int _selectedDateIndex = 0;
  int _selectedTimeIndex = 0;
  late final List<DateTime> _dateValues = _buildDateValues();
  late final List<String> _dates = _buildDates();
  List<TakeawayPickupSlot> _slots = const [];
  bool _loadingSlots = true;

  static List<DateTime> _buildDateValues() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List<DateTime>.generate(5, (i) => today.add(Duration(days: i)));
  }

  static List<String> _buildDates() {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List<String>.generate(5, (i) {
      final d = today.add(Duration(days: i));
      final prefix = i == 0 ? 'Today' : weekdays[d.weekday - 1];
      return '$prefix\n${d.day} ${months[d.month - 1]}';
    });
  }

  final _cart = TakeawayCartController.instance;
  final _slotRepo = TakeawaySlotRepository();

  @override
  void initState() {
    super.initState();
    _loadSlots();
    _loadReadOnlyCustomerProfile();
  }


  Future<void> _loadReadOnlyCustomerProfile() async {
    // Source of truth is the authenticated backend profile. Cached values are
    // used only if the profile request is temporarily unavailable.
    final repo = AuthRepository();
    final live = await repo.getProfile();
    final cached = await repo.getCachedUserProfile();
    final first = (live?['firstName'] ?? cached['firstName'] ?? '').toString().trim();
    final last = (live?['lastName'] ?? cached['lastName'] ?? '').toString().trim();
    _cart.fullName = '$first $last'.trim();
    _cart.phoneNumber = (live?['phoneNumber'] ?? cached['phone'] ?? '').toString().trim();
    _cart.emailAddress = (live?['email'] ?? cached['email'] ?? '').toString().trim();
    if (mounted) setState(() {});
  }

  Widget _customerDetailRow(IconData icon, String label, String value, bool dark) {
    final display = value.trim().isEmpty ? 'Not provided' : value.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.goldDeep),
          const SizedBox(width: 10),
          SizedBox(
            width: 94,
            child: Text(label, style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              display,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadSlots() async {
    setState(() { _loadingSlots = true; _selectedTimeIndex = 0; });
    try {
      final slots = await _slotRepo.list(_cart.restaurantId, _dateValues[_selectedDateIndex]);
      if (!mounted) return;
      final nowUtc = DateTime.now().toUtc();
      final validSlots = _selectedDateIndex == 0
          ? slots.where((s) {
              final parsed = DateTime.tryParse(s.startsAt)?.toUtc();
              return parsed != null && parsed.isAfter(nowUtc);
            }).toList()
          : slots;
      setState(() { _slots = validSlots; _loadingSlots = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() { _slots = const []; _loadingSlots = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: <Widget>[
            Text('Pickup Details', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
            Text('Step 1 of 3', style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
          ],
        ),
        centerTitle: true,
        actions: <Widget>[
          const BookEatCartBadgeIconButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: <Widget>[
          ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 110),
            children: <Widget>[
              // 1. Restaurant Card Header (Circled #1 in Screenshot)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2125) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                ),
                child: Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: BackendImage(_cart.restaurantImage, width: 52, height: 52, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  _cart.restaurantName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.stars_rounded, color: AppColors.gold, size: 15),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(_cart.restaurantCuisine, style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
                          const SizedBox(height: 4),
                          Row(
                            children: <Widget>[
                              Icon(Icons.access_time_rounded, size: 12, color: dark ? Colors.white60 : Colors.black45),
                              const SizedBox(width: 4),
                              Text(_cart.estimatedTime, style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
                              const SizedBox(width: 6),
                              Text('•', style: TextStyle(color: dark ? Colors.white38 : Colors.black38)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _cart.pickupInformation.isNotEmpty ? _cart.pickupInformation : 'Pickup at ${_cart.restaurantName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF12B76A)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF13261C) : const Color(0xFFEAF7EE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _cart.couponCode.isNotEmpty ? 'Coupon\n${_cart.couponCode}' : 'Pickup',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: dark ? const Color(0xFF34D399) : const Color(0xFF027A48), height: 1.1),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              Text('Pickup Time', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
              const SizedBox(height: 12),

              // Date Selection Cards
              Text('Select Date', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87)),
              const SizedBox(height: 8),
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _dates.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final isSel = i == _selectedDateIndex;
                    const isMore = false;

                    return GestureDetector(
                      onTap: () { setState(() => _selectedDateIndex = i); _loadSlots(); },
                      child: Container(
                        width: 72,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSel ? (dark ? const Color(0xFF2B2312) : const Color(0xFFFFFDF5)) : (dark ? const Color(0xFF1E2125) : Colors.white),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSel ? AppColors.gold : (dark ? AppColors.gold.withValues(alpha: 0.2) : AppColors.warmGrayBorder), width: isSel ? 1.8 : 1),
                        ),
                        child: isMore
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Icon(Icons.calendar_month_outlined, size: 16, color: dark ? Colors.white60 : Colors.black54),
                                  const SizedBox(height: 2),
                                  Text('More\nDates', textAlign: TextAlign.center, style: TextStyle(fontSize: 10.5, color: dark ? Colors.white60 : Colors.black54, fontWeight: FontWeight.w600, height: 1.1)),
                                ],
                              )
                            : Text(
                                _dates[i],
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11.5, fontWeight: isSel ? FontWeight.w800 : FontWeight.w600, color: isSel ? (dark ? AppColors.gold : AppColors.goldDeep) : (dark ? Colors.white : Colors.black87), height: 1.2),
                              ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              // Time Selection Cards
              Text('Select Pickup Time', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87)),
              const SizedBox(height: 8),
              SizedBox(
                height: 56,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _loadingSlots ? 1 : (_slots.isEmpty ? 1 : _slots.length),
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final isSel = !_loadingSlots && _slots.isNotEmpty && i == _selectedTimeIndex;
                    const isMore = false;

                    return GestureDetector(
                      onTap: (_loadingSlots || _slots.isEmpty) ? null : () => setState(() => _selectedTimeIndex = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSel ? (dark ? const Color(0xFF2B2312) : const Color(0xFFFFFDF5)) : (dark ? const Color(0xFF1E2125) : Colors.white),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSel ? AppColors.gold : (dark ? AppColors.gold.withValues(alpha: 0.2) : AppColors.warmGrayBorder), width: isSel ? 1.8 : 1),
                        ),
                        child: isMore
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Text('More', style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54, fontWeight: FontWeight.w600)),
                                  Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: dark ? Colors.white60 : Colors.black54),
                                ],
                              )
                            : Text(
                                _loadingSlots ? 'Loading...' : (_slots.isEmpty ? 'No pickup slots' : _slots[i].label),
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11, fontWeight: isSel ? FontWeight.w800 : FontWeight.w600, color: isSel ? (dark ? AppColors.gold : AppColors.goldDeep) : (dark ? Colors.white : Colors.black87), height: 1.2),
                              ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: dark ? const Color(0xFF2B2312) : const Color(0xFFFFF9E6), borderRadius: BorderRadius.circular(10)),
                child: const Row(
                  children: <Widget>[
                    Icon(Icons.info_outline_rounded, size: 16, color: AppColors.goldDeep),
                    SizedBox(width: 8),
                    Expanded(child: Text('You will get a notification once your order is ready for pickup.', style: TextStyle(fontSize: 11.5, color: AppColors.goldDeep, fontWeight: FontWeight.w600))),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Text('Your Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      key: ValueKey<String>('checkout-name-${_cart.fullName}'),
                      initialValue: _cart.fullName,
                      readOnly: false,
                      enableInteractiveSelection: true,
                      textInputAction: TextInputAction.next,
                      onChanged: (value) => _cart.fullName = value,
                      style: TextStyle(color: dark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        labelStyle: TextStyle(color: dark ? Colors.white70 : Colors.black54),
                        prefixIcon: const Icon(Icons.person_outline_rounded, color: AppColors.goldDeep, size: 19),
                        fillColor: dark ? const Color(0xFF1E2125) : Colors.white,
                        filled: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.4)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey<String>('checkout-phone-${_cart.phoneNumber}'),
                      initialValue: _cart.phoneNumber,
                      readOnly: false,
                      enableInteractiveSelection: true,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      onChanged: (value) => _cart.phoneNumber = value,
                      style: TextStyle(color: dark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        labelText: 'Phone Number',
                        labelStyle: TextStyle(color: dark ? Colors.white70 : Colors.black54),
                        prefixIcon: const Icon(Icons.phone_outlined, color: AppColors.goldDeep, size: 19),
                        fillColor: dark ? const Color(0xFF1E2125) : Colors.white,
                        filled: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.4)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: ValueKey<String>('checkout-email-${_cart.emailAddress}'),
                initialValue: _cart.emailAddress,
                readOnly: false,
                enableInteractiveSelection: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onChanged: (value) => _cart.emailAddress = value,
                style: TextStyle(color: dark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  labelStyle: TextStyle(color: dark ? Colors.white70 : Colors.black54),
                  prefixIcon: const Icon(Icons.email_outlined, color: AppColors.goldDeep, size: 19),
                  fillColor: dark ? const Color(0xFF1E2125) : Colors.white,
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.4)),
                ),
              ),

              const SizedBox(height: 20),

              Text('Pickup Instructions (Optional)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
              const SizedBox(height: 10),
              TextFormField(
                maxLines: 3,
                style: TextStyle(color: dark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  hintText: 'Any instructions for the restaurant (e.g. extra sauce, no cutlery)',
                  hintStyle: TextStyle(fontSize: 12, color: dark ? Colors.white38 : Colors.black38),
                  counterText: '0/120',
                  fillColor: dark ? const Color(0xFF1E2125) : Colors.white,
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder)),
                ),
              ),

              const SizedBox(height: 16),

              // Pickup Location Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2125) : const Color(0xFFFFFDF5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.gold.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: dark ? const Color(0xFF2B2312) : const Color(0xFFFFF4D6), shape: BoxShape.circle),
                      child: const Icon(Icons.location_on_outlined, color: AppColors.goldDeep, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Pickup at Restaurant', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                          const SizedBox(height: 2),
                          Text('Pickup address will be loaded from the restaurant profile', style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: dark ? Colors.white60 : Colors.black45, size: 20),
                  ],
                ),
              ),
            ],
          ),

          // 5. Bottom Fixed Checkout Bar (Circled #2 in Screenshot)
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text('Payable Amount', style: TextStyle(fontSize: 10.5, color: dark ? Colors.white60 : Colors.black54)),
                        Row(
                          children: <Widget>[
                            Text('₹${_cart.grandTotal.toInt()}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: dark ? Colors.white : Colors.black87)),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => showBookEatMessage(context, 'Detailed bill summary...'),
                              child: Row(
                                children: <Widget>[
                                  Text('View Details', style: TextStyle(fontSize: 11, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                                  Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: dark ? AppColors.gold : AppColors.goldDeep),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final name = _cart.fullName.trim();
                          final phone = _cart.phoneNumber.trim();
                          final email = _cart.emailAddress.trim();
                          if (name.isEmpty || phone.isEmpty || email.isEmpty) {
                            showBookEatMessage(context, 'Enter the customer name, phone number and email for this order.');
                            return;
                          }
                          _cart.fullName = name;
                          _cart.phoneNumber = phone;
                          _cart.emailAddress = email;
                          _cart.selectedDate = _dates[_selectedDateIndex].replaceAll('\n', ' ');
                          if (_slots.isEmpty) { showBookEatMessage(context, 'No pickup slots are available for this date.'); return; }
                          _cart.selectedTime = _slots[_selectedTimeIndex].startsAt;
                          Navigator.pushNamed(context, AppRoutes.takeawayConfirmOrder);
                        },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                          minimumSize: const Size(0, 42),
                          backgroundColor: AppColors.gold,
                          foregroundColor: const Color(0xFF1E1500),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text('Continue to Payment', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_forward_rounded, size: 15),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 2),
    );
  }
}


// ==========================================
// 5. CONFIRM ORDER SCREEN (Step 2 of 3) - Screenshot 2
// ==========================================
// ==========================================
// 5. CONFIRM ORDER SCREEN (Step 2 of 3) - Screenshot 2
// ==========================================
class TakeawayConfirmOrderScreen extends StatefulWidget {
  const TakeawayConfirmOrderScreen({super.key});

  @override
  State<TakeawayConfirmOrderScreen> createState() => _TakeawayConfirmOrderScreenState();
}

class _TakeawayConfirmOrderScreenState extends State<TakeawayConfirmOrderScreen> {
  String _selectedPaymentMethod = 'razorpay';

  @override
  void initState() {
    super.initState();
    _loadCustomerDetails();
  }

  Future<void> _loadCustomerDetails() async {
    final cart = TakeawayCartController.instance;
    if (cart.fullName.trim().isNotEmpty && cart.phoneNumber.trim().isNotEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final first = prefs.getString('bookeat_user_firstName') ?? '';
    final last = prefs.getString('bookeat_user_lastName') ?? '';
    cart.fullName = cart.fullName.trim().isNotEmpty ? cart.fullName : '$first $last'.trim();
    cart.phoneNumber = cart.phoneNumber.trim().isNotEmpty ? cart.phoneNumber : (prefs.getString('bookeat_user_phone') ?? '');
    cart.emailAddress = cart.emailAddress.trim().isNotEmpty ? cart.emailAddress : (prefs.getString('bookeat_user_email') ?? '');
    if (mounted) setState(() {});
  } // Options: 'cod', 'upi', 'card', 'netbanking'

  String _formatPickupTime(String value) {
    if (value.trim().isEmpty) return '—';
    final d = DateTime.tryParse(value)?.toLocal();
    if (d != null) {
      final suffix = d.hour >= 12 ? 'PM' : 'AM';
      final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
      return '$h:${d.minute.toString().padLeft(2, '0')} $suffix';
    }
    if (value.contains('T')) {
      final parts = value.split('T');
      if (parts.length > 1) {
        String timePart = parts[1].split('.')[0];
        if (timePart.contains('+')) timePart = timePart.split('+')[0];
        final hms = timePart.split(':');
        if (hms.length >= 2) {
          final h = int.tryParse(hms[0]);
          final m = int.tryParse(hms[1]);
          if (h != null && m != null) {
            final period = h >= 12 ? 'PM' : 'AM';
            final hour = h % 12 == 0 ? 12 : h % 12;
            return '$hour:${m.toString().padLeft(2, '0')} $period';
          }
        }
      }
    }
    final col = value.split(':');
    if (col.length >= 2) {
      final h = int.tryParse(col[0]);
      final m = int.tryParse(col[1]);
      if (h != null && m != null) {
        final period = h >= 12 ? 'PM' : 'AM';
        final hour = h % 12 == 0 ? 12 : h % 12;
        return '$hour:${m.toString().padLeft(2, '0')} $period';
      }
    }
    return value;
  }

  IconData _getPaymentIcon(String method) {
    return switch (method) {
      'cod' => Icons.payments_rounded,
      'card' => Icons.credit_card_rounded,
      'netbanking' => Icons.account_balance_rounded,
      _ => Icons.account_balance_wallet_rounded,
    };
  }

  Color _getPaymentIconColor(String method) {
    return switch (method) {
      'cod' => const Color(0xFF027A48),
      'card' => const Color(0xFF2563EB),
      'netbanking' => const Color(0xFF7C3AED),
      _ => AppColors.goldDeep,
    };
  }

  String _getPaymentTitle(String method) {
    return switch (method) {
      'cod' => 'Cash on Delivery (Pay at Pickup)',
      'card' => 'Credit / Debit Card',
      'netbanking' => 'Net Banking',
      'upi' => 'UPI',
      _ => 'UPI',
    };
  }

  String _getPaymentSubtitle(String method, int amount) {
    return switch (method) {
      'cod' => 'Pay ₹$amount cash at restaurant pickup',
      'card' => 'Visa •••• 4242',
      'netbanking' => 'HDFC / SBI / ICICI Bank',
      'upi' => 'Pay securely using any UPI app',
      _ => 'Pay securely using UPI',
    };
  }

  void _showPaymentMethodPicker(BuildContext context, bool dark) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Text(
                    'Select Payment Method',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: dark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              _buildPaymentOptionTile(
                id: 'upi',
                title: 'UPI',
                subtitle: 'Google Pay, PhonePe, Paytm and other UPI apps',
                icon: Icons.verified_user_rounded,
                iconColor: AppColors.goldDeep,
                badgeText: 'SECURE',
                dark: dark,
                sheetContext: sheetContext,
              ),
              _buildPaymentOptionTile(id:'card',title:'Credit / Debit Card',subtitle:'Pay securely with card via Razorpay',icon:Icons.credit_card_rounded,iconColor:const Color(0xFF2563EB),dark:dark,sheetContext:sheetContext),
              _buildPaymentOptionTile(id:'netbanking',title:'Net Banking',subtitle:'Pay securely from your bank via Razorpay',icon:Icons.account_balance_rounded,iconColor:const Color(0xFF7C3AED),dark:dark,sheetContext:sheetContext),
              _buildPaymentOptionTile(id:'cod',title:'Cash / Pay at Restaurant',subtitle:'Pay cash when collecting your takeaway',icon:Icons.payments_rounded,iconColor:const Color(0xFF027A48),dark:dark,sheetContext:sheetContext),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPaymentOptionTile({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool dark,
    required BuildContext sheetContext,
    String? badgeText,
  }) {
    final isSelected = _selectedPaymentMethod == id;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedPaymentMethod = id);
        Navigator.pop(sheetContext);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? (dark ? const Color(0xFF2B2312) : const Color(0xFFFFF9EE))
              : (dark ? const Color(0xFF181B1F) : const Color(0xFFF9FAFB)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.goldDeep
                : (dark ? Colors.white12 : AppColors.warmGrayBorder),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: dark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF027A48),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badgeText,
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: dark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: isSelected ? AppColors.goldDeep : (dark ? Colors.white38 : Colors.black26),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cart = TakeawayCartController.instance;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Confirm Order', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
            Text('Step 2 of 3', style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
          ],
        ),
        actions: <Widget>[
          const BookEatCartBadgeIconButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          return Stack(
            children: <Widget>[
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                children: <Widget>[
                  // Restaurant Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                    ),
                    child: Row(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: BackendImage(cart.restaurantImage, width: 50, height: 50, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(cart.restaurantName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                              Text(cart.restaurantCuisine, style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
                              const SizedBox(height: 4),
                              Row(
                                children: <Widget>[
                                  Text(cart.estimatedTime, style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
                                  const SizedBox(width: 8),
                                  Text('•', style: TextStyle(color: dark ? Colors.white38 : Colors.black38)),
                                  const SizedBox(width: 8),
                                  const Text('Free pickup', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF12B76A))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Your Order (3 items) Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text('Your Order (${cart.totalItemCount} items)', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => Navigator.pushNamed(context, AppRoutes.takeawayCart),
                              child: Text('Edit Items ✎', style: TextStyle(fontSize: 11.5, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(cart.items.length, (i) {
                          final item = cart.items[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: <Widget>[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: BackendImage(item.image, width: 44, height: 44, fit: BoxFit.cover),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(item.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87)),
                                      Text('₹${item.price.toInt()}', style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54)),
                                    ],
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.3) : AppColors.warmGrayBorder),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      IconButton(
                                        icon: Icon(Icons.remove, size: 14, color: dark ? Colors.white : Colors.black87),
                                        onPressed: () => cart.decrementQuantity(i),
                                        padding: const EdgeInsets.all(2),
                                        constraints: const BoxConstraints(),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                        child: Text('${item.quantity}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: dark ? Colors.white : Colors.black87)),
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.add, size: 14, color: dark ? Colors.white : Colors.black87),
                                        onPressed: () => cart.incrementQuantity(i),
                                        padding: const EdgeInsets.all(2),
                                        constraints: const BoxConstraints(),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text('₹${item.totalPrice.toInt()}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                              ],
                            ),
                          );
                        }),
                        const Divider(height: 16),
                        Center(
                          child: TextButton.icon(
                            onPressed: () => Navigator.pushNamed(context, AppRoutes.takeawayMenu),
                            icon: Icon(Icons.add_circle_outline_rounded, size: 16, color: dark ? AppColors.gold : AppColors.goldDeep),
                            label: Text('Add more items', style: TextStyle(fontSize: 12, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Pickup Details Summary Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text('Pickup Details', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Text('Change ✎', style: TextStyle(fontSize: 11.5, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Row(
                                children: <Widget>[
                                  const Icon(Icons.calendar_month_outlined, size: 16, color: AppColors.goldDeep),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text('Pickup Date', style: TextStyle(fontSize: 10.5, color: dark ? Colors.white60 : Colors.black45)),
                                        Text(
                                          cart.selectedDate,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Row(
                                children: <Widget>[
                                  const Icon(Icons.access_time_rounded, size: 16, color: AppColors.goldDeep),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text('Pickup Time', style: TextStyle(fontSize: 10.5, color: dark ? Colors.white60 : Colors.black45)),
                                        Text(
                                          _formatPickupTime(cart.selectedTime),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            const Icon(Icons.location_on_outlined, size: 16, color: AppColors.goldDeep),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text('Pickup At', style: TextStyle(fontSize: 10.5, color: dark ? Colors.white60 : Colors.black45)),
                                  Text(cart.restaurantName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: dark ? Colors.white : Colors.black87)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            const Icon(Icons.person_outline_rounded, size: 16, color: AppColors.goldDeep),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text('Customer Details', style: TextStyle(fontSize: 10.5, color: dark ? Colors.white60 : Colors.black45)),
                                  Text(
                                    '${cart.fullName}  |  ${cart.phoneNumber}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: dark ? Colors.white : Colors.black87),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Payment Summary Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Payment Summary', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                        const SizedBox(height: 10),
                        _BillRow(label: 'Subtotal (${cart.totalItemCount} items)', value: '₹${cart.subtotal.toInt()}'),
                        const SizedBox(height: 6),
                        _BillRow(label: 'Restaurant Packaging Charges', value: '₹${cart.packagingCharges.toStringAsFixed(0)}'),
                        const SizedBox(height: 6),
                        _BillRow(label: 'GST for Food (5%)', value: '₹${cart.foodGst.toInt()}'),
                        const SizedBox(height: 6),
                        _BillRow(label: 'Govt. Taxes & Service Fee', value: '₹${cart.serviceCharge.toInt()}'),
                        const Divider(height: 16),
                        _BillRow(label: 'To Pay', value: '₹${cart.grandTotal.toInt()}', isBold: true),
                        if (cart.couponCode.isNotEmpty && cart.discount > 0) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: dark ? const Color(0xFF13261C) : const Color(0xFFECFDF3), borderRadius: BorderRadius.circular(10)),
                            child: Row(children: <Widget>[
                              const Icon(Icons.percent_rounded, color: Color(0xFF12B76A), size: 16),
                              const SizedBox(width: 8),
                              Expanded(child: Text('Coupon ${cart.couponCode}: saved ₹${cart.discount.toStringAsFixed(0)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: dark ? const Color(0xFF34D399) : const Color(0xFF027A48)))),
                            ]),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Payment Method Box (Interactive with Cash on Delivery & UPI)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text('Payment Method', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => _showPaymentMethodPicker(context, dark),
                              child: Text('Change ✎', style: TextStyle(fontSize: 11.5, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => _showPaymentMethodPicker(context, dark),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: dark ? const Color(0xFF181B1F) : const Color(0xFFFFFDF8),
                              border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.3) : AppColors.gold.withValues(alpha: 0.4)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _getPaymentIconColor(_selectedPaymentMethod).withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _getPaymentIcon(_selectedPaymentMethod),
                                    color: _getPaymentIconColor(_selectedPaymentMethod),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        _getPaymentTitle(_selectedPaymentMethod),
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87),
                                      ),
                                      Text(
                                        _getPaymentSubtitle(_selectedPaymentMethod, cart.grandTotal.toInt()),
                                        style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.check_circle_rounded, color: Color(0xFF12B76A), size: 20),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Bottom Place Order Bar
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text('₹${cart.grandTotal.toInt()}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: dark ? Colors.white : Colors.black87)),
                            InkWell(
                              onTap: () => showBookEatMessage(context, 'Bill summary...'),
                              child: Row(
                                children: <Widget>[
                                  Text('View Details', style: TextStyle(fontSize: 11.5, color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
                                  Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: dark ? AppColors.gold : AppColors.goldDeep),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              TakeawayOrderSummary? created;
                              CustomerNotificationService.isCheckoutInProgress = true;
                              try {
                                created = await TakeawayRepository().create(
                                  restaurantId: cart.restaurantId,
                                  items: cart.items.map((item) => <String,dynamic>{
                                    'menuItemId': item.id, 'variantId': null, 'addonIds': <String>[],
                                    'quantity': item.quantity, 'notes': item.instructions,
                                  }).toList(),
                                  specialInstructions: cart.pickupInstructions,
                                  pickupTime: cart.selectedTime,
                                );
                                CustomerNotificationService.pendingCheckoutOrderId = created.id;
                                CustomerNotificationService.pendingCheckoutOrderNumber = created.orderNumber;

                                // DiniBee customer payments use Razorpay only. The order is
                                // shown as confirmed only after Razorpay + server verification.
                                final payment = await PaymentRepository().createTakeaway(
                                  orderId: created.id, cash: _selectedPaymentMethod == 'cod',
                                  couponCode: cart.couponCode.isEmpty ? null : cart.couponCode,
                                );
                                if (_selectedPaymentMethod == 'cod') {
                                  cart.lastOrderId = created.id;
                                  CustomerNotificationService.onCheckoutSuccess(created.id);
                                  if (!context.mounted) return;
                                  Navigator.pushNamed(context, AppRoutes.takeawayOrderConfirmed, arguments: created);
                                  return;
                                }
                                if (payment.publicKey.isEmpty || payment.gatewayOrderId.isEmpty) {
                                  throw Exception('Razorpay is not configured for this restaurant.');
                                }
                                final razorpay = await openRazorpayCheckout(
                                  key: payment.publicKey, orderId: payment.gatewayOrderId,
                                  amount: payment.amount, description: 'DiniBee Takeaway',
                                );
                                final verified = await PaymentRepository().verify(
                                  paymentId: payment.id, gatewayPaymentId: razorpay.paymentId, signature: razorpay.signature,
                                );
                                if (verified.status.toUpperCase() != 'SUCCESS') {
                                  throw Exception('Payment was not verified.');
                                }
                                cart.lastOrderId = created.id;
                                CustomerNotificationService.onCheckoutSuccess(created.id);
                                if (!context.mounted) return;
                                Navigator.pushNamed(context, AppRoutes.takeawayOrderConfirmed, arguments: created);
                              } on DioException catch (e) {
                                if (created != null && _selectedPaymentMethod != 'cod') {
                                  CustomerNotificationService.onCheckoutCancelled(created.id, created.orderNumber);
                                  try {
                                    await TakeawayRepository().cancel(created.id, reason: 'Payment was not completed by customer');
                                  } catch (_) {}
                                }
                                if (!context.mounted) return;
                                final body = e.response?.data;
                                String message = 'Unable to place order. Please try again.';
                                if (body is Map) {
                                  final serverMessage = body['message'] ?? body['error'];
                                  if (serverMessage != null && serverMessage.toString().trim().isNotEmpty) {
                                    message = serverMessage.toString();
                                  }
                                } else if (e.response?.statusCode == 500) {
                                  message = 'Server error occurred while placing order. Please try again.';
                                }
                                showBookEatMessage(context, message);
                              } catch (e) {
                                if (created != null && _selectedPaymentMethod != 'cod') {
                                  CustomerNotificationService.onCheckoutCancelled(created.id, created.orderNumber);
                                  try {
                                    await TakeawayRepository().cancel(created.id, reason: 'Payment was not completed by customer');
                                  } catch (_) {}
                                }
                                if (!context.mounted) return;
                                String message = 'Unable to place order. Please try again.';
                                if (e is StateError) {
                                  message = e.message;
                                } else if (e is Exception) {
                                  message = e.toString().replaceFirst('Exception: ', '');
                                }
                                if (message.toLowerCase().contains('cancelled') || message.toLowerCase().contains('closed') || message.toLowerCase().contains('failed')) {
                                  message = 'Payment was not completed. Your order has not been placed.';
                                }
                                showBookEatMessage(context, message);
                              } finally {
                                CustomerNotificationService.isCheckoutInProgress = false;
                                CustomerNotificationService.pendingCheckoutOrderId = null;
                                CustomerNotificationService.pendingCheckoutOrderNumber = null;
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              minimumSize: const Size(0, 44),
                              backgroundColor: AppColors.gold,
                              foregroundColor: const Color(0xFF1E1500),
                              elevation: 2,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    _selectedPaymentMethod == 'cod' ? 'Place Order • Pay at Restaurant' : 'Pay ₹${cart.grandTotal.toInt()} Securely',
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.arrow_forward_rounded, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ==========================================
// 6. ORDER CONFIRMED SCREEN (Step 3 of 3) - Screenshot 3
// ==========================================
String _friendlyDateTime(String value) {
  final d = DateTime.tryParse(value)?.toLocal();
  if (d == null) return value;
  final suffix = d.hour >= 12 ? 'PM' : 'AM';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}  $h:${d.minute.toString().padLeft(2,'0')} $suffix';
}

class TakeawayOrderConfirmedScreen extends StatelessWidget {
  const TakeawayOrderConfirmedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cart = TakeawayCartController.instance;
    final arg = ModalRoute.of(context)?.settings.arguments;
    final createdOrder = arg is TakeawayOrderSummary ? arg : null;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Order Confirmed', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
            Text('Step 3 of 3', style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
          ],
        ),
        actions: <Widget>[
          TextButton.icon(
            onPressed: () => showBookEatMessage(context, 'Support team contacted.'),
            icon: Icon(Icons.headset_mic_outlined, size: 18, color: dark ? AppColors.gold : AppColors.goldDeep),
            label: Text('Help', style: TextStyle(color: dark ? AppColors.gold : AppColors.goldDeep, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          // 1. Hero Confirmation Row (Matching Reference Image)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Green Checkmark with Double Glow & Confetti Ring
              Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dark ? const Color(0xFF13261C) : const Color(0xFFEAF7EE),
                    ),
                  ),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF027A48),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Color(0x33027A48),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 38),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Your order is confirmed!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: dark ? Colors.white : Colors.black87)),
                    const SizedBox(height: 4),
                    Text(
                      'We\'ve received your order and it will be ready for pickup.',
                      style: TextStyle(fontSize: 12, color: dark ? Colors.white70 : Colors.black54, height: 1.25),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF1E2125) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(createdOrder == null ? 'Order ID unavailable' : 'Order ID: ${createdOrder.orderNumber.isEmpty ? createdOrder.id : createdOrder.orderNumber}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87)),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => showBookEatMessage(context, createdOrder == null ? 'Order ID unavailable' : 'Order ID: ${createdOrder.orderNumber.isEmpty ? createdOrder.id : createdOrder.orderNumber}'),
                            child: Icon(Icons.content_copy_rounded, size: 14, color: dark ? Colors.white60 : Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // 2. Pickup Ready Time Card (Matching Reference Image)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2125) : const Color(0xFFFFFDF5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.3) : AppColors.gold.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Order will be ready for pickup', style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54)),
                          const SizedBox(height: 4),
                          Text(
                            createdOrder != null && createdOrder.pickupTime.isNotEmpty ? _friendlyDateTime(createdOrder.pickupTime) : (cart.selectedTime.isEmpty ? 'ASAP' : _friendlyDateTime(cart.selectedTime)),
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFFD69E00)),
                          ),
                          const SizedBox(height: 3),
                          Text(cart.selectedDate, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: dark ? Colors.white : Colors.black87)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Takeaway Kraft Bag Illustration Image
                    Image.asset(
                      'assets/images/takeaway_bag.png',
                      width: 95,
                      height: 95,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.memory(
                          kTakeawayBagBytes,
                          width: 95,
                          height: 95,
                          fit: BoxFit.contain,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF2B2312) : const Color(0xFFFFF9E6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: <Widget>[
                      Icon(Icons.info_outline_rounded, size: 15, color: AppColors.goldDeep),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You will get a notification once your order is ready.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.goldDeep, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Order Summary Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2125) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text('Order Summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                    const Spacer(),
                    Text('${cart.totalItemCount} Item${cart.totalItemCount == 1 ? '' : 's'}', style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54)),
                  ],
                ),
                const SizedBox(height: 12),
                ...List.generate(cart.items.length, (i) {
                  final item = cart.items[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: BackendImage(item.image, width: 36, height: 36, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(item.name, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: dark ? Colors.white : Colors.black87)),
                        ),
                        Text('x${item.quantity}', style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54)),
                        const SizedBox(width: 12),
                        Text('₹${item.totalPrice.toInt()}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                      ],
                    ),
                  );
                }),
                const Divider(height: 16),
                _BillRow(label: 'Total Paid', value: '₹${cart.grandTotal.toInt()}', isBold: true),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Pickup Details Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2125) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text('Pickup Details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: () => showBookEatMessage(context, 'Opening maps...'),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: dark ? AppColors.gold : AppColors.goldDeep),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: const Size(64, 30),
                      ),
                      icon: Icon(Icons.near_me_outlined, size: 14, color: dark ? AppColors.gold : AppColors.goldDeep),
                      label: Text('Get Directions', style: TextStyle(fontSize: 10.5, color: dark ? AppColors.gold : AppColors.goldDeep)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(cart.restaurantName, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                Text('Pickup address will be loaded from the restaurant profile', style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Savings Alert Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.workspace_premium_rounded, color: Color(0xFF12B76A), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    cart.discount > 0 ? 'Yay! You saved ₹${cart.discount.toStringAsFixed(0)} with ${cart.couponCode}.\nThanks for using DiniBee 😊' : 'Thanks for using DiniBee 😊',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF027A48)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Main Action Buttons
          ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              backgroundColor: AppColors.gold,
              foregroundColor: const Color(0xFF1E1500),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text('Track Order Status', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Back to Home', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 7. TAKEAWAY ORDER STATUS TRACKER SCREEN (Screenshot 4)
// ==========================================
class TakeawayOrderStatusScreen extends StatefulWidget {
  const TakeawayOrderStatusScreen({super.key});

  @override
  State<TakeawayOrderStatusScreen> createState() => _TakeawayOrderStatusScreenState();
}

class _TakeawayOrderStatusScreenState extends State<TakeawayOrderStatusScreen> {
  List<TrackedCustomerOrder>? _orders;
  bool _loading = true;
  Object? _error;
  Timer? _liveStatusTimer;
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    _fetchOrders();
    _liveStatusTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) _fetchOrders(silent: true);
    });
  }

  @override
  void dispose() {
    _liveStatusTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchOrders({bool silent = false}) async {
    if (!silent) {
      if (mounted) {
        setState(() {
          _loading = true;
          _error = null;
        });
      }
    }
    try {
      final list = await CustomerOrdersRepository().listAll();
      if (!mounted) return;
      setState(() {
        _orders = list;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  int _statusIndex(String status) {
    switch (status.toUpperCase()) {
      case 'PLACED':
      case 'ACCEPTED':
      case 'CONFIRMED':
        return 0;
      case 'PREPARING':
        return 1;
      case 'READY':
      case 'READY_FOR_PICKUP':
        return 2;
      case 'SERVED':
      case 'HANDED_OVER':
        return 3;
      case 'COLLECTED':
      case 'COMPLETED':
        return 4;
      default:
        return 0;
    }
  }

  String _statusTitle(String status, {required bool diniTicket}) {
    switch (status.toUpperCase()) {
      case 'PLACED': return diniTicket ? 'DiniTicket order confirmed' : 'Order confirmed';
      case 'ACCEPTED': return diniTicket ? 'DiniTicket order accepted' : 'Order accepted';
      case 'PREPARING': return 'Preparing your order';
      case 'READY':
      case 'READY_FOR_PICKUP': return diniTicket ? 'Ready for token handover' : 'Ready for pickup';
      case 'SERVED':
      case 'HANDED_OVER': return diniTicket ? 'Order handed over' : 'Order picked up';
      case 'COLLECTED':
      case 'COMPLETED': return 'Order completed';
      case 'CANCELLED':
      case 'REJECTED': return 'Order cancelled';
      default: return status.isEmpty ? 'Order status' : status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final allOrders = _orders ?? const <TrackedCustomerOrder>[];
    final orders = _filter == 'DINITICKET'
        ? allOrders.where((o) => o.isDiniTicket).toList()
        : _filter == 'TAKEAWAY'
            ? allOrders.where((o) => o.isTakeaway).toList()
            : allOrders;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)),
        title: const Text('Orders & Tracking', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.connectingToSupport),
            icon: const Icon(Icons.headset_mic_outlined, size: 18, color: AppColors.goldDeep),
            label: const Text('Help', style: TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: RefreshIndicator(
          onRefresh: () => _fetchOrders(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _orderFilterChip('All', 'ALL', Icons.list_alt_rounded),
                    const SizedBox(width: 8),
                    _orderFilterChip('DiniTicket', 'DINITICKET', Icons.confirmation_number_outlined),
                    const SizedBox(width: 8),
                    _orderFilterChip('Takeaway', 'TAKEAWAY', Icons.restaurant_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_loading && _orders == null)
                const Padding(padding: EdgeInsets.all(60), child: Center(child: CircularProgressIndicator()))
              else if (_error != null && (_orders == null || _orders!.isEmpty))
                _statusMessage('Unable to load live orders.', Icons.error_outline_rounded, dark, retry: true)
              else if (orders.isEmpty)
                _statusMessage(
                  _filter == 'DINITICKET'
                      ? 'No DiniTicket orders found.'
                      : _filter == 'TAKEAWAY'
                          ? 'No Takeaway orders found.'
                          : 'No orders found.',
                  Icons.shopping_bag_outlined,
                  dark,
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text('${orders.length} order${orders.length == 1 ? '' : 's'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                ),
                ...orders.map((order) => Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: _orderStatusCard(order, dark),
                )),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 3),
    );
  }

  Widget _orderFilterChip(String label, String value, IconData icon) {
    final selected = _filter == value;
    return ChoiceChip(
      avatar: Icon(icon, size: 17, color: selected ? AppColors.goldDeep : null),
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = value),
      showCheckmark: false,
      selectedColor: AppColors.gold.withValues(alpha: .18),
      side: BorderSide(color: selected ? AppColors.goldDeep : AppColors.warmGrayBorder),
      labelStyle: TextStyle(fontWeight: selected ? FontWeight.w800 : FontWeight.w600),
    );
  }

  Widget _orderStatusCard(TrackedCustomerOrder order, bool dark) {
    final dini = order.isDiniTicket;
    final typeLabel = dini ? 'DiniTicket' : 'Takeaway';
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.warmGrayBorder),
          ),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 72,
                height: 72,
                child: BackendImage(
                  order.restaurantImage,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  fallbackAsset: 'assets/images/chef_cooking.png',
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        order.restaurantName.isEmpty ? 'Restaurant' : order.restaurantName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          typeLabel,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.goldDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (dini && order.ticketNumber.isNotEmpty)
                    Text(
                      'Token: ${order.ticketNumber}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.goldDeep),
                    ),
                  Text(
                    'Order ID: ${order.orderNumber.isEmpty ? order.id : order.orderNumber}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${order.itemCount} item${order.itemCount == 1 ? '' : 's'}',
                    style: TextStyle(color: dark ? Colors.white60 : Colors.black54),
                  ),
                  if (order.timeLabel.isNotEmpty)
                    Text(
                      dini ? 'Ordered: ${order.timeLabel}' : 'Pickup: ${order.timeLabel}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54),
                    ),
                  if (!dini) ...[
                    const SizedBox(height: 5),
                    Text(
                      order.paymentStatus.toUpperCase() == 'UNPAID' ? 'PAY AT PICKUP' : order.paymentStatus,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.goldDeep),
                    ),
                  ],
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : const Color(0xFFFFFCF3),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.gold.withValues(alpha: .45)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_statusTitle(order.status, diniTicket: dini), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('Live status from the restaurant.', style: TextStyle(color: dark ? Colors.white60 : Colors.black54)),
            const SizedBox(height: 26),
            _backendStatusStepper(_statusIndex(order.status), dark, diniTicket: dini),
          ]),
        ),
      ],
    );
  }

  Widget _statusMessage(String text, IconData icon, bool dark, {bool retry = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 80),
    child: Column(children: [Icon(icon, size: 48, color: AppColors.goldDeep), const SizedBox(height: 12), Text(text, style: TextStyle(color: dark ? Colors.white70 : Colors.black54)), if (retry) ...[const SizedBox(height: 12), OutlinedButton(onPressed: () => _fetchOrders(), child: const Text('Retry'))]]),
  );

  Widget _backendStatusStepper(int active, bool dark, {required bool diniTicket}) {
    final labels = diniTicket
        ? const ['Confirmed', 'Preparing', 'Ready', 'Handed Over', 'Completed']
        : const ['Confirmed', 'Preparing', 'Ready', 'Picked Up', 'Completed'];
    return Row(children: List.generate(labels.length, (i) => Expanded(child: Column(children: [
      Icon(i <= active ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: i <= active ? AppColors.goldDeep : (dark ? Colors.white30 : Colors.black26)),
      const SizedBox(height: 5),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          labels[i],
          maxLines: 1,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: i == active ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
    ]))));
  }
}

class _StepperNode extends StatelessWidget {
  const _StepperNode({
    required this.label,
    required this.icon,
    required this.isDone,
    this.isActive = false,
    this.isGreen = false,
  });

  final String label;
  final IconData icon;
  final bool isDone;
  final bool isActive;
  final bool isGreen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isGreen
                ? const Color(0xFF027A48)
                : Colors.white,
            border: Border.all(
              color: isGreen
                  ? const Color(0xFF027A48)
                  : (isActive ? const Color(0xFFD69E00) : const Color(0xFFD0D5DD)),
              width: (isActive || isGreen) ? 2 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 15,
            color: isGreen
                ? Colors.white
                : (isActive ? const Color(0xFFD69E00) : const Color(0xFF667085)),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9.5,
            height: 1.15,
            fontWeight: (isActive || isGreen) ? FontWeight.w800 : FontWeight.w500,
            color: isGreen
                ? const Color(0xFF027A48)
                : (isActive ? const Color(0xFFD69E00) : const Color(0xFF667085)),
          ),
        ),
      ],
    );
  }
}

class _StepperLine extends StatelessWidget {
  const _StepperLine({required this.isDone});
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 22),
        color: isDone ? const Color(0xFF027A48) : const Color(0xFFEAECF0),
      ),
    );
  }
}

// ==========================================
// REUSABLE SHOPPING BAG BADGE ICON (Matching Reference Image)
// ==========================================
class BookEatCartBadgeIconButton extends StatelessWidget {
  const BookEatCartBadgeIconButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cart = TakeawayCartController.instance;

    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onPressed ?? () => Navigator.pushNamed(context, AppRoutes.takeawayCart),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topRight,
              children: <Widget>[
                const Icon(
                  Icons.shopping_bag_outlined,
                  color: Color(0xFF2A2A2A),
                  size: 25,
                ),
                if (cart.totalItemCount > 0)
                  Positioned(
                    top: -4,
                    right: -5,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Color(0xFFD69E00),
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                      child: Center(
                        child: Text(
                          '${cart.totalItemCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ==========================================
// TAKEAWAY ON THE WAY WORKFLOW SCREENS (Matching Reference Image)
// ==========================================

// ------------------------------------------
// 1. TAKEAWAY ON THE WAY SCREEN (Screen 1)
// ------------------------------------------
class TakeawayOnTheWayScreen extends StatefulWidget {
  const TakeawayOnTheWayScreen({super.key});

  @override
  State<TakeawayOnTheWayScreen> createState() => _TakeawayOnTheWayScreenState();
}

class _TakeawayOnTheWayScreenState extends State<TakeawayOnTheWayScreen> {
  final _fromController = TextEditingController(text: 'Koramangala, Bengaluru');
  final _toController = TextEditingController(text: 'Embassy Tech Village, Outer Ring Rd');

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Takeaway on the way', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          // Location Pickers Card (Redesigned Modern Route Inputs)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2125) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE2E8F0)),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      // Vertical Route Indicator (Green Dot -> Line -> Red Pin)
                      Column(
                        children: <Widget>[
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              shape: BoxShape.circle,
                              boxShadow: <BoxShadow>[
                                BoxShadow(color: const Color(0xFF10B981).withValues(alpha: 0.4), blurRadius: 6),
                              ],
                            ),
                          ),
                          Container(
                            width: 2,
                            height: 38,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: Colors.grey.withValues(alpha: 0.3),
                          ),
                          const Icon(Icons.location_on_rounded, color: Color(0xFFE11D48), size: 18),
                        ],
                      ),
                      const SizedBox(width: 14),

                      // Input Fields (From & To)
                      Expanded(
                        child: Column(
                          children: <Widget>[
                            // From Input
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text('From (Current Location)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF10B981))),
                                      TextField(
                                        controller: _fromController,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                        decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.only(top: 2)),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.my_location_rounded, color: Color(0xFF10B981), size: 20),
                                  onPressed: () => showBookEatMessage(context, 'Locating current position...'),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            // To Input
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text('To (Destination)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFFE11D48))),
                                      TextField(
                                        controller: _toController,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                        decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.only(top: 2)),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.close_rounded, color: Colors.grey, size: 18),
                                  onPressed: () => setState(() => _toController.clear()),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Filter Pills Row
                  Row(
                    children: <Widget>[
                      const _FilterPill(icon: Icons.access_time_rounded, label: 'Now'),
                      const SizedBox(width: 8),
                      const _FilterPill(icon: Icons.person_outline_rounded, label: '1 Person'),
                      const Spacer(),
                      const _FilterPill(icon: Icons.tune_rounded, label: 'Filters'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Bottom Action Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2125) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('On the way to your destination', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Row(
                    children: <Widget>[
                      Text('12 Restaurants', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'found on your route',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                      ),
                      SizedBox(width: 6),
                      Icon(Icons.shopping_bag_outlined, color: Color(0xFFD69E00), size: 24),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.takeawayRouteRestaurants),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD69E00),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Show Restaurants on Route', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // How It Works Stepper Section
          const TakeawayHowItWorksSection(),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: Colors.black54),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _RoutePathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF10B981)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(20, 20)
      ..lineTo(80, 50)
      ..lineTo(140, 40)
      ..lineTo(200, 110)
      ..lineTo(270, 150);

    canvas.drawPath(path, paint);

    // Draw restaurant pin dots along route
    final pinPaint = Paint()..color = const Color(0xFFD69E00);
    canvas.drawCircle(const Offset(80, 50), 7, pinPaint);
    canvas.drawCircle(const Offset(140, 40), 7, pinPaint);
    canvas.drawCircle(const Offset(200, 110), 7, pinPaint);
    canvas.drawCircle(const Offset(20, 20), 8, Paint()..color = const Color(0xFF10B981));
    canvas.drawCircle(const Offset(270, 150), 9, Paint()..color = const Color(0xFFE11D48));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ------------------------------------------
// 2. TAKEAWAY ROUTE RESTAURANTS SCREEN (Screen 2)
// ------------------------------------------
class TakeawayRouteRestaurantsScreen extends StatefulWidget {const TakeawayRouteRestaurantsScreen({super.key});@override State<TakeawayRouteRestaurantsScreen> createState()=>_TakeawayRouteRestaurantsScreenState();}
class _TakeawayRouteRestaurantsScreenState extends State<TakeawayRouteRestaurantsScreen>{late Future<List<Restaurant>> _future;@override void initState(){super.initState();_future=DiscoveryRepository().searchRestaurants(serviceType:'TAKEAWAY');}@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Restaurants on your route')),body:FutureBuilder<List<Restaurant>>(future:_future,builder:(context,snap){if(snap.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());final rows=snap.data??const <Restaurant>[];if(rows.isEmpty)return const Center(child:Text('No active Takeaway restaurants are available.'));return ListView.builder(padding:const EdgeInsets.all(16),itemCount:rows.length,itemBuilder:(_,i){final r=rows[i];return Padding(padding:const EdgeInsets.only(bottom:12),child:_LiveRestaurantCard(restaurant:r,onTap:(){final c=TakeawayCartController.instance;c.restaurantId=r.id;c.restaurantName=r.name;c.restaurantCuisine=r.cuisine;c.restaurantImage=r.logoImage.isNotEmpty?r.logoImage:r.image;c.restaurantAddress=r.address;c.restaurantCity=r.city;c.pickupInformation=r.address.isNotEmpty?'Pickup at ${r.address}':'Pickup at ${r.name}';c.clearCart();Navigator.pushNamed(context,AppRoutes.takeawayMenu);}));});}));}

class TakeawayOrderDetailsScreen extends StatefulWidget {
  const TakeawayOrderDetailsScreen({super.key});

  @override
  State<TakeawayOrderDetailsScreen> createState() => _TakeawayOrderDetailsScreenState();
}

class _TakeawayOrderDetailsScreenState extends State<TakeawayOrderDetailsScreen> {
  bool _leavingNowMarked = true;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Order Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        centerTitle: true,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.connectingToSupport),
            child: const Text('Support', style: TextStyle(color: Color(0xFFD69E00), fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          // Order Summary Header Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2125) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: <BoxShadow>[
                BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Spice Corner', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                          SizedBox(height: 2),
                          Text('Order ID: #SCA587', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('Confirmed', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Color(0xFF10B981))),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Stepper Timeline
                _StepTimelineItem(icon: Icons.check_circle_rounded, title: 'Order Confirmed', time: '10:30 AM', isDone: true, color: const Color(0xFF10B981)),
                _StepTimelineItem(icon: Icons.soup_kitchen_rounded, title: 'Preparing Your Order', time: '10:32 AM', isDone: true, color: const Color(0xFF10B981)),
                _StepTimelineItem(
                  icon: Icons.navigation_rounded,
                  title: 'You Marked Leaving Now',
                  time: '10:35 AM',
                  isDone: _leavingNowMarked,
                  color: const Color(0xFFD69E00),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(top: 6, bottom: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFD69E00).withValues(alpha: 0.3)),
                    ),
                    child: const Text(
                      'Restaurant has been notified. They will start preparing your order to ensure hot & quality food.',
                      style: TextStyle(fontSize: 11, color: Color(0xFFC2410C), height: 1.35),
                    ),
                  ),
                ),
                _StepTimelineItem(icon: Icons.storefront_rounded, title: 'You Reach Restaurant', time: 'Pending', isDone: false, color: Colors.grey),
                _StepTimelineItem(icon: Icons.shopping_bag_rounded, title: 'Order Ready for Pickup', time: 'Pending', isDone: false, isLast: true, color: Colors.grey),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Route Map View Container
          Container(
            height: 160,
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2125) : const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
            ),
            child: Stack(
              children: <Widget>[
                Center(
                  child: CustomPaint(
                    size: const Size(260, 120),
                    painter: _RoutePathPainter(),
                  ),
                ),
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                    child: const Row(
                      children: <Widget>[
                        Icon(Icons.two_wheeler_rounded, color: Color(0xFFD69E00), size: 16),
                        SizedBox(width: 4),
                        Text('5 mins away', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Pickup Info Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2125) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: <BoxShadow>[
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Pickup Info', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w700)),
                          SizedBox(height: 2),
                          Text('Spice Corner', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                          Text('80 Ft Rd, Koramangala, Bengaluru - 560034', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.call_rounded, color: Color(0xFFD69E00)),
                      onPressed: () => showBookEatMessage(context, 'Calling Spice Corner...'),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('When you reach', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey)),
                          SizedBox(height: 2),
                          Text('Show this order ID to the staff', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          SizedBox(height: 2),
                          Text('#SCA587', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFFD69E00))),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, color: Colors.grey, size: 20),
                      onPressed: () => showBookEatMessage(context, 'Order ID copied to clipboard!'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Bottom Buttons
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => showBookEatMessage(context, 'Calling restaurant...'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFFD69E00)),
                    foregroundColor: const Color(0xFFD69E00),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Call Restaurant', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        title: const Row(
                          children: <Widget>[
                            Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 28),
                            SizedBox(width: 8),
                            Text('You Have Reached!', style: TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        ),
                        content: const Text('Restaurant has been alerted that you are at the counter. Show Order ID #SCA587 to collect your hot meal.'),
                        actions: <Widget>[
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD69E00), foregroundColor: Colors.white),
                            child: const Text('OK, Got It'),
                          ),
                        ],
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: const Color(0xFFD69E00),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('I Have Reached', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepTimelineItem extends StatelessWidget {
  const _StepTimelineItem({
    required this.icon,
    required this.title,
    required this.time,
    required this.isDone,
    required this.color,
    this.child,
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final String time;
  final bool isDone;
  final Color color;
  final Widget? child;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Column(
          children: <Widget>[
            Icon(icon, size: 20, color: isDone ? color : Colors.grey.shade400),
            if (!isLast)
              Container(
                width: 2,
                height: child != null ? 70 : 26,
                color: isDone ? color.withValues(alpha: 0.5) : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isDone ? FontWeight.w800 : FontWeight.w600,
                        color: isDone ? null : Colors.grey,
                      ),
                    ),
                  ),
                  Text(time, style: TextStyle(fontSize: 11, color: isDone ? color : Colors.grey, fontWeight: FontWeight.w700)),
                ],
              ),
              if (child != null) child!,
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------
// 4. HOW IT WORKS? STEPPER WORKFLOW SECTION
// ------------------------------------------
class TakeawayHowItWorksSection extends StatelessWidget {
  const TakeawayHowItWorksSection({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Center(
            child: Text(
              'How it works?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 16),

          // 6 Steps Horizontal Cards Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _WorkflowStepCard(number: '1', title: 'Select Locations', desc: 'Choose your current location and destination (like Rapid).', icon: Icons.share_location_rounded),
                const Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 16),
                _WorkflowStepCard(number: '2', title: 'On the Way', desc: 'We show all restaurants on your route to your destination.', icon: Icons.alt_route_rounded),
                const Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 16),
                _WorkflowStepCard(number: '3', title: 'Place Order', desc: 'Select your favorite restaurant and place the order.', icon: Icons.fastfood_rounded),
                const Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 16),
                _WorkflowStepCard(number: '4', title: 'Restaurant Confirms', desc: 'Restaurant confirms your order & starts preparing.', icon: Icons.storefront_rounded),
                const Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 16),
                _WorkflowStepCard(number: '5', title: 'You Mark Leaving Now', desc: 'Mark "Leaving Now" when you start your journey.', icon: Icons.navigation_rounded),
                const Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 16),
                _WorkflowStepCard(number: '6', title: 'You Reach & Pickup', desc: 'Order will be ready for takeaway.', icon: Icons.shopping_bag_rounded),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 4 Value Highlights Grid
          Row(
            children: <Widget>[
              Expanded(child: _ValueGridTile(icon: Icons.timer_outlined, title: 'Save Time', desc: 'Order on the way & skip the wait')),
              const SizedBox(width: 10),
              Expanded(child: _ValueGridTile(icon: Icons.alt_route_rounded, title: 'Smart Routing', desc: 'Only restaurants on your route')),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(child: _ValueGridTile(icon: Icons.check_circle_outline_rounded, title: 'Fresh & On Time', desc: 'Food ready when you reach')),
              const SizedBox(width: 10),
              Expanded(child: _ValueGridTile(icon: Icons.shopping_bag_outlined, title: 'Pickup & Go', desc: 'Take your order and go!')),
            ],
          ),

          const SizedBox(height: 16),

          // "Why mark Leaving Now?" Notice Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF2E1C0C) : const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD69E00).withValues(alpha: 0.3)),
            ),
            child: const Row(
              children: <Widget>[
                Icon(Icons.info_outline_rounded, color: Color(0xFFD69E00), size: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Why mark "Leaving Now"?', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Color(0xFFD69E00))),
                      SizedBox(height: 2),
                      Text('It helps the restaurant start your order at the right time, so you get hot, fresh & high-quality food when you arrive.', style: TextStyle(fontSize: 11, color: Colors.black87, height: 1.35)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkflowStepCard extends StatelessWidget {
  const _WorkflowStepCard({required this.number, required this.title, required this.desc, required this.icon});

  final String number;
  final String title;
  final String desc;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 140,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2125) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD69E00).withValues(alpha: 0.2)),
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6),
        ],
      ),
      child: Column(
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFD69E00).withValues(alpha: 0.12),
            child: Icon(icon, size: 18, color: const Color(0xFFD69E00)),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              CircleAvatar(radius: 8, backgroundColor: const Color(0xFFD69E00), child: Text(number, style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold))),
              const SizedBox(width: 4),
              Flexible(child: Text(title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: 4),
          Text(desc, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9.5, color: Colors.grey, height: 1.3)),
        ],
      ),
    );
  }
}

class _ValueGridTile extends StatelessWidget {
  const _ValueGridTile({required this.icon, required this.title, required this.desc});

  final IconData icon;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2125) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: const Color(0xFFD69E00), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                Text(desc, style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


