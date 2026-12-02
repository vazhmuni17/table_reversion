import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../core/app_theme.dart';
import '../core/app_routes.dart';
import '../core/app_notification_service.dart';
import '../core/payment/razorpay_checkout.dart';
import '../features/loyalty/provider/loyalty_provider.dart';
import '../data/repositories/discovery_repository.dart';
import '../data/repositories/menu_repository.dart';
import '../data/repositories/diniticket_repository.dart';
import '../data/repositories/payment_repository.dart';
import '../data/models.dart';
import '../widgets/common_widgets.dart';
import '../widgets/backend_image.dart';

class DineTicketScreen extends StatefulWidget {
  const DineTicketScreen({super.key});

  @override
  State<DineTicketScreen> createState() => _DineTicketScreenState();
}

class _DineTicketScreenState extends State<DineTicketScreen> {
  int _currentStep = 1; // 1: Browse, 2: Menu, 3: Payment, 4: Token, 5: Live Track, 6: Collect Order
  String _selectedRestaurant = '';
  String _selectedRestaurantId = '';
  Restaurant? _selectedRestaurantInfo;
  late Future<List<Restaurant>> _diniRestaurantsFuture;
  int _selectedPaymentMethod = 0;
  LiveDiniTicket? _liveTicket;
  bool _creatingTicket = false;
  Timer? _ticketRefreshTimer;

  Future<List<Dish>>? _menuFuture;
  List<Dish> _loadedMenu = const <Dish>[];
  final Map<String, int> _menuQuantities = <String, int>{};

  double get _subtotalPrice => _loadedMenu.fold<double>(
        0,
        (sum, dish) => sum + (dish.price * (_menuQuantities[dish.id] ?? 0)),
      );
  double get _foodGst => (_subtotalPrice * 0.05).roundToDouble();
  double get _totalPrice => _subtotalPrice + _foodGst;

  void _nextStep() {
    if (_currentStep < 6) {
      setState(() => _currentStep++);
    } else {
      setState(() => _currentStep = 1);
    }
  }

  void _prevStep() {
    if (_currentStep > 1) {
      setState(() => _currentStep--);
    }
  }

  @override
  void initState() {
    super.initState();
    _diniRestaurantsFuture = DiscoveryRepository().searchRestaurants(serviceType: 'DINITICKET');
    _ticketRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) => _refreshLiveTicket());
  }

  Future<void> _refreshLiveTicket() async {
    final ticket = _liveTicket;
    if (ticket == null || _currentStep < 4) return;
    try {
      final fresh = await DiniTicketRepository().get(ticket.id);
      if (!mounted) return;
      final status = fresh.status.trim().toUpperCase();
      var nextStep = _currentStep;
      // From the live-tracking page onward, the backend is the source of truth.
      // Do not let a customer button fake a completed/collection state.
      if (_currentStep >= 5) {
        if (status == 'CALLED' ||
            status == 'ARRIVED' ||
            status == 'SEATED' ||
            status == 'HANDED_OVER' ||
            status == 'COMPLETED') {
          nextStep = 6;
        } else if (status == 'WAITING') {
          nextStep = 5;
        }
      }
      setState(() {
        _liveTicket = fresh;
        _currentStep = nextStep;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _ticketRefreshTimer?.cancel();
    super.dispose();
  }

  void _reloadDiniRestaurants() {
    setState(() {
      _diniRestaurantsFuture = DiscoveryRepository().searchRestaurants(serviceType: 'DINITICKET');
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: Text(_stepTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
        leading: _currentStep > 1
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _prevStep,
              )
            : null,
      ),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: _buildCurrentStep(context, dark),
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 2),
    );
  }

  String get _stepTitle {
    switch (_currentStep) {
      case 1:
        return 'DineTicket';
      case 2:
        return 'Select Menu Items';
      case 3:
        return 'Payment & Checkout';
      case 4:
        return 'Token Generated';
      case 5:
        return 'Live Token Status';
      case 6:
        return 'Order Collection';
      default:
        return 'DineTicket';
    }
  }

  Widget _buildCurrentStep(BuildContext context, bool dark) {
    switch (_currentStep) {
      case 1:
        return _buildStep1ChooseRestaurant(context, dark);
      case 2:
        return _buildStep2MenuPage(context, dark);
      case 3:
        return _buildStep3PaymentPage(context, dark);
      case 4:
        return _buildStep4GetToken(context, dark);
      case 5:
        return _buildStep5TrackLiveToken(context, dark);
      case 6:
        return _buildStep6VisitAndCollect(context, dark);
      default:
        return _buildStep1ChooseRestaurant(context, dark);
    }
  }

  String _searchQuery = '';
  String _selectedCategory = 'All';

  // STEP 1: DiniTicket restaurants come only from the backend.
  Widget _buildStep1ChooseRestaurant(BuildContext context, bool dark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          onChanged: (val) => setState(() => _searchQuery = val),
          decoration: InputDecoration(
            hintText: 'Search DineTicket restaurants or cuisines...',
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.goldDeep),
            fillColor: dark ? const Color(0xFF1E2125) : Colors.white,
            filled: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.warmGrayBorder)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.warmGrayBorder)),
          ),
        ),
        const SizedBox(height: 14),
        FutureBuilder<List<Restaurant>>(
          future: _diniRestaurantsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()));
            }
            if (snapshot.hasError) {
              return Center(child: Column(children: [
                const Text('Unable to load DineTicket restaurants.'),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: _reloadDiniRestaurants, child: const Text('Retry')),
              ]));
            }
            final query = _searchQuery.trim().toLowerCase();
            final restaurants = (snapshot.data ?? const <Restaurant>[]).where((r) =>
              query.isEmpty || r.name.toLowerCase().contains(query) || r.cuisine.toLowerCase().contains(query)
            ).toList();
            if (restaurants.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: Text('No DineTicket restaurants available.')),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DineTicket Restaurants', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87)),
                const SizedBox(height: 10),
                ...restaurants.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() {
                        _selectedRestaurant = r.name;
                        _selectedRestaurantId = r.id;
                        _selectedRestaurantInfo = r;
                        _loadedMenu = const <Dish>[];
                        _menuQuantities.clear();
                        _selectedCategory = 'All';
                        _menuFuture = MenuRepository().getRestaurantMenu(
                          r.id,
                          serviceType: 'DINITICKET',
                        );
                      });
                      _nextStep();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF1E2125) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.warmGrayBorder),
                      ),
                      child: Row(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 70,
                            height: 70,
                            child: BackendImage(
                              r.logoImage.isNotEmpty
                                  ? r.logoImage
                                  : (r.image.isNotEmpty ? r.image : r.coverImage),
                              fit: BoxFit.cover,
                              width: 70,
                              height: 70,
                              fallbackAsset: 'assets/images/chef_cooking.png',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          if (r.cuisine.isNotEmpty) Text(r.cuisine, style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54)),
                          const SizedBox(height: 5),
                          Row(children: [
                            const Icon(Icons.star_rounded, color: AppColors.goldDeep, size: 15),
                            const SizedBox(width: 3),
                            Text(r.rating.toStringAsFixed(1), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            if (r.distance.isNotEmpty) ...[const SizedBox(width: 10), Text(r.distance, style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54))],
                          ]),
                        ])),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: AppColors.goldDeep, borderRadius: BorderRadius.circular(8)),
                          child: const Text('DineTicket', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                      ]),
                    ),
                  ),
                )),
              ],
            );
          },
        ),
      ],
    );
  }

  // STEP 2: menu comes only from the selected restaurant backend API.
  Widget _buildStep2MenuPage(BuildContext context, bool dark) {
    final menuFuture = _menuFuture;
    if (_selectedRestaurantId.isEmpty || menuFuture == null) {
      return const Center(child: Text('Select a DineTicket restaurant first.'));
    }

    return FutureBuilder<List<Dish>>(
      future: menuFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(children: [
              const Text('Unable to load this restaurant menu.'),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => setState(() {
                  _menuFuture = MenuRepository().getRestaurantMenu(
                    _selectedRestaurantId,
                    serviceType: 'DINITICKET',
                  );
                }),
                child: const Text('Retry'),
              ),
            ]),
          );
        }

        final menu = snapshot.data ?? const <Dish>[];
        if (!identical(_loadedMenu, menu)) {
          _loadedMenu = menu;
        }
        final categories = <String>{
          'All',
          ...menu.map((d) => d.category.trim()).where((c) => c.isNotEmpty && c != 'All'),
        }.toList();
        if (!categories.contains(_selectedCategory)) _selectedCategory = 'All';
        final visible = _selectedCategory == 'All'
            ? menu
            : menu.where((d) => d.category == _selectedCategory).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2125) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.store_rounded, color: AppColors.goldDeep, size: 28),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_selectedRestaurant, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  const Text('DineTicket Menu · Live restaurant menu', style: TextStyle(fontSize: 11.5, color: Colors.grey, fontWeight: FontWeight.w600)),
                ])),
              ]),
            ),
            const SizedBox(height: 16),
            if (categories.length > 1)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: categories.map((cat) {
                  final selected = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                      selectedColor: AppColors.goldDeep,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : (dark ? Colors.white70 : Colors.black87),
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  );
                }).toList()),
              ),
            if (categories.length > 1) const SizedBox(height: 16),
            const Text('Select Menu Items', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            if (menu.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: Text('No DineTicket menu items available for this restaurant.')),
              )
            else if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('No items in this category.')),
              )
            else
              ...visible.map((dish) => Column(children: [
                _buildBackendMenuItemRow(dish, _menuQuantities[dish.id] ?? 0, (qty) {
                  setState(() => _menuQuantities[dish.id] = qty);
                }, dark),
                const Divider(height: 16),
              ])),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2125) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: dark ? Colors.white12 : Colors.black12),
              ),
              child: Column(children: [
                Row(children: [
                  const Expanded(child: Text('Total Item Amount', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                  const SizedBox(width: 8),
                  Text('₹${_totalPrice.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.goldDeep)),
                ]),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _menuQuantities.values.any((q) => q > 0) ? _nextStep : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Proceed to Checkout', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                ),
              ]),
            ),
          ],
        );
      },
    );
  }

  // STEP 3: SEPARATE PAYMENT & CHECKOUT PAGE
  Widget _buildStep3PaymentPage(BuildContext context, bool dark) {
    final paymentMethods = <Map<String, dynamic>>[
      {'id':'upi','name':'UPI','icon':Icons.account_balance_wallet_rounded,'color':AppColors.goldDeep},
      {'id':'card','name':'Credit / Debit Card','icon':Icons.credit_card_rounded,'color':const Color(0xFF2563EB)},
      {'id':'netbanking','name':'Net Banking','icon':Icons.account_balance_rounded,'color':const Color(0xFF7C3AED)},
      {'id':'cash','name':'Cash / Pay at Restaurant','icon':Icons.payments_rounded,'color':const Color(0xFF027A48)},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_selectedRestaurantInfo != null) ...[
          Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:dark?const Color(0xFF1E2125):Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:dark?Colors.white12:Colors.black12)),child:Row(children:[ClipRRect(borderRadius:BorderRadius.circular(10),child:BackendImage(_selectedRestaurantInfo!.logoImage.isNotEmpty?_selectedRestaurantInfo!.logoImage:_selectedRestaurantInfo!.image,width:52,height:52,fit:BoxFit.cover)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(_selectedRestaurantInfo!.name,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15)),if(_selectedRestaurantInfo!.address.isNotEmpty) Text(_selectedRestaurantInfo!.address,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:11.5,color:dark?Colors.white60:Colors.black54)),const SizedBox(height:3),const Text('DiniTicket pickup / collect at restaurant',style:TextStyle(fontSize:11,color:Color(0xFF027A48),fontWeight:FontWeight.w700))]))])),
          const SizedBox(height:16),
        ],
        // Order Items Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dark ? Colors.white12 : Colors.black12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _selectedRestaurant,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('DineTicket Order', style: TextStyle(fontSize: 11.5, color: AppColors.goldDeep, fontWeight: FontWeight.w800)),
                ],
              ),
              const Divider(height: 20),
              ..._loadedMenu.where((dish) => (_menuQuantities[dish.id] ?? 0) > 0).map((dish) {
                final qty = _menuQuantities[dish.id] ?? 0;
                return _buildSummaryLine(
                  '${dish.name} x $qty',
                  '₹${(dish.price * qty).toStringAsFixed(0)}',
                );
              }),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Special Instructions Field
        const Text('Special Instructions', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(
          maxLines: 2,
          decoration: InputDecoration(
            hintText: 'Write instructions here... (e.g. Less spicy, extra raita)',
            fillColor: dark ? const Color(0xFF1B1E22) : const Color(0xFFF8F9FA),
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: dark ? Colors.white12 : Colors.black12),
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Payment Method Selection Header
        const Text('Select Payment Method', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),

        ...List.generate(paymentMethods.length, (idx) {
          final item = paymentMethods[idx];
          final isSelected = _selectedPaymentMethod == idx;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => setState(() => _selectedPaymentMethod = idx),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2125) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? AppColors.goldDeep : (dark ? Colors.white12 : Colors.black12),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(item['icon'] as IconData, color: item['color'] as Color, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item['name'] as String,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ),
                    Radio<int>(
                      value: idx,
                      groupValue: _selectedPaymentMethod,
                      activeColor: AppColors.goldDeep,
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedPaymentMethod = val);
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 16),

        // Price Breakdown Card & Pay Button
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dark ? Colors.white12 : Colors.black12),
          ),
          child: Column(
            children: <Widget>[
              _buildSummaryLine('Subtotal', '₹${_subtotalPrice.toInt()}'),
              _buildSummaryLine('GST for Food (5%)', '₹${_foodGst.toInt()}'),
              _buildSummaryLine('DineTicket Convenience Fee', 'FREE', isGreen: true),
              const Divider(height: 20),
              Row(
                children: <Widget>[
                  const Expanded(child: Text('Grand Total', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900))),
                  const SizedBox(width: 8),
                  Text(
                    '₹${_totalPrice.toInt()}',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.goldDeep),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _creatingTicket ? null : () async {
                    if (_selectedRestaurantId.isEmpty) return;
                    setState(() => _creatingTicket = true);
                    LiveDiniTicket? ticket;
                    try {
                      final repo = DiniTicketRepository();

                      // Refresh the DiniTicket session menu immediately before checkout.
                      // Owner-side Save can update the session while this page is open;
                      // submitting cached menu IDs would otherwise produce backend 409
                      // MENU_ITEM_UNAVAILABLE. Rebind selections to the live menu by name.
                      final selectedByName = <String, int>{};
                      for (final dish in _loadedMenu) {
                        final qty = _menuQuantities[dish.id] ?? 0;
                        if (qty > 0) selectedByName[dish.name.trim().toLowerCase()] = qty;
                      }
                      if (selectedByName.isEmpty) throw Exception('Select at least one menu item.');

                      final freshMenu = await MenuRepository().getRestaurantMenu(
                        _selectedRestaurantId,
                        serviceType: 'DINITICKET',
                      );
                      final freshByName = <String, Dish>{
                        for (final dish in freshMenu) dish.name.trim().toLowerCase(): dish,
                      };
                      final selectedItems = <Map<String, dynamic>>[];
                      for (final entry in selectedByName.entries) {
                        final dish = freshByName[entry.key];
                        if (dish == null) {
                          throw Exception('A selected DiniTicket item is no longer available. Please review the menu.');
                        }
                        selectedItems.add(<String, dynamic>{
                          'menuItemId': dish.id,
                          'variantId': null,
                          'addonIds': <String>[],
                          'quantity': entry.value,
                          'notes': null,
                        });
                      }
                      if (mounted) {
                        setState(() {
                          _loadedMenu = freshMenu;
                          _menuFuture = Future<List<Dish>>.value(freshMenu);
                          _menuQuantities
                            ..clear()
                            ..addEntries(selectedItems.map((item) => MapEntry(item['menuItemId'] as String, item['quantity'] as int)));
                        });
                      }

                      final existing = await repo.current();
                      for (final t in existing) {
                        if (t.restaurantId == _selectedRestaurantId) {
                          ticket = t;
                          break;
                        }
                      }
                      if (ticket == null) {
                        try {
                          ticket = await repo.create(_selectedRestaurantId);
                        } on DioException catch (e) {
                          // A 409 here usually means an existing persisted token/order
                          // still owns this restaurant/customer session. Resume it
                          // instead of presenting the conflict to the customer.
                          if (e.response?.statusCode != 409) rethrow;
                          ticket = await repo.latestActiveForRestaurant(_selectedRestaurantId);
                          if (ticket == null) rethrow;
                        }
                      }
                      if (ticket == null) throw Exception('Unable to initialize DiniTicket.');
                      // Reopening checkout for an active ticket must resume the same
                      // persisted preorder/payment, not create another order against
                      // the same token. A new token is issued after the previous
                      // ticket is completed/cancelled by the restaurant.
                      final existingPreorderId = await repo.preorderIdForTicket(ticket.id);
                      if (existingPreorderId == null) {
                        if (selectedItems.isEmpty) throw Exception('Select at least one menu item.');
                        await repo.createPreorder(restaurantId:_selectedRestaurantId,ticketId:ticket.id,items:selectedItems);
                      }
                      final cash = paymentMethods[_selectedPaymentMethod]['id'] == 'cash';
                      final payment = await PaymentRepository().createDiniTicket(ticketId: ticket.id, cash: cash);
                      if (cash) { if (!mounted) return; setState(() { _liveTicket = ticket; _currentStep = 4; }); return; }
                      if (payment.publicKey.isEmpty || payment.gatewayOrderId.isEmpty) throw Exception('Razorpay is not configured.');
                      CustomerNotificationService.isCheckoutInProgress = true;
                      CustomerNotificationService.pendingCheckoutOrderId = ticket.id;
                      final result = await openRazorpayCheckout(key:payment.publicKey,orderId:payment.gatewayOrderId,amount:payment.amount,description:'DiniBee DiniTicket');
                      final verified = await PaymentRepository().verify(paymentId:payment.id,gatewayPaymentId:result.paymentId,signature:result.signature);
                      if (verified.status.toUpperCase() != 'SUCCESS') throw Exception('Payment was not verified.');
                      CustomerNotificationService.onCheckoutSuccess(ticket.id);
                      if (!mounted) return;
                      setState(() { _liveTicket = ticket; _currentStep = 4; });
                    } on DioException catch (e) {
                      CustomerNotificationService.onCheckoutCancelled(ticket?.id ?? _liveTicket?.id);
                      final body = e.response?.data;
                      final message = body is Map ? (body['message']?.toString() ?? body['error']?.toString()) : null;
                      if (mounted) showBookEatMessage(context, message?.isNotEmpty == true ? message! : 'DiniTicket is not currently available for this restaurant.');
                    } catch (e) {
                      CustomerNotificationService.onCheckoutCancelled(ticket?.id ?? _liveTicket?.id);
                      if (mounted) {
                        final text = e.toString().replaceFirst('Exception: ', '');
                        showBookEatMessage(context, text.isNotEmpty ? text : 'Unable to create DiniTicket. Please try again.');
                      }
                    } finally {
                      CustomerNotificationService.isCheckoutInProgress = false;
                      CustomerNotificationService.pendingCheckoutOrderId = null;
                      if (mounted) setState(() => _creatingTicket = false);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.goldDeep,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text(
                    paymentMethods[_selectedPaymentMethod]['id'] == 'cash' ? 'Get Token • Pay at Restaurant' : 'Pay Securely & Get Token',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryLine(String title, String value, {bool isGreen = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Colors.grey, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isGreen ? const Color(0xFF10B981) : null,
            ),
          ),
        ],
      ),
    );
  }

  // STEP 4: GET TOKEN NUMBER
  Widget _buildStep4GetToken(BuildContext context, bool dark) {
    return Column(
      children: <Widget>[
        const SizedBox(height: 10),
        Builder(
          builder: (context) {
            final loyalty = LoyaltyProvider.of(context);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.stars_rounded, color: AppColors.success, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '🎉 DiniBee Points Credited! Wallet Balance: ${loyalty.account.pointsBalance} Pts (₹${loyalty.walletBalance.toStringAsFixed(2)})',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.success),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.3)),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            children: <Widget>[
              const Text('🎉', style: TextStyle(fontSize: 36)),
              const SizedBox(height: 8),
              const Text('Your Token Number', style: TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                _liveTicket?.ticketNumber ?? '—',
                style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: AppColors.goldDeep, height: 1),
              ),
              const SizedBox(height: 12),
              Text(_selectedRestaurant, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(_liveTicket == null ? '' : 'Queue position: ${_liveTicket!.queuePosition} • Est. ${_liveTicket!.estimatedWaitMinutes} min', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 16),
              const Text(
                'Show this token at the restaurant to collect your order.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: dark ? Colors.white30 : Colors.black26),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('View Order Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        const Text("We'll notify you when your token is near.", style: TextStyle(fontSize: 12, color: Colors.grey)),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _nextStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            icon: const Icon(Icons.confirmation_number_outlined, size: 18),
            label: const Text('Track My Token', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  // STEP 5: TRACK LIVE TOKEN
  Widget _buildStep5TrackLiveToken(BuildContext context, bool dark) {
    final liveStatus = (_liveTicket?.status ?? '').toUpperCase();
    if (liveStatus == 'COMPLETED') {
      return _buildTerminalDiniTicketState(
        dark: dark,
        icon: Icons.task_alt_rounded,
        title: 'DiniTicket Completed',
        message: 'The restaurant completed the handover successfully.',
        color: const Color(0xFF10B981),
      );
    }
    if (liveStatus == 'CANCELLED' || liveStatus == 'EXPIRED' || liveStatus == 'NO_SHOW') {
      return _buildTerminalDiniTicketState(
        dark: dark,
        icon: Icons.cancel_outlined,
        title: 'DiniTicket ${liveStatus.replaceAll('_', ' ')}',
        message: 'This token is no longer active.',
        color: AppColors.danger,
      );
    }
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            const Text('Live Now', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF10B981))),
            const Spacer(),
            Text('Status: ${_liveTicket?.status ?? '—'}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),

        const SizedBox(height: 14),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: dark ? Colors.white12 : Colors.black12),
          ),
          child: Column(
            children: <Widget>[
              const Text('Your Current Queue Position', style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    '${_liveTicket?.queuePosition ?? 0}',
                    style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: Color(0xFF10B981)),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.spatial_audio_off_rounded, color: Color(0xFF10B981), size: 24),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Updated just now', style: TextStyle(fontSize: 10.5, color: Colors.grey)),

              const Divider(height: 28),

              const Text('Your Token Number', style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(
                _liveTicket?.ticketNumber ?? '—',
                style: TextStyle(fontSize: 46, fontWeight: FontWeight.w900, color: AppColors.goldDeep),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _selectedRestaurant,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Wait status info card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF16251E) : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: <Widget>[
                    Text(
                      'Queue position: ${_liveTicket?.queuePosition ?? 0}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF059669)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Estimated wait time: ${_liveTicket?.estimatedWaitMinutes ?? 0} mins',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: 0.65,
                        minHeight: 6,
                        backgroundColor: Colors.grey.shade300,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text('${_liveTicket?.queuePosition ?? 0}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                        Text(_liveTicket?.ticketNumber ?? '—', style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await _refreshLiveTicket();
                    if (!mounted) return;
                    Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus);
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: dark ? Colors.white30 : Colors.black26),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.navigation_rounded, size: 16),
                  label: const Text("I'm on the way", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        const Text('We will notify you when your token is near.', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
      ],
    );
  }

  Widget _buildTerminalDiniTicketState({
    required bool dark,
    required IconData icon,
    required String title,
    required String message,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2125) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(children: [
        Icon(icon, color: color, size: 52),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(_liveTicket?.ticketNumber ?? '—', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.goldDeep)),
        const SizedBox(height: 6),
        Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => setState(() { _currentStep = 1; _liveTicket = null; }),
            child: const Text('Back to DiniTicket'),
          ),
        ),
      ]),
    );
  }

  // STEP 6: VISIT & COLLECT ORDER
  Widget _buildStep6VisitAndCollect(BuildContext context, bool dark) {
    return Column(
      children: <Widget>[
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF10B981), width: 1.5),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            children: <Widget>[
              Container(
                width: 70,
                height: 70,
                decoration: const BoxDecoration(
                  color: Color(0xFFECFDF5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 48),
              ),
              const SizedBox(height: 16),
              Text(
                (_liveTicket?.status.toUpperCase() == 'COMPLETED') ? 'Order completed' : "It's your turn!",
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                (_liveTicket?.status.toUpperCase() == 'COMPLETED') ? 'Your DiniTicket order has been completed.' : 'Show your token',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                _liveTicket?.ticketNumber ?? '—',
                style: TextStyle(fontSize: 54, fontWeight: FontWeight.w900, color: AppColors.goldDeep, height: 1),
              ),
              const SizedBox(height: 8),
              Text(
                (_liveTicket?.status.toUpperCase() == 'COMPLETED') ? 'Thank you for using DiniBee.' : 'to collect your order.',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 24),
              Text(
                (_liveTicket?.status.toUpperCase() == 'COMPLETED') ? 'Completed ✓\nEnjoy your meal 😁' : 'Thank you!\nEnjoy your meal 😁',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _nextStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.goldDeep,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text('Back to DineTicket', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  Widget _buildDineTicketRestaurantCard(
    BuildContext context,
    bool dark, {
    required String name,
    required String cuisine,
    required String time,
    required String rating,
    required String distance,
    required VoidCallback onTap,
    String? image,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1E2125) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: dark ? Colors.white12 : Colors.black12),
        ),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                image ?? 'assets/images/chef_cooking.png',
                width: 70,
                height: 70,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 70,
                  height: 70,
                  color: AppColors.gold.withValues(alpha: 0.2),
                  child: const Icon(Icons.restaurant_rounded, color: AppColors.goldDeep),
                ),
              ),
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
                          name,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.goldDeep,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'DineTicket',
                          style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(cuisine, style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(time, style: const TextStyle(fontSize: 10, color: Color(0xFF10B981), fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.star_rounded, size: 13, color: AppColors.goldDeep),
                      const SizedBox(width: 2),
                      Text(rating, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      const Icon(Icons.location_on_outlined, size: 12, color: Colors.grey),
                      const SizedBox(width: 2),
                      Text(distance, style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackendMenuItemRow(
    Dish dish,
    int qty,
    ValueChanged<int> onChanged,
    bool dark,
  ) {
    final imageWidget = BackendImage(
      dish.image,
      width: 56,
      height: 56,
      fit: BoxFit.cover,
      fallbackAsset: 'assets/images/chef_cooking.png',
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(10), child: imageWidget),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(dish.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          if (dish.description.isNotEmpty) Text(dish.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
          const SizedBox(height: 3),
          Text('₹${dish.price.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, color: AppColors.goldDeep, fontWeight: FontWeight.w700)),
        ])),
        Container(
          decoration: BoxDecoration(border: Border.all(color: dark ? Colors.white24 : Colors.black12), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.remove_rounded, size: 16), onPressed: qty > 0 ? () => onChanged(qty - 1) : null),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('$qty', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
            IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.add_rounded, size: 16), onPressed: () => onChanged(qty + 1)),
          ]),
        ),
      ]),
    );
  }

  Widget _menuImageFallback() => Container(
        width: 56, height: 56,
        color: AppColors.gold.withValues(alpha: 0.15),
        child: const Icon(Icons.fastfood_rounded, color: AppColors.goldDeep, size: 24),
      );

  Widget _buildOrderItemRow(
    String name,
    int price,
    int qty,
    String image,
    ValueChanged<int> onChanged,
    bool dark,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: BackendImage(
              image,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              fallbackAsset: 'assets/images/chef_cooking.png',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('₹$price', style: const TextStyle(fontSize: 13, color: AppColors.goldDeep, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: dark ? Colors.white24 : Colors.black12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: <Widget>[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.remove_rounded, size: 16),
                  onPressed: qty > 0 ? () => onChanged(qty - 1) : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text('$qty', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  onPressed: () => onChanged(qty + 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
