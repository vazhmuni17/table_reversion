import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_config.dart';
import '../../../models/app_models.dart';
import '../../../core/owner_notification_service.dart';

class RestaurantOperationsSnapshot {
  const RestaurantOperationsSnapshot({
    required this.reservations,
    required this.foodOrders,
    required this.menuItems,
    required this.todayRevenue,
    required this.pendingPayments,
    required this.notificationCount,
    required this.schedule,
  });

  final List<Reservation> reservations;
  final List<FoodOrder> foodOrders;
  final List<MenuItemModel> menuItems;
  final int todayRevenue;
  final int pendingPayments;
  final int notificationCount;
  final List<String> schedule;
}

class LiveTableOption {
  const LiveTableOption({required this.id, required this.label, required this.capacity, required this.area});
  final String id;
  final String label;
  final int capacity;
  final String area;
}

abstract interface class RestaurantOperationsService {
  Future<RestaurantOperationsSnapshot> fetchSnapshot();
  Future<void> updateReservation(Reservation reservation);
  Future<void> setCustomerArrival(String reservationId, bool arrived, {bool isCorporate = false});
  Future<void> setReservationState(Reservation reservation, ReservationStatus status);
  Future<List<LiveTableOption>> fetchLiveTables();
  Future<void> editReservation(Reservation reservation, {required String tableId, required String startsAt, required int guests, required String specialRequest});
  Future<void> updateFoodOrder(FoodOrder order);
  Future<void> updateMenuItem(MenuItemModel item);
  Future<bool> createMenuItem(Map<String, dynamic> body);
  Future<bool> updateMenuItemFull(String itemId, Map<String, dynamic> body);
  Future<bool> updateMenuItemAvailability(String itemId, bool available, int version);
  Future<bool> deleteMenuItem(String itemId, int version);
  Future<String?> uploadMenuImage(Uint8List bytes, String filename);
  Future<void> registerNotificationHook(String referenceId, String event);
  void updateContext(String token, String restaurantId);
}

class MockRestaurantOperationsService implements RestaurantOperationsService {
  const MockRestaurantOperationsService();

  @override Future<String?> uploadMenuImage(Uint8List bytes, String filename) async => null;
  @override Future<RestaurantOperationsSnapshot> fetchSnapshot() async => const RestaurantOperationsSnapshot(reservations: <Reservation>[], foodOrders: <FoodOrder>[], menuItems: <MenuItemModel>[], todayRevenue: 0, pendingPayments: 0, notificationCount: 0, schedule: <String>[]);
  @override Future<void> updateReservation(Reservation reservation) async {}
  @override Future<void> setCustomerArrival(String reservationId, bool arrived, {bool isCorporate = false}) async {}
  @override Future<void> setReservationState(Reservation reservation, ReservationStatus status) async {}
  @override Future<List<LiveTableOption>> fetchLiveTables() async => const <LiveTableOption>[];
  @override Future<void> editReservation(Reservation reservation, {required String tableId, required String startsAt, required int guests, required String specialRequest}) async {}
  @override Future<void> updateFoodOrder(FoodOrder order) async {}
  @override Future<void> updateMenuItem(MenuItemModel item) async {}
  @override Future<bool> createMenuItem(Map<String, dynamic> body) async => true;
  @override Future<bool> updateMenuItemFull(String itemId, Map<String, dynamic> body) async => true;
  @override Future<bool> updateMenuItemAvailability(String itemId, bool available, int version) async => true;
  @override Future<bool> deleteMenuItem(String itemId, int version) async => true;
  @override Future<void> registerNotificationHook(String referenceId, String event) async {}
  @override void updateContext(String token, String restaurantId) {}
}

class HttpRestaurantOperationsService implements RestaurantOperationsService {
  String _mediaUrl(String value) {
    final v = value.trim();
    if (v.isEmpty) return v;
    final base = Uri.parse(_baseUrl);
    final origin = '${base.scheme}://${base.host}${base.hasPort ? ':${base.port}' : ''}';

    // Older media rows were created before forwarded HTTPS headers were
    // enabled on the VPS and can contain http://api.dinibee.tech:80 URLs.
    // Keep the media path, but always use the configured API origin so the
    // same item works on Android, iOS and production web without mixed-content
    // or clear-text HTTP failures.
    final apiPath = v.indexOf('/api/v1/');
    if (apiPath >= 0) return '$origin${v.substring(apiPath)}';
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    return v.startsWith('/') ? '$origin$v' : '$origin/$v';
  }


  HttpRestaurantOperationsService({
    String? baseUrl,
    Dio? dio,
  })  : _customBaseUrl = baseUrl,
        _dio = dio ?? Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
          ),
        );

  final String? _customBaseUrl;
  final Dio _dio;

  String get _baseUrl => (_customBaseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');

  String? _token;
  String? _restaurantId;

  void updateContext(String token, String restaurantId) {
    _token = token;
    _restaurantId = restaurantId;
  }

  @override
  Future<RestaurantOperationsSnapshot> fetchSnapshot() async {
    if (_token == null || _restaurantId == null) {
      return const RestaurantOperationsSnapshot(
        reservations: [],
        foodOrders: [],
        menuItems: [],
        todayRevenue: 0,
        pendingPayments: 0,
        notificationCount: 0,
        schedule: [],
      );
    }
    
    try {
      List<Reservation> reservations = [];
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_baseUrl/owner/restaurants/$_restaurantId/reservations',
          queryParameters: const {'page': 0, 'size': 100},
          options: Options(headers: {'Authorization': 'Bearer $_token'}),
        );
        
        final data = response.data;
        final content = data?['data']?['content'];

        // Reservation API stores tableId. Resolve it against the restaurant's
        // live table inventory so the owner sees the real table name/number.
        final tableNames = <String, String>{};
        try {
          final tablesRes = await _dio.get<Map<String, dynamic>>(
            '$_baseUrl/owner/restaurants/$_restaurantId/tables',
            queryParameters: const {'page': 0, 'size': 100},
            options: Options(headers: {'Authorization': 'Bearer $_token'}),
          );
          final rawData = tablesRes.data?['data'];
          final rawTables = rawData is Map ? rawData['content'] : rawData;
          if (rawTables is List) {
            for (final raw in rawTables.whereType<Map>()) {
              final t = Map<String, dynamic>.from(raw);
              final id = t['id']?.toString();
              if (id == null || id.isEmpty) continue;
              final number = (t['tableNumber'] ?? t['tableName'] ?? t['name'] ?? '').toString().trim();
              final area = (t['area'] ?? t['areaName'] ?? t['section'] ?? '').toString().trim();
              tableNames[id] = number.isEmpty
                  ? id
                  : (area.isEmpty ? number : '$number · $area');
            }
          }
        } catch (_) {
          // Reservation list must still load even if table inventory is unavailable.
        }
        
        if (content is List) {
          reservations = content.whereType<Map>().map((raw) {
            final e = Map<String, dynamic>.from(raw);
            final customerRaw = e['customer'];
            final customer = customerRaw is Map ? Map<String, dynamic>.from(customerRaw) : null;
            final customerId = e['customerId']?.toString() ?? '';
            final name = customer != null
                ? '${customer['firstName'] ?? ''} ${customer['lastName'] ?? ''}'.trim()
                : (e['customerName']?.toString().trim().isNotEmpty == true
                    ? e['customerName'].toString().trim()
                    : (customerId.isEmpty ? 'Customer' : 'Customer'));
            final phone = (customer?['phoneNumber'] ?? e['customerPhone'] ?? '').toString();
            final email = (customer?['email'] ?? e['customerEmail'] ?? '').toString();

            final startsAtRaw = e['startsAt']?.toString();
            final startsAt = startsAtRaw == null ? null : DateTime.tryParse(startsAtRaw)?.toLocal();
            final date = (e['reservationDate'] ?? e['date'] ??
                    (startsAt == null ? '' : startsAt.toIso8601String().split('T').first))
                .toString();
            final time = (e['reservationTime'] ?? e['startTime'] ?? e['time'] ??
                    (startsAt == null
                        ? ''
                        : '${startsAt.hour.toString().padLeft(2, '0')}:${startsAt.minute.toString().padLeft(2, '0')}'))
                .toString();
            final guests = (e['guestCount'] as num?)?.toInt() ??
                (e['partySize'] as num?)?.toInt() ?? 2;
            final parsedDate = DateTime.tryParse(date) ?? startsAt;
            final now = DateTime.now();
            final isToday = parsedDate != null &&
                parsedDate.year == now.year &&
                parsedDate.month == now.month &&
                parsedDate.day == now.day;

            final tableId = e['tableId']?.toString() ?? '';
            final directTable = (e['tableNumber'] ?? e['tableName'])?.toString();
            final table = (directTable != null && directTable.trim().isNotEmpty)
                ? directTable.trim()
                : (tableNames[tableId] ?? (tableId.isEmpty ? 'Not assigned' : tableId));

            final typeStr = (e['bookingType'] ?? e['reservationType'] ?? e['type'] ?? 'REGULAR')
                .toString()
                .trim()
                .toUpperCase();
            final bookingType = switch (typeStr) {
              'GROUP' || 'GROUP_BOOKING' => BookingType.group,
              'CORPORATE' || 'CORPORATE_BOOKING' => BookingType.corporate,
              _ => BookingType.regular,
            };

            final statusStr = (e['status'] as String? ?? 'CONFIRMED').toUpperCase();
            final status = switch (statusStr) {
              'PENDING' => ReservationStatus.pending,
              'ARRIVED' => ReservationStatus.arrived,
              'CHECKED_IN' || 'SEATED' || 'DINING' => ReservationStatus.dining,
              'COMPLETED' => ReservationStatus.completed,
              'CANCELLED' || 'REJECTED' => ReservationStatus.cancelled,
              'NO_SHOW' => ReservationStatus.noShow,
              _ => ReservationStatus.confirmed,
            };
            final paymentRaw = (e['paymentStatus'] ?? 'UNPAID').toString().toUpperCase();
            final paymentStatus = switch (paymentRaw) {
              'PAID' => BookingPaymentStatus.paid,
              'PARTIALLY_PAID' => BookingPaymentStatus.partiallyPaid,
              'REFUNDED' => BookingPaymentStatus.refunded,
              _ => BookingPaymentStatus.pending,
            };
            return Reservation(
              id: e['id']?.toString() ?? '',
              backendVersion: (e['version'] as num?)?.toInt() ?? 0,
              tableId: tableId,
              startsAt: (e['startsAt'] ?? '').toString(),
              name: name.isNotEmpty ? name : 'Customer',
              phone: phone,
              email: email,
              date: date,
              time: time,
              guests: guests,
              table: table,
              type: bookingType,
              status: status,
              paymentStatus: paymentStatus,
              arrivalStatus: status == ReservationStatus.arrived || status == ReservationStatus.dining || status == ReservationStatus.completed
                  ? ArrivalStatus.arrived
                  : ArrivalStatus.notArrived,
              specialRequest: (e['specialRequest'] ?? e['specialRequests'] ?? '').toString(),
              isToday: isToday,
            );
          }).toList();
        }

        // Fetch corporate negotiations so they appear in Reservations snapshot
        try {
          final corpResponse = await _dio.get<Map<String, dynamic>>(
            '$_baseUrl/owner/restaurants/$_restaurantId/corporate-negotiations',
            queryParameters: const {'page': 0, 'size': 100},
            options: Options(headers: {'Authorization': 'Bearer $_token'}),
          );
          final corpData = corpResponse.data?['data'];
          final corpContent = corpData is Map ? corpData['content'] : (corpData is List ? corpData : null);
          if (corpContent is List) {
            for (final raw in corpContent.whereType<Map>()) {
              final c = Map<String, dynamic>.from(raw);
              final id = c['id']?.toString() ?? '';
              final company = (c['companyName'] ?? '').toString().trim();
              final contact = (c['contactPerson'] ?? '').toString().trim();
              final name = company.isNotEmpty
                  ? (contact.isNotEmpty ? '$company ($contact)' : company)
                  : (contact.isNotEmpty ? contact : 'Corporate Guest');
              final phone = (c['contactPhone'] ?? '').toString().trim();
              final email = (c['contactEmail'] ?? '').toString().trim();
              final date = (c['eventDate'] ?? '').toString().trim();
              final time = (c['startTime'] ?? '').toString().trim();
              final guests = (c['guestCount'] as num?)?.toInt() ?? 20;

              final parsedDate = DateTime.tryParse(date);
              final now = DateTime.now();
              final isToday = parsedDate != null &&
                  parsedDate.year == now.year &&
                  parsedDate.month == now.month &&
                  parsedDate.day == now.day;

              final eventType = (c['eventType'] ?? 'CORPORATE')
                  .toString()
                  .replaceAll('_', ' ');

              final statusStr = (c['status'] as String? ?? 'REQUESTED').toUpperCase();
              final status = switch (statusStr) {
                'CONFIRMED' => ReservationStatus.confirmed,
                'SEATED' => ReservationStatus.dining,
                'COMPLETED' => ReservationStatus.completed,
                'REJECTED' || 'CANCELLED' => ReservationStatus.cancelled,
                _ => ReservationStatus.pending,
              };

              final advancePaid = (c['advancePaidAmount'] as num?)?.toDouble() ?? (c['depositAmountPaid'] as num?)?.toDouble() ?? 0.0;
              final paymentStatus = advancePaid > 0
                  ? BookingPaymentStatus.paid
                  : BookingPaymentStatus.pending;
              final budget = (c['estimatedBudget'] as num?)?.toInt() ?? 0;

              reservations.add(Reservation(
                id: id,
                backendVersion: 0,
                tableId: '',
                startsAt: '$date $time',
                name: name,
                phone: phone,
                email: email,
                date: date,
                time: time,
                guests: guests,
                table: eventType,
                type: BookingType.corporate,
                status: status,
                paymentStatus: paymentStatus,
                arrivalStatus: statusStr == 'SEATED' ? ArrivalStatus.arrived : ArrivalStatus.notArrived,
                specialRequest: (c['additionalRequirements'] ?? '').toString(),
                budget: budget,
                isToday: isToday,
              ));
            }
          }
        } catch (e) {
          debugPrint('Corporate booking snapshot load warning: $e');
        }
      } catch (_) {
        // Reservation failure (e.g. 403 or network error) must not prevent menu items from loading.
      }

      List<FoodOrder> foodOrders = [];
      try {
        final ordersRes = await _dio.get<Map<String, dynamic>>(
          '$_baseUrl/owner/restaurants/$_restaurantId/orders',
          options: Options(headers: {'Authorization': 'Bearer $_token'}),
        );
        final orderContent = ordersRes.data?['data']?['content'];
        if (orderContent is List) {
          foodOrders = orderContent.map((o) {
            final statusStr = (o['status'] as String? ?? 'PLACED').toUpperCase();
            final status = switch (statusStr) {
              'PLACED' => OrderStatus.newOrder,
              'ACCEPTED' => OrderStatus.accepted,
              'PREPARING' => OrderStatus.preparing,
              'READY' => OrderStatus.ready,
              'SERVED' => OrderStatus.served,
              'COMPLETED' => OrderStatus.completed,
              _ => OrderStatus.newOrder,
            };
            final itemsRaw = o['items'] as List? ?? [];
            final lines = itemsRaw.map((li) => OrderLineItem(
              name: li['itemName']?.toString() ?? 'Item',
              quantity: (li['quantity'] as num?)?.toInt() ?? 1,
              price: ((li['unitPrice'] ?? li['baseUnitPrice'] ?? 0) as num).toInt(),
              asset: _mediaUrl((li['imageUrl'] ?? '').toString()),
            )).toList();
            return FoodOrder(
              id: o['orderNumber'] ?? o['id']?.toString() ?? '',
              customer: (o['customerName'] ?? 'Customer').toString(),
              customerPhone: (o['customerPhone'] ?? '').toString(),
              bookingId: (o['reservationId'] ?? o['groupBookingId'] ?? o['corporateBookingId'] ?? '').toString(),
              time: o['createdAt']?.toString().substring(11, 16) ?? '12:00',
              table: 'T1',
              guests: 2,
              itemCount: lines.isNotEmpty ? lines.length : 1,
              total: ((o['total'] ?? 0) as num).toInt(),
              status: status,
              items: lines,
            );
          }).toList();
        }
      } catch (_) {}

      // Derive reservation order count and current bill strictly from live backend orders.
      // Never use demo counts/amounts on the Reservations screen.
      if (reservations.isNotEmpty) {
        reservations = reservations.map((r) {
          final linked = foodOrders.where((o) => o.bookingId == r.id).toList();
          final bill = linked.fold<int>(0, (sum, o) => sum + o.total);
          return r.copyWith(
            ordersSubmitted: linked.length,
            paymentAmount: bill,
            preOrderItems: linked.expand((o) => o.items).toList(),
            foodSubtotal: bill,
            taxAmount: 0,
            otherCharges: 0,
            discountAmount: 0,
            loyaltyDiscount: 0,
          );
        }).toList();
      }

      List<MenuItemModel> menuItems = [];
      try {
        final menuRes = await _dio.get<Map<String, dynamic>>(
          '$_baseUrl/owner/restaurants/$_restaurantId/menu/items',
          options: Options(headers: {'Authorization': 'Bearer $_token'}),
        );
        final menuContent = menuRes.data?['data']?['content'];
        if (menuContent is List) {
          menuItems = menuContent.map((m) {
            final isAvail = m['available'] == true;
            final name = (m['name'] ?? '').toString();
            final nameLower = name.toLowerCase();
            String defaultAsset = 'assets/images/restaurant.png';
            if (nameLower.contains('biryani')) {
              defaultAsset = 'assets/images/veg_biryani.png';
            } else if (nameLower.contains('chicken')) {
              defaultAsset = 'assets/images/butter_chicken.png';
            } else if (nameLower.contains('paneer') || nameLower.contains('tikka')) {
              defaultAsset = 'assets/images/paneer_tikka.png';
            } else if (nameLower.contains('soup')) {
              defaultAsset = 'assets/images/tomato_soup.png';
            } else if (nameLower.contains('cake') || nameLower.contains('pastry') || nameLower.contains('dessert')) {
              defaultAsset = 'assets/images/chocolate_cake.png';
            } else if (nameLower.contains('soda') || nameLower.contains('juice') || nameLower.contains('drink') || nameLower.contains('lime')) {
              defaultAsset = 'assets/images/lime_soda.png';
            } else if (nameLower.contains('bread') || nameLower.contains('roti') || nameLower.contains('naan')) {
              defaultAsset = 'assets/images/breads.png';
            } else if (nameLower.contains('thali') || nameLower.contains('combo')) {
              defaultAsset = 'assets/images/combo_offer.png';
            }
            return MenuItemModel(
              id: m['id']?.toString(),
              version: (m['version'] as num?)?.toInt() ?? 0,
              name: name,
              categoryId: m['categoryId']?.toString(),
              category: m['categoryName'] ?? 'Main Course',
              description: m['description'] ?? '',
              price: ((m['sellingPrice'] ?? m['basePrice'] ?? 0) as num).toInt(),
              discountPrice: (m['discountPrice'] as num?)?.toInt(),
              asset: defaultAsset,
              imageUrl: _mediaUrl((m['imageUrl'] ?? '').toString()),
              availability: isAvail ? MenuAvailability.available : MenuAvailability.unavailable,
              foodType: m['foodType'] ?? 'VEG',
              spiceLevel: m['spiceLevel'] ?? 'MEDIUM',
              preparationTimeMinutes: (m['preparationTimeMinutes'] as num?)?.toInt() ?? 15,
            );
          }).toList();
        }
      } catch (_) {}

      return RestaurantOperationsSnapshot(
        reservations: reservations,
        foodOrders: foodOrders,
        menuItems: menuItems,
        todayRevenue: 0,
        pendingPayments: 0,
        notificationCount: OwnerNotificationService.instance.unreadCount.value,
        schedule: const [],
      );
    } catch (_) {
      return RestaurantOperationsSnapshot(
        reservations: const [],
        foodOrders: const [],
        menuItems: const [],
        todayRevenue: 0,
        pendingPayments: 0,
        notificationCount: OwnerNotificationService.instance.unreadCount.value,
        schedule: const [],
      );
    }
  }

  @override
  Future<void> setCustomerArrival(String reservationId, bool arrived, {bool isCorporate = false}) async {
    if (_token == null || _restaurantId == null) return;
    final headers = Options(headers: {'Authorization': 'Bearer $_token'});
    if (isCorporate) {
      await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/corporate-negotiations/$reservationId/status',
        data: {'status': arrived ? 'SEATED' : 'CONFIRMED'},
        options: headers,
      );
      return;
    }
    try {
      await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/reservations/$reservationId/${arrived ? 'arrived' : 'not-arrived'}',
        options: headers,
      );
    } catch (_) {
      // Fallback: If not a regular reservation or failed, attempt corporate status update
      try {
        await _dio.put<dynamic>(
          '$_baseUrl/owner/restaurants/$_restaurantId/corporate-negotiations/$reservationId/status',
          data: {'status': arrived ? 'SEATED' : 'CONFIRMED'},
          options: headers,
        );
      } catch (err) {
        debugPrint('Failed to set customer arrival: $err');
        rethrow;
      }
    }
  }

  @override
  Future<void> setReservationState(Reservation reservation, ReservationStatus status) async {
    if (_token == null || _restaurantId == null) return;
    final headers = Options(headers: {'Authorization': 'Bearer $_token'});

    if (reservation.type == BookingType.corporate) {
      final corpStatus = switch (status) {
        ReservationStatus.completed => 'COMPLETED',
        ReservationStatus.dining => 'SEATED',
        ReservationStatus.confirmed => 'CONFIRMED',
        ReservationStatus.cancelled || ReservationStatus.noShow => 'CANCELLED',
        _ => 'CONFIRMED',
      };
      await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/corporate-negotiations/${reservation.id}/status',
        data: {'status': corpStatus},
        options: headers,
      );
      return;
    }

    if (status == ReservationStatus.arrived) {
      await _dio.put<dynamic>('$_baseUrl/owner/restaurants/$_restaurantId/reservations/${reservation.id}/arrived', options: headers);
      return;
    }
    final action = switch (status) {
      ReservationStatus.confirmed => 'confirm',
      ReservationStatus.dining => 'dining',
      ReservationStatus.completed => 'complete',
      ReservationStatus.cancelled => 'reject',
      ReservationStatus.noShow => 'no-show',
      _ => '',
    };
    if (action.isEmpty) return;

    // Fetch the freshest database version to prevent 409 CONFLICT from background hooks or pre-orders
    int versionToUse = reservation.backendVersion;
    try {
      final getRes = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/owner/restaurants/$_restaurantId/reservations/${reservation.id}',
        options: headers,
      );
      final rawVer = getRes.data?['data']?['version'];
      if (rawVer is num) {
        versionToUse = rawVer.toInt();
      }
    } catch (_) {}

    try {
      await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/reservations/${reservation.id}/$action',
        data: {'version': versionToUse, 'reason': 'Updated by restaurant'},
        options: headers,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        try {
          final retryGet = await _dio.get<Map<String, dynamic>>(
            '$_baseUrl/owner/restaurants/$_restaurantId/reservations/${reservation.id}',
            options: headers,
          );
          final retryVer = (retryGet.data?['data']?['version'] as num?)?.toInt();
          if (retryVer != null) {
            await _dio.put<dynamic>(
              '$_baseUrl/owner/restaurants/$_restaurantId/reservations/${reservation.id}/$action',
              data: {'version': retryVer, 'reason': 'Updated by restaurant'},
              options: headers,
            );
            return;
          }
        } catch (_) {}
      }
      rethrow;
    }
  }

  @override
  Future<List<LiveTableOption>> fetchLiveTables() async {
    if (_token == null || _restaurantId == null) return const <LiveTableOption>[];
    final response = await _dio.get<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants/$_restaurantId/tables',
      queryParameters: const {'page': 0, 'size': 100},
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
    );
    final data = response.data?['data'];
    final raw = data is Map ? data['content'] : data;
    if (raw is! List) return const <LiveTableOption>[];
    return raw.whereType<Map>().map((value) {
      final m = Map<String, dynamic>.from(value);
      final active = m['active'] != false;
      final status = (m['status'] ?? 'AVAILABLE').toString().toUpperCase();
      if (!active || status == 'DISABLED') return null;
      final number = (m['tableNumber'] ?? m['tableName'] ?? '').toString();
      final area = (m['area'] ?? m['areaName'] ?? m['section'] ?? '').toString();
      final capacity = (m['capacity'] as num?)?.toInt() ?? 0;
      final label = '${number.isEmpty ? 'Table' : number}${capacity > 0 ? ' · $capacity seats' : ''}${area.isNotEmpty ? ' · $area' : ''}';
      return LiveTableOption(id: m['id']?.toString() ?? '', label: label, capacity: capacity, area: area);
    }).whereType<LiveTableOption>().where((e) => e.id.isNotEmpty).toList();
  }

  @override
  Future<void> editReservation(Reservation reservation, {required String tableId, required String startsAt, required int guests, required String specialRequest}) async {
    if (_token == null || _restaurantId == null) return;
    await _dio.put<dynamic>(
      '$_baseUrl/owner/restaurants/$_restaurantId/reservations/${reservation.id}',
      data: {
        'version': reservation.backendVersion,
        'tableId': tableId,
        'startsAt': startsAt,
        'guestCount': guests,
        'specialRequest': specialRequest.trim().isEmpty ? null : specialRequest.trim(),
      },
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
    );
  }

  @override
  Future<void> updateReservation(Reservation reservation) async {
    await setReservationState(reservation, reservation.status);
  }

  @override
  Future<void> updateFoodOrder(FoodOrder order) async {
    if (_token == null || _restaurantId == null) return;
    try {
      final action = switch (order.status) {
        OrderStatus.accepted => 'accept',
        OrderStatus.preparing => 'prepare',
        OrderStatus.ready => 'ready',
        OrderStatus.served => 'serve',
        OrderStatus.completed => 'complete',
        _ => 'accept',
      };
      await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/orders/${order.id}/$action',
        data: {'version': 0, 'reason': 'Updated by kitchen'},
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
    } catch (_) {}
  }

  @override
  Future<void> updateMenuItem(MenuItemModel item) async {
    if (item.id != null) {
      await updateMenuItemAvailability(
        item.id!,
        item.availability == MenuAvailability.available,
        item.version,
      );
    }
  }

  Future<int> _currentRestaurantVersion() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants/$_restaurantId',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
    );
    return (response.data?['data']?['version'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<bool> createMenuItem(Map<String, dynamic> body) async {
    if (_token == null || _restaurantId == null) return false;
    try {
      final version = await _currentRestaurantVersion();
      final payload = Map<String, dynamic>.from(body)..['restaurantVersion'] = version;
      await _dio.post<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/menu/items',
        data: payload,
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> updateMenuItemFull(String itemId, Map<String, dynamic> body) async {
    if (_token == null || _restaurantId == null) return false;
    try {
      final version = await _currentRestaurantVersion();
      final payload = Map<String, dynamic>.from(body)..['restaurantVersion'] = version;
      await _dio.put<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/menu/items/$itemId',
        data: payload,
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> updateMenuItemAvailability(String itemId, bool available, int version) async {
    if (_token == null || _restaurantId == null) return false;
    try {
      final restaurantVersion = await _currentRestaurantVersion();
      await _dio.patch<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/menu/items/$itemId/availability',
        data: {'restaurantVersion': restaurantVersion, 'available': available},
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteMenuItem(String itemId, int version) async {
    if (_token == null || _restaurantId == null) return false;
    try {
      final restaurantVersion = await _currentRestaurantVersion();
      await _dio.delete<dynamic>(
        '$_baseUrl/owner/restaurants/$_restaurantId/menu/items/$itemId',
        queryParameters: {'restaurantVersion': restaurantVersion},
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> uploadMenuImage(Uint8List bytes, String filename) async {
    if (_token == null || _restaurantId == null) return null;
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final res = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl/owner/restaurants/$_restaurantId/menu/images',
        data: formData,
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      final data = res.data?['data'];
      if (data is Map && data['imageUrl'] != null) {
        return data['imageUrl'].toString();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> registerNotificationHook(
    String referenceId,
    String event,
  ) async {
  }
}
