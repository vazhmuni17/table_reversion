import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_routes.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';

import '../data/models.dart';
import '../data/group_booking_state.dart';
import '../data/repositories/discovery_repository.dart';
import '../data/repositories/menu_repository.dart';
import '../data/repositories/reservation_repository.dart';
import '../data/repositories/takeaway_repository.dart';
import '../data/repositories/corporate_negotiation_repository.dart';
import '../data/models/corporate_booking_model.dart';
import '../widgets/common_widgets.dart';
import '../widgets/backend_image.dart';
import 'customer_support_screens.dart';
import 'pay_bill_screen.dart';
import 'corporate_booking_screens.dart';
import '../core/app_notification_service.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  int _tab = 0;
  int _serviceFilter = 0; // 0: All, 1: Regular, 2: Group, 3: Corporate, 4: Takeaway, 5: DiniTicket
  List<BookingSummary> _bookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    setState(() => _isLoading = true);
    try {
      List<BookingSummary> reservations = const [];
      List<TakeawayOrderSummary> takeaways = const [];
      List<CustomerCorporateBooking> corporateBookings = const [];
      try { reservations = await ReservationRepository().listReservations(); } catch (e) { debugPrint('Reservation booking load failed: $e'); }
      try { takeaways = await TakeawayRepository().listTakeaways(); } catch (e) { debugPrint('Takeaway booking load failed: $e'); }
      try { corporateBookings = await CorporateNegotiationRepository().listBookings(); } catch (e) { debugPrint('Corporate booking load failed: $e'); }

      final restaurantCache = <String, Restaurant>{};
      for (final r in reservations) {
        if (r.restaurant.id.isNotEmpty) {
          restaurantCache[r.restaurant.id] = r.restaurant;
        }
      }

      final takeawayBookings = <BookingSummary>[];
      for (final order in takeaways) {
        Restaurant? rest = restaurantCache[order.restaurantId];
        if (rest == null && order.restaurantId.isNotEmpty) {
          try {
            rest = await DiscoveryRepository().getRestaurant(order.restaurantId);
            if (rest != null) restaurantCache[order.restaurantId] = rest;
          } catch (_) {}
        }

        final restName = (rest != null && rest.name.isNotEmpty)
            ? rest.name
            : (order.restaurantName.isNotEmpty ? order.restaurantName : 'Restaurant Takeaway');

        takeawayBookings.add(BookingSummary(
          id: order.id,
          restaurant: Restaurant(
            id: order.restaurantId,
            name: restName,
            cuisine: (rest != null && rest.cuisine.isNotEmpty) ? rest.cuisine : 'Takeaway Order',
            diningStyle: 'Takeaway',
            rating: rest?.rating ?? 0,
            reviewCount: rest?.reviewCount ?? 0,
            waitTime: '',
            distance: rest?.distance ?? '',
            priceLevel: '',
            image: (rest != null && rest.image.isNotEmpty) ? rest.image : '',
            logoImage: rest?.logoImage ?? '',
            coverImage: rest?.coverImage ?? '',
          ),
          date: _formatDate(order.pickupTime),
          time: _formatTime(order.pickupTime),
          guests: order.itemCount > 0 ? order.itemCount : 1,
          table: 'Pickup',
          status: order.status,
          type: 'TAKEAWAY',
          foodOrderId: order.foodOrderId,
        ));
      }

      final corpSummaries = <BookingSummary>[];
      for (final cb in corporateBookings) {
        Restaurant? rest = restaurantCache[cb.restaurantId];
        if (rest == null && cb.restaurantId.isNotEmpty) {
          try {
            rest = await DiscoveryRepository().getRestaurant(cb.restaurantId);
            if (rest != null) restaurantCache[cb.restaurantId] = rest;
          } catch (_) {}
        }

        final restName = (rest != null && rest.name.isNotEmpty)
            ? rest.name
            : (cb.restaurantName.isNotEmpty ? cb.restaurantName : 'Corporate Dining');

        corpSummaries.add(BookingSummary(
          id: cb.id,
          restaurant: Restaurant(
            id: cb.restaurantId,
            name: restName,
            cuisine: (rest != null && rest.cuisine.isNotEmpty)
                ? rest.cuisine
                : 'Corporate Event · ${cb.eventType.replaceAll('_', ' ')}',
            diningStyle: 'Corporate',
            rating: rest?.rating ?? 5.0,
            reviewCount: rest?.reviewCount ?? 0,
            waitTime: '',
            distance: rest?.distance ?? '',
            priceLevel: rest?.priceLevel ?? '',
            image: (rest != null && rest.image.isNotEmpty) ? rest.image : '',
            logoImage: rest?.logoImage ?? '',
            coverImage: rest?.coverImage ?? '',
          ),
          date: _formatDate(cb.eventDate),
          time: cb.startTime,
          guests: cb.guestCount,
          table: cb.eventType.replaceAll('_', ' '),
          status: cb.status,
          type: 'CORPORATE',
        ));
      }

      if (mounted) {
        setState(() {
          _bookings = [...reservations, ...takeawayBookings, ...corpSummaries];
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching bookings: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatDate(dynamic value) {
    final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (d == null) return '';
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _formatTime(dynamic value) {
    final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (d == null) return value?.toString() ?? '';
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final suffix = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:${d.minute.toString().padLeft(2, '0')} $suffix';
  }

  List<BookingSummary> get _filteredBookings {
    switch (_serviceFilter) {
      case 1: return _bookings.where((b) => b.type == 'REGULAR').toList();
      case 2: return _bookings.where((b) => b.type == 'GROUP').toList();
      case 3: return _bookings.where((b) => b.type == 'CORPORATE').toList();
      case 4: return _bookings.where((b) => b.type == 'TAKEAWAY').toList();
      case 5: return _bookings.where((b) => b.type == 'DINITICKET').toList();
      default: return _bookings;
    }
  }

  bool _isUpcomingStatus(String status) => const {
    'UPCOMING', 'PENDING', 'CONFIRMED', 'ARRIVED', 'CHECKED_IN', 'DINING',
    'PLACED', 'ACCEPTED', 'PREPARING', 'READY', 'RESERVED',
    'REQUESTED', 'QUOTED', 'CHANGES_REQUESTED', 'QUOTATION_ACCEPTED',
  }.contains(status.trim().toUpperCase());

  bool _isCompletedStatus(String status) => const {
    'COMPLETED', 'CHECKED_OUT', 'COLLECTED', 'PICKED_UP', 'SERVED',
    'DELIVERED', 'FINISHED'
  }.contains(status.trim().toUpperCase());

  bool _isCancelledStatus(String status) => const {
    'CANCELLED', 'CANCELED', 'REJECTED', 'DECLINED', 'EXPIRED',
    'CANCELLED_BY_CUSTOMER', 'CANCELLED_BY_RESTAURANT',
    'CANCELED_BY_CUSTOMER', 'CANCELED_BY_RESTAURANT'
  }.contains(status.trim().toUpperCase());

  static const _serviceCategories = <String>[
    'All',
    'Regular Bookings',
    'Group Bookings',
    'Corporate Bookings',
    'Takeaway Orders',
    'DiniTicket Orders',
  ];

  Future<void> _confirmCancel(BookingSummary b) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking?'),
        content: Text('Are you sure you want to cancel your booking at "${b.restaurant.name.isNotEmpty ? b.restaurant.name : 'the restaurant'}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No, Keep')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (b.type == 'TAKEAWAY') {
        await TakeawayRepository().cancel(b.id);
      } else {
        await ReservationRepository().cancelReservation(b.id);
      }
      if (mounted) {
        showBookEatMessage(context, 'Booking cancelled successfully.');
        await _fetchBookings();
      }
    } catch (e) {
      if (!mounted) return;
      var message = 'Unable to cancel booking. Please refresh and try again.';
      if (e is DioException) {
        final body = e.response?.data;
        final backendMessage = body is Map ? body['message']?.toString() : null;
        if (backendMessage != null && backendMessage.isNotEmpty) {
          message = backendMessage;
        } else if (e.response?.statusCode == 409) {
          message = 'This booking can no longer be cancelled because its cancellation window has closed or its status changed.';
        }
      }
      showBookEatMessage(context, message);
      await _fetchBookings();
    }
  }

  Future<void> _confirmComplete(BookingSummary b) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete Dining?'),
        content: Text('Mark your booking at "${b.restaurant.name.isNotEmpty ? b.restaurant.name : 'the restaurant'}" as completed?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not Yet')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Completed'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (b.type == 'TAKEAWAY') {
        if (mounted) showBookEatMessage(context, 'Takeaway order marked as collected.');
      } else {
        await ReservationRepository().completeReservation(b.id);
        if (mounted) showBookEatMessage(context, 'Booking marked as completed!');
      }
      if (mounted) await _fetchBookings();
    } catch (e) {
      if (mounted) showBookEatMessage(context, 'Unable to complete booking: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('My Bookings',
                style: Theme.of(context).textTheme.headlineMedium),
            Text('View and manage your reservations.',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: <Widget>[
          ValueListenableBuilder<int>(
            valueListenable: CustomerNotificationService.instance.unreadCount,
            builder: (context, count, _) {
              return IconButton(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.notifications),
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
        toolbarHeight: 74,
      ),
      body: ResponsiveBody(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: _isLoading 
            ? const Center(child: CircularProgressIndicator()) 
            : ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            _BookingTabs(
              selected: _tab,
              onChanged: (index) { setState(() => _tab = index); _fetchBookings(); },
            ),
            const SizedBox(height: 10),
            // Service category filter chips
            SizedBox(
              height: 38,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _serviceCategories.length,
                itemBuilder: (context, index) {
                  final cat = _serviceCategories[index];
                  final selected = _serviceFilter == index;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(cat, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      selected: selected,
                      selectedColor: AppColors.gold,
                      onSelected: (_) => setState(() => _serviceFilter = index),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            if (_serviceFilter == 2) ...[
              InkWell(
                onTap: () => Navigator.pushNamed(context, AppRoutes.groupBookingJoin),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.group_add_rounded, color: AppColors.goldDeep, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Have an invitation code? Join a group booking',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.goldDeep),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: AppColors.goldDeep),
                    ],
                  ),
                ),
              ),
            ],
            if (_serviceFilter == 3) ...[
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyCorporateBookingsScreen()),
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.business_center_rounded, color: AppColors.goldDeep, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'View Corporate Bookings & Quotations',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.goldDeep),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: AppColors.goldDeep),
                    ],
                  ),
                ),
              ),
            ],
            if (_tab == 0) ...<Widget>[
              // UPCOMING TAB - backend data only.
              ..._filteredBookings.where((b) => _isUpcomingStatus(b.status)).map((b) => Padding(
                padding: const EdgeInsets.only(bottom: 15),
                child: _CompactBookingCard(
                  bookingId: b.id,
                  restaurant: b.restaurant,
                  date: b.date,
                  time: b.time,
                  guests: '${b.guests} Guests',
                  table: b.table,
                  status: b.status == 'PENDING' ? 'Pending' : (b.status == 'CONFIRMED' ? 'Confirmed' : b.status),
                  onTap: () {
                    if (b.type == 'TAKEAWAY') {
                      Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus);
                    } else if (b.type == 'CORPORATE') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CorporateQuotationDetailsScreen(bookingId: b.id),
                        ),
                      );
                    } else {
                      Navigator.pushNamed(context, AppRoutes.bookingDetails, arguments: b);
                    }
                  },
                  onCancel: b.type != 'TAKEAWAY' && b.canCancelNow ? () => _confirmCancel(b) : null,
                  onComplete: null,
                ),
              )),
              if (_filteredBookings.where((b) => _isUpcomingStatus(b.status)).isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: Text('No bookings found.')),
                ),
              const SizedBox(height: 15),
              SurfaceCard(
                color: AppColors.gold.withValues(alpha: 0.08),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.card_giftcard_rounded,
                        color: AppColors.goldDeep, size: 31),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Love dining with us?',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                          Text('Invite your friends and earn rewards!',
                              style: TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showShareAppSheet(context),
                      child: const Text('Invite Now'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SurfaceCard(
                onTap: () => Navigator.pushNamed(context, AppRoutes.raiseIssueCategory),
                child: const Row(
                  children: <Widget>[
                    Icon(Icons.support_agent_rounded,
                        color: AppColors.goldDeep, size: 30),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Need help?',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                          Text('Contact our support team for any assistance.',
                              style: TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ] else if (_tab == 1) ...<Widget>[
              // COMPLETED TAB (Only Completed Dining & Takeaway History)
              ..._filteredBookings.where((b) => _isCompletedStatus(b.status)).map((b) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _CompletedBookingCard(
                  bookingId: b.id,
                  foodOrderId: b.foodOrderId,
                  isTakeaway: b.type == 'TAKEAWAY',
                  restaurant: b.restaurant,
                  date: b.date,
                  time: b.time,
                  guests: b.type == 'TAKEAWAY' ? '${b.guests} ${b.guests == 1 ? 'Item' : 'Items'}' : '${b.guests} Guests',
                  table: b.table.isNotEmpty ? b.table : (b.type == 'TAKEAWAY' ? 'Takeaway' : 'Table'),
                  totalAmount: 'Completed',
                  onReviewReturned: _fetchBookings,
                  onTap: () {
                    if (b.type == 'TAKEAWAY') {
                      Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus);
                    } else if (b.type == 'CORPORATE') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CorporateQuotationDetailsScreen(bookingId: b.id),
                        ),
                      );
                    } else {
                      Navigator.pushNamed(context, AppRoutes.bookingDetails, arguments: b);
                    }
                  },
                ),
              )),
              if (_filteredBookings.where((b) => _isCompletedStatus(b.status)).isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.history_rounded, size: 48, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('No completed bookings yet',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        SizedBox(height: 4),
                        Text('Your finished reservations and takeaway orders will appear here.',
                            style: TextStyle(color: Colors.grey, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
            ] else if (_tab == 2) ...<Widget>[
              // CANCELLED TAB (Only Cancelled Bookings)
              ..._filteredBookings.where((b) => _isCancelledStatus(b.status)).map((b) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _CancelledBookingCard(
                  restaurant: b.restaurant,
                  date: b.date,
                  time: b.time,
                  guests: '${b.guests} Guests',
                  table: b.table.isNotEmpty ? b.table : (b.type == 'TAKEAWAY' ? 'Takeaway' : 'Table'),
                  cancelReason: 'Cancelled by customer',
                  onTap: () {
                    if (b.type == 'TAKEAWAY') {
                      Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus);
                    } else if (b.type == 'CORPORATE') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CorporateQuotationDetailsScreen(bookingId: b.id),
                        ),
                      );
                    } else {
                      Navigator.pushNamed(context, AppRoutes.bookingDetails, arguments: b);
                    }
                  },
                ),
              )),
              if (_filteredBookings.where((b) => _isCancelledStatus(b.status)).isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event_busy_rounded, size: 48, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('No cancelled bookings',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 1),
    );
  }

  void _showShareAppSheet(BuildContext context) {
    const appLink = 'https://play.google.com/store/apps/details?id=tech.dinibee.customer';
    const inviteMessage =
        'Join me on DiniBee! Book restaurant tables, pre-order meals, and earn loyalty rewards: $appLink';

    Future<void> launchShareTarget(BuildContext sheetCtx, Uri uri) async {
      Navigator.pop(sheetCtx);
      var launched = false;
      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
      if (!launched) {
        await Clipboard.setData(const ClipboardData(text: inviteMessage));
        if (context.mounted) {
          showBookEatMessage(
            context,
            'App invite link copied so you can paste and share it!',
          );
        }
      }
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        final dark = Theme.of(sheetCtx).brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.share_rounded, color: AppColors.goldDeep),
                    SizedBox(width: 8),
                    Text(
                      'Invite Friends to DiniBee',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Share the DiniBee app link with your friends and earn rewards when they dine!',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: dark ? Colors.white60 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF262A30) : const Color(0xFFFFFBF0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.link_rounded, color: AppColors.goldDeep, size: 19),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          appLink,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.goldDeep,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(const ClipboardData(text: inviteMessage));
                          if (!sheetCtx.mounted) return;
                          Navigator.pop(sheetCtx);
                          if (context.mounted) {
                            showBookEatMessage(context, 'DiniBee invite link copied!');
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copy Link'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => launchShareTarget(
                          sheetCtx,
                          Uri.parse('https://wa.me/?text=${Uri.encodeComponent(inviteMessage)}'),
                        ),
                        icon: const Icon(Icons.chat_rounded, size: 17, color: Color(0xFF16A34A)),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => launchShareTarget(
                          sheetCtx,
                          Uri(scheme: 'sms', queryParameters: {'body': inviteMessage}),
                        ),
                        icon: const Icon(Icons.sms_outlined, size: 17),
                        label: const Text('SMS'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => launchShareTarget(
                          sheetCtx,
                          Uri(
                            scheme: 'mailto',
                            queryParameters: {
                              'subject': 'Try DiniBee for table bookings & rewards!',
                              'body': inviteMessage,
                            },
                          ),
                        ),
                        icon: const Icon(Icons.email_outlined, size: 17),
                        label: const Text('Email'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BookingTabs extends StatelessWidget {
  const _BookingTabs({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = <String>['Upcoming', 'Completed', 'Cancelled'];
    const icons = <IconData>[
      Icons.calendar_month_outlined,
      Icons.check_box_outlined,
      Icons.cancel_outlined,
    ];
    return SurfaceCard(
      padding: const EdgeInsets.all(4),
      radius: 99,
      child: Row(
        children: List<Widget>.generate(labels.length, (index) {
          final active = selected == index;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(index),
              borderRadius: BorderRadius.circular(99),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.gold.withValues(alpha: 0.13)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      icons[index],
                      size: 17,
                      color: active
                          ? AppColors.goldDeep
                          : Theme.of(context).textTheme.bodySmall?.color,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        labels[index],
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: active ? AppColors.goldDeep : null,
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _CompletedBookingCard extends StatelessWidget {
  const _CompletedBookingCard({
    required this.bookingId,
    this.foodOrderId = '',
    this.isTakeaway = false,
    required this.restaurant,
    required this.date,
    required this.time,
    required this.guests,
    required this.table,
    required this.totalAmount,
    this.onReviewReturned,
    required this.onTap,
  });

  final String bookingId;
  final String foodOrderId;
  final bool isTakeaway;
  final Restaurant restaurant;
  final String date;
  final String time;
  final String guests;
  final String table;
  final String totalAmount;
  final VoidCallback? onReviewReturned;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 90,
                  height: 90,
                  child: BackendImage(restaurant.logoImage.isNotEmpty ? restaurant.logoImage : (restaurant.image.isNotEmpty ? restaurant.image : restaurant.coverImage), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            restaurant.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () {
                                showSupportOptionsSheet(
                                  context: context,
                                  orderNo: '',
                                  restaurantName: restaurant.name,
                                );
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFDE8E8),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFFD32F2F), width: 1.2),
                                ),
                                child: const Icon(Icons.headphones_rounded, size: 15, color: Color(0xFFD32F2F)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle_rounded, size: 12, color: Color(0xFF2E7D32)),
                                  SizedBox(width: 4),
                                  Text(
                                    'Completed',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${restaurant.cuisine} • ${restaurant.diningStyle}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        _BookingMeta(icon: Icons.calendar_month_outlined, value: date),
                        _BookingMeta(icon: Icons.schedule, value: time),
                        _BookingMeta(icon: Icons.groups_2_outlined, value: guests),
                        _BookingMeta(icon: Icons.table_restaurant_outlined, value: table),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.bookingCompleted, arguments: bookingId),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.receipt_long_rounded, size: 14),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('View Receipt', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.pushNamed(
                      context,
                      AppRoutes.rateReview,
                      arguments: {
                        'bookingId': bookingId,
                        'foodOrderId': foodOrderId,
                        'isTakeaway': isTakeaway,
                        'restaurantId': restaurant.id,
                        'restaurantName': restaurant.name,
                      },
                    );
                    onReviewReturned?.call();
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.star_outline_rounded, size: 14, color: AppColors.goldDeep),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Rate & Review', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.bookingDateTime),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: const Color(0xFF1E1500),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.autorenew_rounded, size: 14),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Book Again', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CancelledBookingCard extends StatelessWidget {
  const _CancelledBookingCard({
    required this.restaurant,
    required this.date,
    required this.time,
    required this.guests,
    required this.table,
    required this.cancelReason,
    required this.onTap,
  });

  final Restaurant restaurant;
  final String date;
  final String time;
  final String guests;
  final String table;
  final String cancelReason;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 90,
                  height: 90,
                  child: BackendImage(restaurant.logoImage.isNotEmpty ? restaurant.logoImage : (restaurant.image.isNotEmpty ? restaurant.image : restaurant.coverImage), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            restaurant.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.cancel_rounded, size: 12, color: Color(0xFFD32F2F)),
                              SizedBox(width: 4),
                              Text(
                                'Cancelled',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFD32F2F),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${restaurant.cuisine} • ${restaurant.diningStyle}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        _BookingMeta(icon: Icons.calendar_month_outlined, value: date),
                        _BookingMeta(icon: Icons.schedule, value: time),
                        _BookingMeta(icon: Icons.groups_2_outlined, value: guests),
                        _BookingMeta(icon: Icons.table_restaurant_outlined, value: table),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5F5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFFCDD2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFFD32F2F)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Reason: $cancelReason',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFD32F2F),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.bookingDateTime),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: const Color(0xFF1E1500),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.autorenew_rounded, size: 16),
              label: const Text(
                'RE-BOOK THIS TABLE',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DishAvatar extends StatelessWidget {
  const _DishAvatar({required this.dish});

  final Dish dish;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ClipOval(
          child: SizedBox(
              width: 30,
              height: 30,
              child: BackendImage(
                dish.image,
                fit: BoxFit.cover,
                width: 30,
                height: 30,
                fallbackAsset: 'assets/images/chef_cooking.png',
              )),
        ),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 54),
          child: Text(
            '${dish.name}\nx1',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 8.5),
          ),
        ),
      ],
    );
  }
}

class _BookingMeta extends StatelessWidget {
  const _BookingMeta({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, color: AppColors.goldDeep, size: 13),
        const SizedBox(width: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _CompactBookingCard extends StatelessWidget {
  const _CompactBookingCard({
    required this.bookingId,
    required this.restaurant,
    required this.date,
    required this.time,
    required this.guests,
    required this.table,
    required this.status,
    required this.onTap,
    this.onCancel,
    this.onComplete,
  });

  final String bookingId;
  final Restaurant restaurant;
  final String date;
  final String time;
  final String guests;
  final String table;
  final String status;
  final VoidCallback? onTap;
  final VoidCallback? onCancel;
  final VoidCallback? onComplete;

  String _cleanTime(String raw) {
    if (raw.endsWith(':00') && raw.length >= 8) {
      return raw.substring(0, raw.length - 3);
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: BackendImage(
                    restaurant.logoImage.isNotEmpty
                        ? restaurant.logoImage
                        : (restaurant.image.isNotEmpty ? restaurant.image : restaurant.coverImage),
                    fit: BoxFit.cover,
                    fallbackAsset: 'assets/images/chef_cooking.png',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      restaurant.name.isNotEmpty ? restaurant.name : 'Restaurant Booking',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 14.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      restaurant.cuisine.isNotEmpty
                          ? (restaurant.diningStyle.isNotEmpty
                              ? '${restaurant.cuisine}  •  ${restaurant.diningStyle}'
                              : restaurant.cuisine)
                          : (restaurant.diningStyle.isNotEmpty ? restaurant.diningStyle : 'Dine-In Reservation'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: status.toUpperCase(),
                color: status.toUpperCase() == 'CANCELLED' || status.toUpperCase() == 'REJECTED'
                    ? AppColors.danger
                    : status.toUpperCase() == 'COMPLETED' || status.toUpperCase() == 'ARRIVED'
                        ? AppColors.success
                        : AppColors.goldDeep,
              ),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right_rounded, size: 18),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: <Widget>[
              if (date.isNotEmpty)
                _BookingMeta(icon: Icons.calendar_month_outlined, value: date),
              if (time.isNotEmpty)
                _BookingMeta(icon: Icons.schedule, value: _cleanTime(time)),
              if (guests.isNotEmpty && guests != '0 Guests')
                _BookingMeta(icon: Icons.groups_2_outlined, value: guests),
              if (table.isNotEmpty)
                _BookingMeta(icon: Icons.table_restaurant_outlined, value: table),
            ],
          ),
          if (onCancel != null || onComplete != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onCancel != null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade300),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onCancel,
                    icon: const Icon(Icons.cancel_outlined, size: 14),
                    label: const Text('Cancel Booking', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                if (onComplete != null) ...[
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onComplete,
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
                    label: const Text('Mark Completed', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String _publicSix(String? value) {
  final clean = (value ?? '').replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
  if (clean.isEmpty) return '—';
  return clean.length <= 6 ? clean : clean.substring(0, 6);
}

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({super.key});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  String? _statusOverride;
  bool _isProcessing = false;
  bool _detailsLoading = true;
  String? _detailsError;
  Map<String, dynamic>? _liveReservation;
  Map<String, dynamic>? _liveRestaurant;
  List<Map<String, dynamic>> _liveOrders = const <Map<String, dynamic>>[];
  String _loadedBookingId = '';
  Timer? _bookingRefreshTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    final id = arg is BookingSummary ? arg.id.trim() : '';
    if (id.isNotEmpty && id != _loadedBookingId) {
      _loadedBookingId = id;
      _bookingRefreshTimer?.cancel();
      _bookingRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (_loadedBookingId.isNotEmpty && !_isProcessing) {
          _loadLiveBooking(_loadedBookingId, silent: true);
        }
      });
      _loadLiveBooking(id);
    } else if (id.isEmpty && _detailsLoading) {
      setState(() {
        _detailsLoading = false;
        _detailsError = 'No booking selected.';
      });
    }
  }

  @override
  void dispose() {
    _bookingRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLiveBooking(String id, {bool silent = false}) async {
    try {
      final reservation = await ReservationRepository().getReservation(id);
      Map<String, dynamic>? restaurant;
      final restaurantId = reservation?['restaurantId']?.toString().trim() ?? '';
      if (restaurantId.isNotEmpty) {
        final response = await ApiClient().dio.get('/restaurants/$restaurantId');
        final data = response.data is Map ? response.data['data'] : null;
        final raw = data is Map ? (data['restaurant'] ?? data) : null;
        if (raw is Map) restaurant = Map<String, dynamic>.from(raw);
      }
      final orders = <Map<String, dynamic>>[];
      try {
        var page = 0;
        while (page < 20) {
          final response = await ApiClient().dio.get('/customer/orders', queryParameters: {'page': page, 'size': 100});
          final data = response.data is Map ? response.data['data'] : null;
          final content = data is Map ? data['content'] : null;
          if (content is! List || content.isEmpty) break;
          for (final raw in content.whereType<Map>()) {
            final m = Map<String, dynamic>.from(raw);
            if (m['reservationId']?.toString() == id) orders.add(m);
          }
          if (data is Map && data['last'] == true) break;
          if (content.length < 100) break;
          page++;
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _liveReservation = reservation;
        _liveRestaurant = restaurant;
        _liveOrders = orders;
        _detailsLoading = false;
        _detailsError = reservation == null ? 'Booking not found.' : null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _detailsLoading = false;
          _detailsError = 'Unable to load booking details.';
        });
      }
    }
  }

  String _text(dynamic value) {
    final v = value?.toString().trim() ?? '';
    return v.isEmpty ? '—' : v;
  }

  int? _intOrNull(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  String _liveDate(Map<String, dynamic> r) => _text(r['reservationDate'] ?? r['date']);
  String _liveTime(Map<String, dynamic> r) {
    final raw = (r['startTime'] ?? r['time'] ?? '').toString().trim();
    if (raw.isEmpty) return '—';
    return raw.length >= 5 ? raw.substring(0, 5) : raw;
  }

  Widget _liveBookingHeader(Map<String, dynamic> r) {
    final rest = _liveRestaurant;
    final name = _text(rest?['restaurantName'] ?? rest?['name']);
    final cuisinesRaw = rest?['cuisines'] ?? rest?['cuisine'];
    final cuisine = cuisinesRaw is List
        ? cuisinesRaw.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(', ')
        : _text(cuisinesRaw);
    final reference = _publicSix((r['bookingReference'] ?? r['reference'] ?? r['id'])?.toString());
    final table = _text(r['tableName'] ?? r['tableNumber'] ?? r['tableId']);
    final capacity = _intOrNull(r['tableCapacity'] ?? r['capacity'] ?? r['seatCapacity']);
    final guests = _intOrNull(r['guestCount']);
    final arrival = (r['arrivalStatus'] ?? '').toString().trim().toUpperCase();
    final status = (r['status'] ?? r['bookingStatus'] ?? '').toString().trim().toUpperCase();
    final arrived = arrival == 'ARRIVED' || status == 'ARRIVED' || status == 'CHECKED_IN' || status == 'DINING' || status == 'COMPLETED';
    final arrivalMessage = arrived
        ? 'Restaurant confirmed your arrival.'
        : (arrival.isEmpty ? 'Arrival status unavailable.' : 'Waiting for the restaurant to confirm your arrival.');

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Flexible(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
      ]),
    );

    return SurfaceCard(
      color: Colors.white,
      padding: EdgeInsets.zero,
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(color: Color(0xFFE8F5E9), borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
          child: Row(children: [
            const Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 18),
            const SizedBox(width: 8),
            Text(status.isEmpty ? 'Booking' : 'Booking ${status.replaceAll('_', ' ')}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF2E7D32))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            if (cuisine != '—') Text(cuisine, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 14),
            row('Booking No', reference),
            row('Date', _liveDate(r)),
            row('Time', _liveTime(r)),
            row('Table', capacity == null ? table : '$table ($capacity Seats)'),
            row('Guests', guests == null ? '—' : '$guests People'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFF8E1), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                Icon(arrived ? Icons.check_circle_rounded : Icons.access_time_filled_rounded, color: const Color(0xFFD49B00), size: 24),
                const SizedBox(width: 10),
                Expanded(child: Text(arrivalMessage, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF4E342E)))),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  bool _isUpcomingStatus(String status) {
    final s = status.toUpperCase();
    return s == 'PENDING' || s == 'CONFIRMED' || s == 'UPCOMING';
  }

  Future<void> _handleCancel(String bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Reservation'),
        content: const Text('Are you sure you want to cancel this booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Booking'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _isProcessing = true);
    try {
      await ReservationRepository().cancelReservation(bookingId, reason: 'Cancelled by customer');
      if (mounted) {
        setState(() {
          _statusOverride = 'CANCELLED';
          _isProcessing = false;
        });
        await _loadLiveBooking(bookingId, silent: true);
        if (mounted) showBookEatMessage(context, 'Booking has been cancelled.');
      }
    } catch (e) {
      // The restaurant may have changed/cancelled/completed the reservation
      // while this screen was open. Reload that authoritative state instead of
      // leaving a stale Confirmed card behind after a 409.
      try { await _loadLiveBooking(bookingId, silent: true); } catch (_) {}
      if (mounted) {
        setState(() => _isProcessing = false);
        final latest = (_liveReservation?['status'] ?? '').toString().toUpperCase();
        if (latest == 'CANCELLED') {
          _statusOverride = 'CANCELLED';
          showBookEatMessage(context, 'This booking was already cancelled by the restaurant.');
        } else if (latest == 'COMPLETED') {
          _statusOverride = 'COMPLETED';
          showBookEatMessage(context, 'This booking is already completed.');
        } else {
          showBookEatMessage(context, 'Cancellation is not available for the current booking status.');
        }
      }
    }
  }

  Future<void> _handleComplete(String bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete Booking'),
        content: const Text('Mark this table reservation as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Completed'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _isProcessing = true);
    try {
      await ReservationRepository().completeReservation(bookingId);
      if (mounted) {
        setState(() {
          _statusOverride = 'COMPLETED';
          _isProcessing = false;
        });
        showBookEatMessage(context, 'Booking marked as completed!');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        showBookEatMessage(context, 'Unable to complete booking: $e');
      }
    }
  }

  Future<void> _openLiveDineInMenu(String bookingId, String restaurantId) async {
    if (bookingId.isEmpty || restaurantId.isEmpty) return;
    List<Dish> dishes;
    try {
      dishes = await MenuRepository().getRestaurantMenu(restaurantId, serviceType: 'DINE_IN');
    } catch (_) {
      dishes = const <Dish>[];
    }
    if (!mounted) return;
    if (dishes.isEmpty) {
      showBookEatMessage(context, 'No live restaurant food menu is available.');
      return;
    }
    final quantities = <String, int>{};
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final total = dishes.fold<double>(0, (sum, d) => sum + d.price * (quantities[d.id] ?? 0));
          return SafeArea(
            child: FractionallySizedBox(
              heightFactor: 0.88,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
                  child: Row(children: [
                    const Expanded(child: Text('Restaurant Food Menu', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
                    IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
                  ]),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: dishes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final dish = dishes[index];
                      final qty = quantities[dish.id] ?? 0;
                      return SurfaceCard(
                        child: Row(children: [
                          SizedBox(width: 70, height: 70, child: ClipRRect(borderRadius: BorderRadius.circular(10), child: BackendImage(dish.image, fit: BoxFit.cover))),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(dish.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text('₹${dish.price.toStringAsFixed(0)}', style: const TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w800)),
                          ])),
                          if (qty == 0)
                            OutlinedButton(onPressed: () => setSheetState(() => quantities[dish.id] = 1), child: const Text('Add'))
                          else
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(onPressed: () => setSheetState(() { if (qty <= 1) quantities.remove(dish.id); else quantities[dish.id] = qty - 1; }), icon: const Icon(Icons.remove_circle_outline)),
                              Text('$qty', style: const TextStyle(fontWeight: FontWeight.w800)),
                              IconButton(onPressed: () => setSheetState(() => quantities[dish.id] = qty + 1), icon: const Icon(Icons.add_circle_outline)),
                            ]),
                        ]),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: quantities.isEmpty ? null : () async {
                        try {
                          await ReservationRepository().placeDineInOrder(reservationId: bookingId, restaurantId: restaurantId, quantities: quantities);
                          if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                        } catch (e) {
                          if (sheetContext.mounted) ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(content: Text('Unable to place food order: $e')));
                        }
                      },
                      child: Text('PLACE FOOD ORDER · ₹${total.toStringAsFixed(0)}'),
                    ),
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
    if (result == true && mounted) {
      showBookEatMessage(context, 'Food order placed for this table booking.');
      await _loadLiveBooking(bookingId, silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = ModalRoute.of(context)?.settings.arguments as BookingSummary?;
    final draft = BookingDraftState.instance;
    final r = _liveReservation;
    final restaurant = booking?.restaurant;
    final liveOrderItems = <Map<String, dynamic>>[];
    double liveOrderTotal = 0;
    for (final order in _liveOrders) {
      final status = (order['status'] ?? '').toString().toUpperCase();
      if (status == 'CANCELLED' || status == 'REJECTED') continue;
      final items = order['items'];
      if (items is List) liveOrderItems.addAll(items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
      final total = order['total'];
      liveOrderTotal += total is num ? total.toDouble() : double.tryParse('$total') ?? 0;
    }
    final backendPaymentStatus = (r?['paymentStatus'] ?? 'UNPAID').toString().toUpperCase();
    final date = r == null ? '—' : _liveDate(r);
    final time = r == null ? '—' : _liveTime(r);
    final guestCount = r == null
        ? booking?.guests
        : (_intOrNull(r['guestCount']) ?? _intOrNull(r['partySize']) ?? _intOrNull(r['guests']) ?? booking?.guests);
    final guests = guestCount == null ? '—' : '$guestCount Guests';
    final table = r == null ? '—' : _text(r['tableName'] ?? r['tableNumber'] ?? r['tableId']);
    final bookingId = booking?.id.trim() ?? '';
    final restaurantId = (r?['restaurantId'] ?? restaurant?.id ?? draft.restaurant?.id ?? '').toString().trim();
    final restaurantName = (restaurant?.name.isNotEmpty == true
            ? restaurant!.name
            : (_liveRestaurant?['restaurantName'] ?? _liveRestaurant?['name'] ?? draft.restaurant?.name ?? 'Restaurant'))
        .toString().trim();

    final backendStatus = r == null ? '' : (r['status'] ?? r['bookingStatus'] ?? '').toString();
    final currentStatus = _statusOverride ?? (backendStatus.isNotEmpty ? backendStatus : (booking?.status ?? ''));
    final isUpcoming = _isUpcomingStatus(currentStatus);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Details'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Reservation status',
            onPressed: bookingId.isEmpty
                ? null
                : () {
                    if (booking?.type == 'TAKEAWAY') {
                      Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus);
                    } else {
                      Navigator.pushNamed(context, AppRoutes.reservationStatus, arguments: bookingId);
                    }
                  },
          ),
        ],
      ),
      body: ResponsiveBody(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            if (_detailsLoading)
              const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: CircularProgressIndicator()))
            else if (_detailsError != null)
              SurfaceCard(child: Text(_detailsError!))
            else if (_liveReservation != null)
              _liveBookingHeader(_liveReservation!),
            const SizedBox(height: 11),
            _BookingHero(
              restaurant: restaurant,
              status: currentStatus,
              onDirections: () => showBookEatMessage(
                  context, 'Opening directions to ${restaurant?.name ?? "restaurant"}.'),
            ),
            const SizedBox(height: 11),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              child: Row(
                children: <Widget>[
                  Expanded(
                      child: _Stat(
                          icon: Icons.calendar_month_outlined,
                          label: 'Date',
                          value: date,
                          subValue: '')),
                  const SizedBox(height: 48, child: VerticalDivider()),
                  Expanded(
                      child: _Stat(
                          icon: Icons.schedule,
                          label: 'Time',
                          value: time,
                          subValue: '(15 mins early)')),
                  const SizedBox(height: 48, child: VerticalDivider()),
                  Expanded(
                      child: _Stat(
                          icon: Icons.groups_2_outlined,
                          label: 'Guests',
                          value: guests)),
                  const SizedBox(height: 48, child: VerticalDivider()),
                  Expanded(
                      child: _Stat(
                          icon: Icons.table_restaurant_outlined,
                          label: 'Table',
                          value: table,
                          subValue: '(Indoor)')),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SurfaceCard(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text('Booking ID', style: TextStyle(fontSize: 10)),
                        const SizedBox(height: 3),
                        Text(_publicSix(bookingId),
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text('Reserved for $date',
                          style: const TextStyle(fontSize: 10)),
                      Text('at $time', style: const TextStyle(fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
            if (booking?.type == 'GROUP') ...[
              const SizedBox(height: 12),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.groups_2_rounded, color: AppColors.goldDeep, size: 22),
                        const SizedBox(width: 8),
                        const Text('Group Booking Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('GROUP', style: TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Guests:', style: TextStyle(fontSize: 13, color: Colors.grey)),
                        Text('${guestCount ?? booking?.guests ?? 4} Guests', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Joined / Pending:', style: TextStyle(fontSize: 13, color: Colors.grey)),
                        Builder(
                          builder: (context) {
                            final totalG = guestCount ?? booking?.guests ?? 4;
                            final joinedG = GroupBookingState.instance.guestsJoinedCount > 0
                                ? GroupBookingState.instance.guestsJoinedCount
                                : 1;
                            final pendingG = (totalG - joinedG) > 0 ? (totalG - joinedG) : 0;
                            return Text(
                              '$joinedG Joined • $pendingG Pending',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF12B76A)),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Payment Mode:', style: TextStyle(fontSize: 13, color: Colors.grey)),
                        Text(
                          GroupBookingState.instance.paymentMode == 'HOST_PAYS'
                              ? 'Full Payment (Paid by Host)'
                              : 'Split Payment (₹${GroupBookingState.instance.individualShareAmount.toInt()} / guest)',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              GroupBookingState.instance.restoreFromBookingSummary(booking);
                              Navigator.pushNamed(context, AppRoutes.groupBookingInvite, arguments: booking?.id);
                            },
                            icon: const Icon(Icons.share_outlined, size: 15),
                            label: const Text('Invite Link', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 40),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                        child: Text(
                            liveOrderItems.isNotEmpty
                                ? 'Pre-Ordered Items (${liveOrderItems.length})'
                                : 'Pre-Ordered Items',
                            style: Theme.of(context).textTheme.titleMedium)),
                    if (liveOrderItems.isNotEmpty)
                      TextButton(
                        onPressed: () => _openLiveDineInMenu(bookingId, r?['restaurantId']?.toString() ?? ''),
                        child: const Text('Add More'),
                      ),
                  ],
                ),
                if (liveOrderItems.isNotEmpty)
                  SurfaceCard(
                    child: Column(
                      children: <Widget>[
                        ...liveOrderItems.map((item) {
                          final qty = item['quantity'] is num ? (item['quantity'] as num).toInt() : 1;
                          final priceRaw = item['unitPrice'] ?? item['baseUnitPrice'] ?? 0;
                          final price = priceRaw is num ? priceRaw.toDouble() : double.tryParse('$priceRaw') ?? 0;
                          return Column(children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text((item['itemName'] ?? 'Food item').toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text('$qty × ₹${price.toStringAsFixed(0)}'),
                              trailing: Text('₹${(qty * price).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ),
                            const Divider(height: 1),
                          ]);
                        }),
                        AmountRow(
                            label: 'Total Food Order Amount',
                            amount: '₹${liveOrderTotal.toStringAsFixed(0)}',
                            emphasized: true),
                      ],
                    ),
                  )
                else
                  SurfaceCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.restaurant_menu_rounded, color: Colors.grey, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'No food order yet. After arrival, use Order Food to choose from the restaurant live menu.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Text('Payment Summary',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 7),
                SurfaceCard(
                  child: Column(
                    children: <Widget>[
                      if (_liveOrders.isNotEmpty) ...[
                        AmountRow(
                            label: 'Food Order Total',
                            amount: '₹${liveOrderTotal.toStringAsFixed(0)}'),
                        const Divider(height: 1),
                        AmountRow(
                            label: backendPaymentStatus == 'PAID' ? 'Paid Amount' : 'Amount Due',
                            amount: '₹${liveOrderTotal.toStringAsFixed(0)}',
                            emphasized: true,
                            success: backendPaymentStatus == 'PAID'),
                      ] else ...[
                        const AmountRow(label: 'Table Reservation', amount: 'Confirmed'),
                        const Divider(height: 1),
                        const AmountRow(
                            label: 'Dining Bill',
                            amount: 'Pay at Restaurant',
                            emphasized: true),
                      ],
                      Align(
                        alignment: Alignment.centerRight,
                        child: StatusPill(
                          label: currentStatus == 'COMPLETED'
                              ? 'Completed'
                              : (currentStatus == 'CANCELLED' ? 'Cancelled' : 'Confirmed'),
                          color: currentStatus == 'COMPLETED'
                              ? AppColors.success
                              : (currentStatus == 'CANCELLED' ? AppColors.danger : AppColors.goldDeep),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            if (restaurantId.isNotEmpty) {
                              final effectiveBookingId = bookingId.isNotEmpty ? bookingId : (r?['id']?.toString() ?? '');
                              final rTotalRaw = r?['totalAmount'] ?? r?['total'] ?? r?['amountDue'] ?? r?['billAmount'];
                              final rTotal = rTotalRaw is num ? rTotalRaw.toDouble() : double.tryParse('$rTotalRaw');
                              final effectiveAmount = liveOrderTotal > 0 ? liveOrderTotal : (rTotal != null && rTotal > 0 ? rTotal : null);
                              final effectiveGuests = guestCount ?? (booking?.guests != null && booking!.guests > 0 ? booking.guests : 2);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PayBillScreen(
                                    restaurantId: restaurantId,
                                    restaurantName: restaurantName,
                                    bookingId: effectiveBookingId,
                                    initialAmount: effectiveAmount,
                                    initialGuests: effectiveGuests,
                                  ),
                                ),
                              );
                            } else {
                              showBookEatMessage(context, 'Restaurant details not available for Pay Bill.');
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.goldDeep,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.payment_rounded, color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Pay Bill',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, color: Colors.white, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            SurfaceCard(
              color: const Color(0x0FF2B705),
              child: BookingInfoRow(
                icon: Icons.note_alt_outlined,
                label: 'Special Request',
                value: draft.specialRequest.isNotEmpty ? draft.specialRequest : 'None requested',
              ),
            ),
            const SizedBox(height: 10),
            SurfaceCard(
              child: Row(
                children: <Widget>[
                  const Icon(Icons.schedule, color: AppColors.goldDeep),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Arrive 10 mins early. Your table is held for 15 mins after the booking time.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if ((currentStatus.toUpperCase() == 'ARRIVED' ||
                currentStatus.toUpperCase() == 'CHECKED_IN' ||
                currentStatus.toUpperCase() == 'DINING') &&
                r != null && (r['restaurantId']?.toString().isNotEmpty ?? false))
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openLiveDineInMenu(bookingId, r['restaurantId'].toString()),
                  icon: const Icon(Icons.restaurant_menu_rounded),
                  label: const Text('ORDER FOOD FROM LIVE MENU'),
                ),
              ),
            if ((currentStatus.toUpperCase() == 'ARRIVED' || currentStatus.toUpperCase() == 'CHECKED_IN' || currentStatus.toUpperCase() == 'DINING'))
              const SizedBox(height: 12),
            // Help & Support Card
            ListenableBuilder(
              listenable: SupportTicketBridge.instance,
              builder: (context, _) {
                final ticket = SupportTicketBridge.instance.activeTicket;
                final hasTicket = ticket != null;

                return Material(
                  color: const Color(0xFFFFFBF0),
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: hasTicket ? const Color(0xFFD32F2F) : AppColors.goldDeep,
                      width: hasTicket ? 1.5 : 1.0,
                    ),
                  ),
                  child: ListTile(
                    onTap: () {
                      if (hasTicket) {
                        Navigator.pushNamed(context, AppRoutes.supportTicketDetails);
                      } else {
                        showSupportOptionsSheet(
                          context: context,
                          orderNo: '',
                          restaurantName: restaurant?.name ?? 'Restaurant',
                        );
                      }
                    },
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: hasTicket ? const Color(0xFFFDE8E8) : AppColors.gold.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.headphones_rounded,
                        color: hasTicket ? const Color(0xFFD32F2F) : AppColors.goldDeep,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Help & Support',
                      style: TextStyle(
                        fontFamily: 'BookEatSans',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: hasTicket
                        ? Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Text(
                                'Ticket ${ticket.ticketId}',
                                style: const TextStyle(
                                  fontFamily: 'BookEatSans',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F5E9),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  ticket.status == 'OPEN' ? 'In Progress' : ticket.status,
                                  style: const TextStyle(
                                    fontFamily: 'BookEatSans',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2E7D32),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const Text(
                            'Raise issue, chat or email support',
                            style: TextStyle(fontFamily: 'BookEatSans', fontSize: 11.5, color: Colors.grey),
                          ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: bookingId.isEmpty
                  ? null
                  : () {
                      if (booking?.type == 'TAKEAWAY') {
                        Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus);
                      } else {
                        Navigator.pushNamed(context, AppRoutes.reservationStatus, arguments: bookingId);
                      }
                    },
              icon: const Icon(Icons.timeline_rounded),
              label: Text(booking?.type == 'TAKEAWAY' ? 'VIEW ORDER STATUS' : 'VIEW RESERVATION STATUS'),
            ),
            const SizedBox(height: 12),
            if (_isProcessing)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (isUpcoming) ...[
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _handleCancel(bookingId),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 16, color: AppColors.danger),
                      label: const Text('Cancel Booking'),
                    ),
                  ),

                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: restaurant == null ? null : () async {
                    final phone = await DiscoveryRepository().getRestaurantPhone(restaurant.id);
                    if (!mounted) return;
                    if (phone == null || phone.isEmpty) { showBookEatMessage(context, 'Restaurant phone number is not available.'); return; }
                    final uri = Uri(scheme: 'tel', path: phone);
                    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) { showBookEatMessage(context, 'Unable to open the phone dialer.'); }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: const Color(0xFF201700),
                  ),
                  icon: const Icon(Icons.support_agent_rounded, size: 16),
                  label: const Text('Contact Restaurant'),
                ),
              ),
            ] else if (currentStatus == 'COMPLETED') ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF81C784)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This reservation is completed. Thanks for dining with us!',
                        style: TextStyle(
                            color: Color(0xFF1B5E20),
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (currentStatus == 'CANCELLED') ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE57373)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.cancel_rounded, color: AppColors.danger),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This reservation was cancelled.',
                        style: TextStyle(
                            color: Color(0xFFB71C1C),
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 1),
    );
  }
}

class _BookingHero extends StatelessWidget {
  const _BookingHero({
    required this.onDirections,
    this.restaurant,
    this.status = 'Upcoming',
  });

  final VoidCallback onDirections;
  final Restaurant? restaurant;
  final String status;

  @override
  Widget build(BuildContext context) {
    final imagePath = (restaurant != null && (restaurant!.coverImage.isNotEmpty || restaurant!.image.isNotEmpty || restaurant!.logoImage.isNotEmpty))
        ? (restaurant!.coverImage.isNotEmpty ? restaurant!.coverImage : (restaurant!.image.isNotEmpty ? restaurant!.image : restaurant!.logoImage))
        : 'assets/images/Chinese/cuisine_continental.png';

    final name = (restaurant != null && restaurant!.name.isNotEmpty) ? restaurant!.name : 'Restaurant';
    final cuisineStyle = (restaurant != null && restaurant!.cuisine.isNotEmpty)
        ? (restaurant!.diningStyle.isNotEmpty ? '${restaurant!.cuisine}  •  ${restaurant!.diningStyle}' : restaurant!.cuisine)
        : (restaurant?.diningStyle.isNotEmpty == true ? restaurant!.diningStyle : 'Dine-In Restaurant');

    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: SizedBox(
        height: 160,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            BackendImage(
              imagePath,
              fit: BoxFit.cover,
              fallbackAsset: 'assets/images/Chinese/cuisine_continental.png',
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Colors.transparent, Color(0xD9000000)],
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: StatusPill(
                label: status == 'PENDING' ? 'Pending' : (status == 'CONFIRMED' ? 'Confirmed' : status),
                color: status == 'COMPLETED'
                    ? AppColors.success
                    : (status == 'CANCELLED' ? AppColors.danger : AppColors.goldDeep),
              ),
            ),
            Positioned(
              top: 9,
              right: 9,
              child: OutlinedButton.icon(
                onPressed: onDirections,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  side: const BorderSide(color: AppColors.gold),
                  backgroundColor: Colors.black45,
                  minimumSize: const Size(110, 36),
                ),
                icon: const Icon(Icons.near_me_outlined, size: 16),
                label: const Text('Get Directions',
                    style: TextStyle(fontSize: 10)),
              ),
            ),
            Positioned(
              left: 14,
              bottom: 13,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800),
                  ),
                  Text(
                    cuisineStyle,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(
      {required this.icon,
      required this.label,
      required this.value,
      this.subValue});

  final IconData icon;
  final String label;
  final String value;
  final String? subValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Icon(icon, color: AppColors.goldDeep, size: 20),
        const SizedBox(height: 4),
        Text(label,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 8)),
        const SizedBox(height: 2),
        Text(value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
        if (subValue != null)
          Text(subValue!,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontSize: 7.5)),
      ],
    );
  }
}

class ReservationStatusScreen extends StatefulWidget {
  const ReservationStatusScreen({super.key});
  @override
  State<ReservationStatusScreen> createState() => _ReservationStatusScreenState();
}

class _ReservationStatusScreenState extends State<ReservationStatusScreen> {
  final _repo = ReservationRepository();
  Map<String, dynamic>? _reservation;
  Map<String, dynamic>? _restaurant;
  bool _loading = true;
  String? _error;

  String _id = '';
  Timer? _statusTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id.isNotEmpty || !_loading) return;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String && arg.trim().isNotEmpty) {
      _id = arg.trim();
    } else if (arg is BookingSummary && arg.id.isNotEmpty) {
      _id = arg.id;
    } else {
      _id = BookingDraftState.instance.lastCreatedReservationId ?? '';
    }
    _load();
    _statusTimer?.cancel();
    _statusTimer = Timer.periodic(const Duration(seconds: 5), (_) { if (_id.isNotEmpty) _load(silent: true); });
  }

  @override
  void dispose() { _statusTimer?.cancel(); super.dispose(); }

  Future<void> _load({bool silent = false}) async {
    if (_id.isEmpty) { setState(() { _loading=false; _error='No reservation selected.'; }); return; }
    try {
      Map<String, dynamic>? r;
      try {
        r = await _repo.getReservation(_id);
      } catch (e) {
        // If this ID is actually a takeaway order, seamlessly redirect to Takeaway Order Status
        try {
          final orderRes = await ApiClient().dio.get('/customer/orders/$_id');
          final orderData = orderRes.data is Map ? orderRes.data['data'] : null;
          if (orderData is Map && mounted) {
            Navigator.pushReplacementNamed(context, AppRoutes.takeawayOrderStatus);
            return;
          }
        } catch (_) {}
        rethrow;
      }

      Map<String,dynamic>? restaurant;
      final rid = r?['restaurantId']?.toString() ?? '';
      if (rid.isNotEmpty) {
        try {
          final response = await ApiClient().dio.get('/restaurants/$rid');
          final d = response.data is Map ? response.data['data'] : null;
          final raw = d is Map ? (d['restaurant'] ?? d) : null;
          if (raw is Map) restaurant = Map<String,dynamic>.from(raw);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() { _reservation=r; _restaurant=restaurant; _loading=false; _error=null; });
    } catch (e) {
      if (!mounted) return;
      if (!silent) setState(() { _loading=false; _error='Reservation not found.'; });
    }
  }

  Future<void> _cancel() async {
    final r=_reservation; if (r==null) return;
    final allowed = r['cancellationAllowed'] != false;
    if (!allowed) { showBookEatMessage(context,'This reservation can no longer be cancelled.'); return; }
    final ok = await showDialog<bool>(context: context, builder: (ctx)=>AlertDialog(
      title: const Text('Cancel Booking?'),
      content: const Text('Are you sure you want to cancel this reservation?'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('No, Keep')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:Colors.red),onPressed:()=>Navigator.pop(ctx,true),child:const Text('Yes, Cancel'))],
    ));
    if(ok!=true)return;
    try {
      await _repo.cancelReservation(_id, version: r['version'] is num ? (r['version'] as num).toInt() : null);
      if(!mounted)return;
      showBookEatMessage(context,'Booking cancelled successfully.');
      await _load();
      if(mounted) Navigator.pushNamedAndRemoveUntil(context, AppRoutes.myBookings, (route)=>route.isFirst);
    } catch(e) { if(mounted) showBookEatMessage(context,'Unable to cancel this booking. It may be outside the cancellation window or already updated.'); }
  }

  String _dateTime() {
    final r=_reservation; if(r==null)return '';
    final date=(r['reservationDate']??'').toString(); final time=(r['startTime']??'').toString();
    return '$date ${time.length>=5 ? time.substring(0,5) : time}'.trim();
  }
  String _address() {
    final r=_restaurant; if(r==null)return 'Address unavailable';
    return [r['addressLine1'],r['addressLine2'],r['city'],r['state'],r['postalCode'],r['country']]
      .where((e)=>e!=null && e.toString().trim().isNotEmpty).map((e)=>e.toString()).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    if(_loading) return const Scaffold(body:Center(child:CircularProgressIndicator()));
    if (_error != null || _reservation == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Reservation Status'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.receipt_long_rounded, size: 60, color: AppColors.goldDeep),
                const SizedBox(height: 16),
                const Text(
                  'Reservation Not Found',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'This reservation was not found or may be a takeaway order.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.takeawayOrderStatus),
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: const Text('Check Orders & Tracking'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to Bookings'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final r=_reservation!; final status=(r['status']??'').toString().toUpperCase();
    final ref=(r['bookingReference']??r['id']??'').toString();
    final restaurantName=(_restaurant?['restaurantName']??'Restaurant').toString();
    final cancelled=status.contains('CANCEL'); final completed=status=='COMPLETED';
    final cancellationAllowed = r['cancellationAllowed'] == true;
    final deadlineRaw = r['cancellationDeadline']?.toString();
    final deadline = deadlineRaw == null ? null : DateTime.tryParse(deadlineRaw);
    final canCancel = !cancelled && !completed && cancellationAllowed &&
        deadline != null && DateTime.now().toUtc().isBefore(deadline.toUtc());
    return Scaffold(
      appBar: AppBar(title:Column(children:[const Text('Reservation Status'),Text('Booking ID  ${_publicSix(ref)}',style:const TextStyle(fontSize:10,color:AppColors.goldDeep,fontWeight:FontWeight.w700))]),actions:[TextButton.icon(onPressed:()=>Navigator.pushNamed(context,AppRoutes.raiseIssueCategory),icon:const Icon(Icons.support_agent_rounded,size:18),label:const Text('Need Help?',style:TextStyle(fontSize:9)))]),
      body: ResponsiveBody(padding:const EdgeInsets.fromLTRB(16,0,16,0),child:ListView(padding:const EdgeInsets.only(bottom:24),children:[
        const SizedBox(height:12),
        SurfaceCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(restaurantName,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:6),Text(_dateTime()),const SizedBox(height:4),Text('Guests: ${r['guestCount'] ?? '-'}  •  Status: $status',style:const TextStyle(fontWeight:FontWeight.w700))])),
        const SizedBox(height:12),
        SurfaceCard(padding:const EdgeInsets.fromLTRB(14,12,14,6),child:Column(children:[
          _TimelineStep(icon:Icons.check_rounded,title:'Booking Created',subtitle:_dateTime(),state:'Completed',completed:true),
          _TimelineStep(icon:cancelled?Icons.cancel_outlined:(completed?Icons.room_service_outlined:Icons.schedule),title:cancelled?'Booking Cancelled':(completed?'Dining Completed':'Upcoming Reservation'),subtitle:cancelled?(r['cancellationReason']??'Cancelled').toString():_dateTime(),state:status,completed:cancelled||completed,active:!cancelled&&!completed,last:true),
        ])),
        const SizedBox(height:12),
        SurfaceCard(child:Row(children:[const Icon(Icons.location_on_outlined,color:AppColors.goldDeep),const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Restaurant Location',style:TextStyle(fontWeight:FontWeight.w800)),Text(_address(),style:const TextStyle(fontSize:10))]))])),
        const SizedBox(height:11),
        Row(children:[
          _StatusAction(icon:Icons.calendar_month_outlined,label:'Add to Calendar',onTap:()=>showBookEatMessage(context,'Booking added to calendar.')),
          _StatusAction(icon:Icons.edit_outlined,label:'Modify Booking',onTap:cancelled||completed?null:()=>Navigator.pushNamed(context,AppRoutes.bookingDateTime)),
          _StatusAction(icon:Icons.cancel_outlined,label:'Cancel Booking',onTap:canCancel?_cancel:null),
          _StatusAction(icon:Icons.share_outlined,label:'Share Booking',onTap:()=>showBookEatMessage(context,'Booking link copied.')),
        ]),
      ])),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex:1),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.state,
    this.completed = false,
    this.active = false,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String state;
  final bool completed;
  final bool active;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final color = completed || active ? AppColors.gold : Colors.grey;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 38,
            child: Column(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Icon(icon, color: Colors.white, size: 16),
                ),
                if (!last)
                  Expanded(
                      child: Container(
                          width: 2,
                          color: AppColors.gold.withValues(alpha: 0.45))),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 11),
              padding: active
                  ? const EdgeInsets.all(9)
                  : const EdgeInsets.symmetric(vertical: 3),
              decoration: active
                  ? BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(9),
                    )
                  : null,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(title,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        Text(subtitle,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  Text(
                    state,
                    style: TextStyle(
                      color: completed
                          ? AppColors.success
                          : active
                              ? AppColors.goldDeep
                              : Colors.grey,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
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
}

class _StatusAction extends StatelessWidget {
  const _StatusAction(
      {required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: SurfaceCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 12),
          child: Column(
            children: <Widget>[
              Icon(icon, color: AppColors.goldDeep, size: 22),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 8.5)),
            ],
          ),
        ),
      ),
    );
  }
}

class ReservationCheckInScreen extends StatelessWidget {
  const ReservationCheckInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          children: <Widget>[
            Text('Reservation Check-In'),
            Text('Show this code to the restaurant staff.',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w400)),
          ],
        ),
        actions: <Widget>[
          PopupMenuButton<String>(
            itemBuilder: (_) => const <PopupMenuEntry<String>>[
              PopupMenuItem(value: 'copy', child: Text('Copy booking ID')),
              PopupMenuItem(value: 'share', child: Text('Share booking')),
            ],
          ),
        ],
      ),
      body: ResponsiveBody(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            SurfaceCard(
              color: AppColors.success.withValues(alpha: 0.07),
              child: const Column(
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                        color: AppColors.success, shape: BoxShape.circle),
                    child: Padding(
                      padding: EdgeInsets.all(9),
                      child: Icon(Icons.check_rounded,
                          color: Colors.white, size: 28),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text("You're All Set!",
                      style:
                          TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                  Text("We can't wait to serve you.",
                      style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 13),
            const RestaurantBookingHeader(showTable: true),
            const SizedBox(height: 20),
            Text('Check-In Code',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            Text('Valid for today only.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 11),
            Center(
              child: SurfaceCard(
                padding: const EdgeInsets.all(14),
                child: QrImageView(
                  data: 'BOOKEAT|GF2105241330|21-05-2024|13:30|TABLE-6',
                  version: QrVersions.auto,
                  size: 190,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Colors.black,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.schedule, color: AppColors.goldDeep, size: 16),
                const SizedBox(width: 5),
                Text('Check-in available from 1:15 PM',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 15),
            SurfaceCard(
              color: AppColors.success.withValues(alpha: 0.07),
              onTap: () =>
                  showBookEatMessage(context, 'Opening arrival instructions.'),
              child: const Row(
                children: <Widget>[
                  Icon(Icons.verified_user_outlined, color: AppColors.success),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Arrive 10 mins early',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                        Text(
                            'Your table will be held for 15 mins after the booking time.',
                            style: TextStyle(fontSize: 9)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            const SizedBox(height: 11),
            Row(
              children: <Widget>[
                _StatusAction(
                  icon: Icons.near_me_outlined,
                  label: 'Get Directions',
                  onTap: () =>
                      showBookEatMessage(context, 'Opening directions.'),
                ),
                _StatusAction(
                  icon: Icons.phone_outlined,
                  label: 'Call Restaurant',
                  onTap: () =>
                      showBookEatMessage(context, 'Calling restaurant.'),
                ),
                _StatusAction(
                  icon: Icons.share_outlined,
                  label: 'Share Booking',
                  onTap: () =>
                      showBookEatMessage(context, 'Booking link copied.'),
                ),
                _StatusAction(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Add to Wallet',
                  onTap: () =>
                      showBookEatMessage(context, 'Pass added to wallet.'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SurfaceCard(
              color: AppColors.gold.withValues(alpha: 0.07),
              child: const Row(
                children: <Widget>[
                  Icon(Icons.support_agent_rounded,
                      color: AppColors.goldDeep, size: 30),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Need anything?',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                        Text('Chat with us or call the restaurant.',
                            style: TextStyle(fontSize: 9)),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: null,
                    child:
                        Text('Contact Support', style: TextStyle(fontSize: 9)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 1),
    );
  }
}

class _SmartWaitlistCard extends StatefulWidget {
  const _SmartWaitlistCard({
    this.tableName = 'Table 4',
    this.tableNumber = 4,
    this.restaurantName = '',
    this.queuePosition = 1,
    this.initialAutoBooked = false,
  });

  final String tableName;
  final int tableNumber;
  final String restaurantName;
  final int queuePosition;
  final bool initialAutoBooked;

  @override
  State<_SmartWaitlistCard> createState() => _SmartWaitlistCardState();
}

class _SmartWaitlistCardState extends State<_SmartWaitlistCard> {
  late bool _autoBooked;

  @override
  void initState() {
    super.initState();
    _autoBooked = widget.initialAutoBooked;
  }

  void _triggerAutoBookDialog(BuildContext context) {
    setState(() => _autoBooked = true);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${widget.tableName} Auto-Booked! 🎉',
                style: const TextStyle(
                  fontFamily: 'BookEatSans',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'A table was just freed up at ${widget.restaurantName}!\n\nYour waitlist request for ${widget.tableName} has been AUTOMATICALLY BOOKED and confirmed.',
          style: const TextStyle(fontFamily: 'BookEatSans', fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _autoBooked = false);
            },
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFD32F2F)),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              BookingDraftState.instance.updateTable(widget.tableNumber, seating: 'Indoor');
              Navigator.pushNamed(context, AppRoutes.preOrder);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('CONFIRM BOOKING'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      onTap: _autoBooked ? null : () => _triggerAutoBookDialog(context),
      color: _autoBooked
          ? const Color(0xFFE8F5E9)
          : AppColors.gold.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 16,
                backgroundColor: _autoBooked
                    ? const Color(0xFF2E7D32)
                    : AppColors.gold,
                child: Icon(
                  _autoBooked ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _autoBooked ? 'AUTO-BOOKED & CONFIRMED ✓' : 'SMART WAITLIST QUEUE',
                      style: TextStyle(
                        fontFamily: 'BookEatSans',
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        color: _autoBooked ? const Color(0xFF2E7D32) : AppColors.goldDeep,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _autoBooked
                          ? '${widget.tableName} at ${widget.restaurantName}'
                          : 'Position #${widget.queuePosition} in Queue (${widget.tableName})',
                      style: const TextStyle(
                        fontFamily: 'BookEatSans',
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: _autoBooked ? 'Confirmed' : 'Waiting',
                color: _autoBooked ? const Color(0xFF2E7D32) : AppColors.goldDeep,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _autoBooked
                ? '🎉 A table was just freed up! You have been automatically booked and your reservation is confirmed.'
                : 'Waiting for table completion or cancellation. When someone cancels or finishes dining, you will be automatically booked!',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11, height: 1.35),
          ),
          if (_autoBooked) ...[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() => _autoBooked = false);
                      showBookEatMessage(
                        context,
                        'Reset to waiting queue position #${widget.queuePosition}.',
                      );
                    },
                    icon: const Icon(Icons.cancel_outlined, size: 15),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFD32F2F)),
                      foregroundColor: const Color(0xFFD32F2F),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      BookingDraftState.instance.updateTable(widget.tableNumber, seating: 'Indoor');
                      Navigator.pushNamed(context, AppRoutes.preOrder);
                    },
                    icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Confirm Booking',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class WaitlistScreen extends StatelessWidget {
  const WaitlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Waitlist Queue'),
        actions: <Widget>[
          IconButton(
            onPressed: () => showBookEatMessage(context, 'Waitlist preferences & alerts.'),
            icon: const Icon(Icons.tune_rounded, color: AppColors.goldDeep),
          ),
        ],
      ),
      body: ResponsiveBody(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: const <Widget>[
            _SmartWaitlistCard(
              tableName: 'Table 4',
              tableNumber: 4,
              restaurantName: '',
              queuePosition: 1,
              initialAutoBooked: true,
            ),
            SizedBox(height: 12),
            _SmartWaitlistCard(
              tableName: 'Table 7',
              tableNumber: 7,
              restaurantName: '',
              queuePosition: 2,
            ),
            SizedBox(height: 16),
            SurfaceCard(
              child: Row(
                children: <Widget>[
                  Icon(Icons.auto_awesome_rounded, color: AppColors.goldDeep, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Instant Auto-Booking Active', style: TextStyle(fontWeight: FontWeight.w800)),
                        Text('You will be instantly booked as soon as a table becomes available.', style: TextStyle(fontSize: 10)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 1),
    );
  }
}
