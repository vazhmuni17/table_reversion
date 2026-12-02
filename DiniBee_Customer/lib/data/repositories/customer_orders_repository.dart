import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import 'discovery_repository.dart';
import 'takeaway_repository.dart';

class TrackedCustomerOrder {
  const TrackedCustomerOrder({
    required this.id,
    required this.orderNumber,
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantImage,
    required this.type,
    required this.status,
    required this.itemCount,
    required this.totalAmount,
    required this.paymentStatus,
    required this.timeLabel,
    required this.sortTime,
    this.diniTicketId = '',
    this.ticketNumber = '',
  });

  final String id;
  final String orderNumber;
  final String restaurantId;
  final String restaurantName;
  final String restaurantImage;
  final String type; // TAKEAWAY / DINITICKET
  final String status;
  final int itemCount;
  final double totalAmount;
  final String paymentStatus;
  final String timeLabel;
  final DateTime sortTime;
  final String diniTicketId;
  final String ticketNumber;

  bool get isDiniTicket => type == 'DINITICKET';
  bool get isTakeaway => type == 'TAKEAWAY';
}

class CustomerOrdersRepository {
  final Dio _dio = ApiClient().dio;
  final DiscoveryRepository _discovery = DiscoveryRepository();

  Future<List<TrackedCustomerOrder>> listAll() async {
    final result = <TrackedCustomerOrder>[];
    final restaurantNames = <String, String>{};

    Future<String> restaurantName(String restaurantId, [String fallback = '']) async {
      if (fallback.trim().isNotEmpty) {
        restaurantNames[restaurantId] = fallback.trim();
        return fallback.trim();
      }
      if (restaurantNames.containsKey(restaurantId)) return restaurantNames[restaurantId]!;
      if (restaurantId.isEmpty) return 'Restaurant';
      final restaurant = await _discovery.getRestaurant(restaurantId);
      final value = restaurant?.name.trim().isNotEmpty == true ? restaurant!.name.trim() : 'Restaurant';
      restaurantNames[restaurantId] = value;
      return value;
    }

    final restaurantImages = <String, String>{};
    Future<String> restaurantImage(String restaurantId) async {
      if (restaurantId.isEmpty) return '';
      if (restaurantImages.containsKey(restaurantId)) return restaurantImages[restaurantId]!;
      try {
        final restaurant = await _discovery.getRestaurant(restaurantId);
        final value = restaurant == null
            ? ''
            : (restaurant.logoImage.trim().isNotEmpty
                ? restaurant.logoImage.trim()
                : (restaurant.image.trim().isNotEmpty
                    ? restaurant.image.trim()
                    : restaurant.coverImage.trim()));
        restaurantImages[restaurantId] = value;
        if (restaurant != null && restaurant.name.trim().isNotEmpty) {
          restaurantNames.putIfAbsent(restaurantId, () => restaurant.name.trim());
        }
        return value;
      } catch (_) {
        restaurantImages[restaurantId] = '';
        return '';
      }
    }

    // Takeaway orders already paginate across every backend page.
    try {
      final takeaways = await TakeawayRepository().listTakeaways();
      for (final order in takeaways) {
        final name = await restaurantName(order.restaurantId, order.restaurantName);
        result.add(TrackedCustomerOrder(
          id: order.id,
          orderNumber: order.orderNumber.isEmpty ? order.id : order.orderNumber,
          restaurantId: order.restaurantId,
          restaurantName: name,
          restaurantImage: await restaurantImage(order.restaurantId),
          type: 'TAKEAWAY',
          status: order.status.toUpperCase() == 'COLLECTED' ? 'COMPLETED' : order.status,
          itemCount: order.itemCount,
          totalAmount: order.totalAmount,
          paymentStatus: order.paymentStatus,
          timeLabel: order.pickupTime,
          sortTime: DateTime.tryParse(order.pickupTime)?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0),
        ));
      }
    } catch (e) {
      debugPrint('Unable to load takeaway orders: $e');
    }

    // DiniTicket tracking is backed by persisted DiniTickets first. A token is
    // a real customer order even when it has no food preorder, so do not hide
    // the token merely because there is no food_orders row.
    final ticketsById = <String, Map<String, dynamic>>{};
    var ticketPage = 0;
    const pageSize = 100;
    try {
      while (ticketPage < 1000) {
        final response = await _dio.get('/customer/dinitickets/all', queryParameters: {'page': ticketPage, 'size': pageSize});
        final data = response.data is Map ? response.data['data'] : null;
        final content = data is Map ? data['content'] : null;
        if (content is! List || content.isEmpty) break;
        for (final raw in content) {
          if (raw is! Map) continue;
          final id = raw['id']?.toString() ?? '';
          if (id.isNotEmpty) ticketsById[id] = Map<String, dynamic>.from(raw);
        }
        final last = data['last'] == true;
        final totalPages = data['totalPages'] is num ? (data['totalPages'] as num).toInt() : 0;
        if (last || (totalPages > 0 && ticketPage + 1 >= totalPages) || content.length < pageSize) break;
        ticketPage++;
      }
    } catch (e) {
      // Backward-compatible fallback while the backend is being restarted.
      // This still uses real persisted active tickets; no mock rows are added.
      try {
        final response = await _dio.get('/customer/dinitickets/current');
        final data = response.data is Map ? response.data['data'] : null;
        if (data is List) {
          for (final raw in data) {
            if (raw is! Map) continue;
            final id = raw['id']?.toString() ?? '';
            if (id.isNotEmpty) ticketsById[id] = Map<String, dynamic>.from(raw);
          }
        }
      } catch (_) {}
      debugPrint('Unable to load full DiniTicket history: $e');
    }

    // v36: always merge the live/current endpoint into history. This makes a
    // just-generated token visible in Orders immediately, even before the
    // paged history read or an optional food-order row catches up.
    try {
      final response = await _dio.get('/customer/dinitickets/current');
      final data = response.data is Map ? response.data['data'] : null;
      if (data is List) {
        for (final raw in data) {
          if (raw is! Map) continue;
          final id = raw['id']?.toString() ?? '';
          if (id.isNotEmpty) ticketsById[id] = Map<String, dynamic>.from(raw);
        }
      }
    } catch (e) {
      debugPrint('Unable to merge current DiniTickets: $e');
    }

    String ticketTrackingStatus(String ticketStatus) {
      switch (ticketStatus.toUpperCase()) {
        case 'CALLED':
        case 'ARRIVED':
          return 'READY';
        case 'SEATED':
        case 'HANDED_OVER':
          return 'SERVED';
        case 'COMPLETED':
          return 'COMPLETED';
        case 'CANCELLED':
        case 'EXPIRED':
        case 'NO_SHOW':
          return 'CANCELLED';
        case 'WAITING':
        default:
          return 'PLACED';
      }
    }

    final linkedTicketIds = <String>{};

    // Food preorders enrich the persisted token with item/amount/kitchen state.
    // Load every page so DiniTicket order 101+ remains visible.
    var page = 0;
    while (page < 1000) {
      try {
        final response = await _dio.get('/customer/orders', queryParameters: {'page': page, 'size': pageSize});
        final data = response.data is Map ? response.data['data'] : null;
        final content = data is Map ? data['content'] : null;
        if (content is! List || content.isEmpty) break;

        for (final raw in content) {
          if (raw is! Map) continue;
          final orderType = raw['orderType']?.toString().toUpperCase() ?? '';
          if (orderType != 'DINITICKET_PREORDER') continue;
          final restaurantId = raw['restaurantId']?.toString() ?? '';
          final ticketId = raw['diniTicketId']?.toString() ?? '';
          if (ticketId.isEmpty) continue;
          linkedTicketIds.add(ticketId);

          final ticket = ticketsById[ticketId];
          final ticketNumber = ticket?['ticketNumber']?.toString() ?? '';
          final ticketStatus = (ticket?['status']?.toString() ?? '').toUpperCase();
          final foodStatus = (raw['status']?.toString() ?? '').toUpperCase();

          var effectiveStatus = foodStatus.isEmpty ? ticketTrackingStatus(ticketStatus) : foodStatus;
          if (ticketStatus == 'COMPLETED') {
            effectiveStatus = 'COMPLETED';
          } else if (ticketStatus == 'CANCELLED' || ticketStatus == 'EXPIRED' || ticketStatus == 'NO_SHOW') {
            // The queue ticket is the source of truth for terminal cancellation.
            // Never hide a cancelled/no-show DiniTicket just because its linked
            // food order was previously marked complete or paid.
            effectiveStatus = 'CANCELLED';
          } else if ((foodStatus.isEmpty || foodStatus == 'PLACED') && ticketStatus.isNotEmpty) {
            // Queue progress is useful even before the kitchen changes the food order.
            effectiveStatus = ticketTrackingStatus(ticketStatus);
          }

          final name = await restaurantName(restaurantId);
          final items = raw['items'] is List ? raw['items'] as List : const [];
          final total = raw['total'];
          final createdAt = raw['createdAt']?.toString() ?? ticket?['issuedAt']?.toString() ?? '';
          result.add(TrackedCustomerOrder(
            id: raw['id']?.toString() ?? ticketId,
            orderNumber: raw['orderNumber']?.toString() ?? ticketNumber,
            restaurantId: restaurantId,
            restaurantName: name,
            restaurantImage: await restaurantImage(restaurantId),
            type: 'DINITICKET',
            status: effectiveStatus,
            itemCount: items.fold<int>(0, (sum, item) => sum + (item is Map && item['quantity'] is num ? (item['quantity'] as num).toInt() : 1)),
            totalAmount: total is num ? total.toDouble() : double.tryParse(total?.toString() ?? '') ?? 0,
            paymentStatus: 'DINITICKET',
            timeLabel: createdAt,
            sortTime: DateTime.tryParse(createdAt)?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0),
            diniTicketId: ticketId,
            ticketNumber: ticketNumber,
          ));
        }

        final last = data['last'] == true;
        final totalPages = data['totalPages'] is num ? (data['totalPages'] as num).toInt() : 0;
        if (last || (totalPages > 0 && page + 1 >= totalPages) || content.length < pageSize) break;
        page++;
      } catch (e) {
        debugPrint('Unable to load DiniTicket food orders: $e');
        break;
      }
    }

    // A DiniTicket can exist without a food preorder. Show that real token in
    // Orders & Tracking instead of incorrectly reporting "No DiniTicket orders".
    for (final entry in ticketsById.entries) {
      if (linkedTicketIds.contains(entry.key)) continue;
      final ticket = entry.value;
      final restaurantId = ticket['restaurantId']?.toString() ?? '';
      final ticketNumber = ticket['ticketNumber']?.toString() ?? '';
      final issuedAt = ticket['issuedAt']?.toString() ?? '';
      final name = await restaurantName(restaurantId);
      result.add(TrackedCustomerOrder(
        id: entry.key,
        orderNumber: ticketNumber.isEmpty ? entry.key : ticketNumber,
        restaurantId: restaurantId,
        restaurantName: name,
        restaurantImage: await restaurantImage(restaurantId),
        type: 'DINITICKET',
        status: ticketTrackingStatus(ticket['status']?.toString() ?? ''),
        itemCount: 0,
        totalAmount: 0,
        paymentStatus: 'DINITICKET',
        timeLabel: issuedAt,
        sortTime: DateTime.tryParse(issuedAt)?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0),
        diniTicketId: entry.key,
        ticketNumber: ticketNumber,
      ));
    }

    result.sort((a, b) => b.sortTime.compareTo(a.sortTime));
    return result;
  }
}
