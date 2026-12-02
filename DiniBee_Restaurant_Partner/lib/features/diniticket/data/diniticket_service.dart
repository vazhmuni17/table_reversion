import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/network/api_config.dart';
import '../../../models/app_models.dart';
import '../models/diniticket_models.dart';

abstract interface class DiniTicketService {
  void updateContext(String token, String restaurantId);
  Future<DiniTicketSnapshot> fetchSnapshot();
  Future<void> updateOrder(DiniTicketOrder order);
  Future<void> handover(DiniTicketOrder order);
  Future<void> complete(DiniTicketOrder order);
  Future<void> updateMenuEntry(DiniTicketMenuEntry entry);
  Future<void> saveSettings(DiniTicketSettings settings);
  Future<void> setLive(bool isLive);
  Future<void> registerNotificationHook(String orderId, String event);
  Future<List<DiniTicketSessionFood>> fetchSessionMenu();
  Future<List<DiniTicketSessionFood>> saveSessionMenu(List<DiniTicketSessionFood> foods);
  Future<String> uploadSessionFoodImage(Uint8List bytes, String filename);
}

class MockDiniTicketService implements DiniTicketService {
  @override
  void updateContext(String token, String restaurantId) {}

  @override
  Future<DiniTicketSnapshot> fetchSnapshot() async {
    return const DiniTicketSnapshot(
      currentToken: 0,
      waitingCount: 0,
      preparingCount: 0,
      readyCount: 0,
      completedTodayCount: 0,
      settings: DiniTicketSettings(
        enabled: true,
        preBookOpening: '08:00 AM',
        preBookClosing: '08:00 PM',
        serviceStart: '10:00 AM',
        serviceEnd: '10:30 PM',
        availableDays: {1, 2, 3, 4, 5, 6, 7},
        maxPreBookings: 60,
        maxActiveTokens: 30,
        averagePreparationMinutes: 20,
        automaticAcceptance: true,
      ),
      menu: <DiniTicketMenuEntry>[],
      orders: <DiniTicketOrder>[],
    );
  }

  @override
  Future<void> saveSettings(DiniTicketSettings settings) async {}

  @override
  Future<void> registerNotificationHook(String orderId, String event) async {}

  @override
  Future<void> setLive(bool isLive) async {}

  @override
  Future<void> updateMenuEntry(DiniTicketMenuEntry entry) async {}

  @override
  Future<void> updateOrder(DiniTicketOrder order) async {}

  @override
  Future<void> handover(DiniTicketOrder order) async {}

  @override
  Future<void> complete(DiniTicketOrder order) async {}

  @override
  Future<List<DiniTicketSessionFood>> fetchSessionMenu() async => const [];

  @override
  Future<List<DiniTicketSessionFood>> saveSessionMenu(List<DiniTicketSessionFood> foods) async => foods;

  @override
  Future<String> uploadSessionFoodImage(Uint8List bytes, String filename) async => '';
}

class HttpDiniTicketService implements DiniTicketService {
  HttpDiniTicketService({
    Dio? dio,
    String? baseUrl,
    DiniTicketService? fallbackService,
  })  : _dio = dio ?? Dio(),
        _customBaseUrl = baseUrl,
        _fallback = fallbackService ?? MockDiniTicketService();

  final Dio _dio;
  final String? _customBaseUrl;
  final DiniTicketService _fallback;

  String? _token;
  String? _restaurantId;

  Dio get dio => _dio;
  String get baseUrl => (_customBaseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');
  String get _baseUrl => baseUrl;

  @override
  void updateContext(String token, String restaurantId) {
    _token = token;
    _restaurantId = restaurantId;
  }

  /// Load all backend pages. The REST API caps each page at 100 rows;
  /// DiniTicket history/queue must continue past token/order 100.
  Future<List<Map<String, dynamic>>> _fetchAllPageContent(String path) async {
    final rows = <Map<String, dynamic>>[];
    var page = 0;
    const size = 100;
    while (page < 1000) {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$path',
        queryParameters: {'page': page, 'size': size},
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      final data = response.data?['data'];
      final content = data is Map ? data['content'] : null;
      if (content is! List || content.isEmpty) break;
      for (final value in content) {
        if (value is Map) rows.add(Map<String, dynamic>.from(value));
      }
      final last = data is Map && data['last'] == true;
      final totalPages = data is Map ? ((data['totalPages'] as num?)?.toInt() ?? 0) : 0;
      if (last || (totalPages > 0 && page + 1 >= totalPages) || content.length < size) break;
      page++;
    }
    return rows;
  }

  Future<List<Map<String, dynamic>>> _fetchAllPublicMenu() async {
    final rows = <Map<String, dynamic>>[];
    var page = 0;
    const size = 100;
    while (page < 1000) {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/restaurants/$_restaurantId/menu',
        queryParameters: {
          'serviceType': 'DINITICKET',
          'page': page,
          'size': size,
        },
      );
      final data = response.data?['data'];
      final content = data is Map ? data['content'] : null;
      if (content is! List || content.isEmpty) break;
      for (final value in content) {
        if (value is Map) rows.add(Map<String, dynamic>.from(value));
      }
      final last = data is Map && data['last'] == true;
      final totalPages = data is Map ? ((data['totalPages'] as num?)?.toInt() ?? 0) : 0;
      if (last || (totalPages > 0 && page + 1 >= totalPages) || content.length < size) break;
      page++;
    }
    return rows;
  }

  @override
  Future<DiniTicketSnapshot> fetchSnapshot() async {
    if (_token != null && _restaurantId != null) {
      try {
        List<Map<String, dynamic>> content = <Map<String, dynamic>>[];
        try {
          content = await _fetchAllPageContent(
            '/owner/restaurants/$_restaurantId/dinitickets',
          );
        } on DioException catch (e) {
          // A ticket-list conflict must not blank the whole DiniTicket module.
          // Older backends could return 409 while trying to auto-expire a
          // committed ticket during GET. Continue loading live queue, menu and
          // settings; after the backend read-only fix is deployed this branch
          // becomes only a compatibility fallback.
          if (e.response?.statusCode != 409) rethrow;
        }

        // v33: the backend owns the definition of the live/current token.
        // Do not let a refresh, logout/login, page order, or local filtering
        // make Restaurant Partner disagree with the customer's persisted token.
        Map<String, dynamic>? liveQueueSummary;
        try {
          final liveResponse = await _dio.get<Map<String, dynamic>>(
            '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/live',
            options: Options(headers: {'Authorization': 'Bearer $_token'}),
          );
          final rawLive = liveResponse.data?['data'];
          if (rawLive is Map) {
            liveQueueSummary = Map<String, dynamic>.from(rawLive);
          }
        } catch (_) {
          // Compatibility with an older backend: the existing persisted ticket
          // list below still derives a best-effort current token.
        }

        List<DiniTicketOrder> liveOrders = [];
        int waiting = 0;
        int preparing = 0;
        int ready = 0;
        int completedToday = 0;
        int activeToken = 0;

        // Load restaurant food orders once and attach DiniTicket pre-orders to
        // their queue ticket. The ticket API intentionally contains queue state
        // only; the order API is the source of truth for food/items/amount.
        final Map<String, Map<String, dynamic>> preordersByTicket = {};
        try {
          final orderContent = await _fetchAllPageContent(
            '/owner/restaurants/$_restaurantId/orders',
          );
          for (final value in orderContent) {
            if (value['diniTicketId'] != null) {
              preordersByTicket[value['diniTicketId'].toString()] = value;
            }
          }
        } catch (_) {
          // Queue data remains usable even when the owner lacks ORDER_MANAGE.
        }

        {
          for (final raw in content) {
            final id = raw['id']?.toString() ?? '';
            final ticketNumber = raw['ticketNumber']?.toString() ?? '';
            final rawToken = int.tryParse(ticketNumber.replaceAll(RegExp(r'[^0-9]'), '')) ??
                ((raw['queuePosition'] as num?)?.toInt() ?? 1);
            final statusStr = (raw['status'] as String? ?? 'WAITING').toUpperCase();

            DiniTicketOrderStatus status;
            DiniTicketCustomerStatus customerStatus;
            final preorder = preordersByTicket[id];
            final foodStatus = (preorder?['status']?.toString() ?? '').toUpperCase();

            // Ticket queue state and food preparation state are independent.
            // While the ticket waits, show the live kitchen state. Once called,
            // the queue/handover state takes priority.
            switch (statusStr) {
              case 'CALLED':
                status = DiniTicketOrderStatus.called;
                customerStatus = DiniTicketCustomerStatus.onTheWay;
                ready++;
                if (activeToken == 0 || rawToken < activeToken) activeToken = rawToken;
                break;
              case 'ARRIVED':
                status = DiniTicketOrderStatus.called;
                customerStatus = DiniTicketCustomerStatus.arrived;
                ready++;
                if (activeToken == 0 || rawToken < activeToken) activeToken = rawToken;
                break;
              case 'SEATED':
                // Backend SEATED is the persisted DiniTicket HANDED_OVER stage.
                status = DiniTicketOrderStatus.collected;
                customerStatus = DiniTicketCustomerStatus.arrived;
                break;
              case 'COMPLETED':
                status = DiniTicketOrderStatus.completed;
                customerStatus = DiniTicketCustomerStatus.arrived;
                completedToday++;
                break;
              case 'NO_SHOW':
                status = DiniTicketOrderStatus.noShow;
                customerStatus = DiniTicketCustomerStatus.notStarted;
                break;
              case 'CANCELLED':
              case 'EXPIRED':
                status = DiniTicketOrderStatus.cancelled;
                customerStatus = DiniTicketCustomerStatus.notStarted;
                break;
              case 'WAITING':
              default:
                customerStatus = DiniTicketCustomerStatus.notStarted;
                waiting++;
                // Show the first live queue token immediately. Previously
                // Current Token stayed '-' until the owner pressed Call even
                // though a real WAITING DiniTicket already existed.
                if (activeToken == 0 || rawToken < activeToken) activeToken = rawToken;
                if (foodStatus == 'PREPARING') {
                  status = DiniTicketOrderStatus.preparing;
                  preparing++;
                } else if (foodStatus == 'READY' || foodStatus == 'SERVED') {
                  status = DiniTicketOrderStatus.ready;
                  ready++;
                } else {
                  status = DiniTicketOrderStatus.waiting;
                }
                break;
            }

            final issuedAt = raw['issuedAt']?.toString();
            String timeStr = 'Walk-in';
            if (issuedAt != null && issuedAt.length >= 16) {
              timeStr = issuedAt.substring(11, 16);
            }

            final guestCount = (raw['guestCount'] as num?)?.toInt() ?? 1;
            final preorderItems = <DiniTicketOrderItem>[];
            final rawItems = preorder?['items'];
            if (rawItems is List) {
              for (final value in rawItems) {
                if (value is! Map) continue;
                preorderItems.add(DiniTicketOrderItem(
                  name: value['itemName']?.toString() ?? 'Menu item',
                  quantity: (value['quantity'] as num?)?.toInt() ?? 1,
                  price: ((value['unitPrice'] ?? value['baseUnitPrice'] ?? 0) as num).round(),
                  asset: value['imageUrl']?.toString() ?? 'assets/images/restaurant_owner.png',
                ));
              }
            }

            liveOrders.add(DiniTicketOrder(
              id: id,
              version: (raw['version'] as num?)?.toInt() ?? 0,
              tokenNumber: rawToken,
              customerName: preorder?['customerName']?.toString() ?? 'Guest ($guestCount ${guestCount == 1 ? 'person' : 'people'})',
              phone: preorder?['customerPhone']?.toString() ?? '',
              preBookTime: timeStr,
              orderedAt: timeStr,
              items: preorderItems,
              amount: ((preorder?['total'] ?? 0) as num).round(),
              status: status,
              customerStatus: customerStatus,
              paymentStatus: DiniTicketPaymentStatus.paid,
              qrCode: ticketNumber.isNotEmpty ? ticketNumber : id,
              verified: statusStr == 'SEATED' || statusStr == 'COMPLETED',
              completedAt: raw['completedAt']?.toString(),
              ticketStatus: statusStr,
              foodOrderId: preorder?['id']?.toString() ?? '',
              foodOrderVersion: (preorder?['version'] as num?)?.toInt() ?? 0,
              foodOrderStatus: foodStatus,
              estimatedWaitMinutes: (raw['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
              orderNumber: preorder?['orderNumber']?.toString() ?? '',
              issuedAt: raw['issuedAt']?.toString() ?? '',
            ));
          }
        }

        // Prefer the server-authoritative queue snapshot.  The customer and
        // Restaurant Partner therefore display the same token immediately.
        if (liveQueueSummary != null) {
          final current = liveQueueSummary!['current'];
          if (current is Map) {
            final ticketNumber = (current['ticketNumber'] ?? '').toString();
            final serverToken = int.tryParse(ticketNumber.replaceAll(RegExp(r'[^0-9]'), ''));
            if (serverToken != null && serverToken > 0) activeToken = serverToken;
          } else {
            // Keep the token derived from the persisted ticket list. A transient
            // /live response with current:null must not erase a real active token
            // already returned by /dinitickets.
          }
          waiting = (liveQueueSummary!['waitingCount'] as num?)?.toInt() ?? waiting;
          // CALLED/ARRIVED is a live ready-to-serve token. Food PREPARING/READY
          // counts continue to come from the linked persisted food orders.
          final serverCalled = (liveQueueSummary!['calledCount'] as num?)?.toInt() ?? 0;
          final serverArrived = (liveQueueSummary!['arrivedCount'] as num?)?.toInt() ?? 0;
          if (serverCalled + serverArrived > ready) ready = serverCalled + serverArrived;
        }

        // Live Menu items. Fetch every page so restaurants with more than
        // 100 items do not look truncated after login/refresh.
        List<DiniTicketMenuEntry> liveMenu = [];
        try {
          final menuContent = await _fetchAllPageContent(
            '/owner/restaurants/$_restaurantId/menu/items',
          );
          liveMenu = menuContent.where((m) => (m['categoryName'] ?? '').toString() == 'DiniTicket Session').map((m) {
            final isAvail = m['available'] == true;
            final item = MenuItemModel(
              id: m['id']?.toString(),
              version: (m['version'] as num?)?.toInt() ?? 0,
              name: m['name']?.toString() ?? '',
              categoryId: m['categoryId']?.toString(),
              category: m['categoryName']?.toString() ?? 'General',
              price: ((m['sellingPrice'] ?? m['basePrice'] ?? m['price'] ?? 0) as num).toInt(),
              description: m['description']?.toString() ?? '',
              asset: 'assets/images/restaurant_owner.png',
              imageUrl: m['imageUrl']?.toString(),
              availability: isAvail ? MenuAvailability.available : MenuAvailability.unavailable,
              foodType: m['foodType']?.toString() ?? 'VEG',
            );
            return DiniTicketMenuEntry(
              item: item,
              diniTicketEnabled: isAvail && (m['diniTicketPreOrderAvailable'] == true),
            );
          }).toList();
        } catch (_) {
          // Some restaurant-manager accounts can operate DiniTicket without
          // MENU_MANAGE. Fall back to the public restaurant menu so the
          // DiniTicket Menu never becomes an empty mock screen after login.
          try {
            final menuContent = await _fetchAllPublicMenu();
            if (menuContent.isNotEmpty) {
              liveMenu = menuContent.where((m) => (m['categoryName'] ?? '').toString() == 'DiniTicket Session').map((m) {
                final isAvail = (m['effectiveAvailable'] ?? m['available']) == true;
                final item = MenuItemModel(
                  id: m['id']?.toString(),
                  version: (m['version'] as num?)?.toInt() ?? 0,
                  name: m['name']?.toString() ?? '',
                  categoryId: m['categoryId']?.toString(),
                  category: m['categoryName']?.toString() ?? 'General',
                  price: ((m['sellingPrice'] ?? m['basePrice'] ?? m['price'] ?? 0) as num).toInt(),
                  description: m['description']?.toString() ?? '',
                  asset: 'assets/images/restaurant_owner.png',
                  imageUrl: m['imageUrl']?.toString(),
                  availability: isAvail ? MenuAvailability.available : MenuAvailability.unavailable,
                  foodType: m['foodType']?.toString() ?? 'VEG',
                );
                return DiniTicketMenuEntry(
                  item: item,
                  diniTicketEnabled: isAvail && (m['diniTicketPreOrderAvailable'] == true),
                );
              }).toList();
            }
          } catch (_) {}
        }

        // v36: the DiniTicket Settings screen saves session food through the
        // dedicated session-menu endpoint. Use that same endpoint as the final
        // source of truth for the DiniTicket Menu card so saved foods never
        // disappear just because MENU_MANAGE/public-menu permissions differ.
        try {
          final sessionFoods = await fetchSessionMenu();
          if (sessionFoods.isNotEmpty) {
            liveMenu = sessionFoods.map((food) {
              final item = MenuItemModel(
                id: food.id,
                version: 0,
                name: food.name,
                category: 'DiniTicket Session',
                price: food.price.round(),
                description: 'DiniTicket session food',
                asset: 'assets/images/restaurant_owner.png',
                imageUrl: food.imageUrl.isEmpty ? null : food.imageUrl,
                availability: food.available ? MenuAvailability.available : MenuAvailability.unavailable,
                foodType: 'VEG',
              );
              return DiniTicketMenuEntry(item: item, diniTicketEnabled: food.available);
            }).toList();
          }
        } catch (_) {}

        // Live Settings
        DiniTicketSettings liveSettings = const DiniTicketSettings(
          enabled: false,
          preBookOpening: '08:00 AM',
          preBookClosing: '08:00 PM',
          serviceStart: '10:00 AM',
          serviceEnd: '10:30 PM',
          availableDays: {1, 2, 3, 4, 5, 6, 7},
          maxPreBookings: 60,
          maxActiveTokens: 30,
          averagePreparationMinutes: 20,
          automaticAcceptance: true,
        );
        try {
          final restRes = await _dio.get<Map<String, dynamic>>(
            '$_baseUrl/owner/restaurants/$_restaurantId',
            options: Options(headers: {'Authorization': 'Bearer $_token'}),
          );
          final dtSettings = restRes.data?['data']?['diniticketSettings'];
          if (dtSettings is Map<String, dynamic>) {
            liveSettings = liveSettings.copyWith(
              enabled: dtSettings['enabled'] == true,
              maxActiveTokens: (dtSettings['maximumQueueSize'] as num?)?.toInt(),
              averagePreparationMinutes: (dtSettings['defaultEstimatedMinutesPerParty'] as num?)?.toInt(),
            );
          }
        } catch (_) {}

        return DiniTicketSnapshot(
          currentToken: activeToken,
          waitingCount: waiting,
          preparingCount: preparing,
          readyCount: ready,
          completedTodayCount: completedToday,
          settings: liveSettings,
          menu: liveMenu,
          orders: liveOrders,
        );
      } on DioException catch (e) {
        throw Exception(e.response?.data?.toString() ?? e.message ?? 'Unable to load live DiniTicket queue');
      }
    }
    return _fallback.fetchSnapshot();
  }

  @override
  Future<void> saveSettings(DiniTicketSettings settings) async {
    if (_token == null || _restaurantId == null) return;
    final restaurant = await _loadRestaurantDetail();
    final current = restaurant['diniticketSettings'];
    final currentMap = current is Map ? Map<String, dynamic>.from(current) : <String, dynamic>{};
    await _dio.put(
      '$_baseUrl/owner/restaurants/$_restaurantId/diniticket-settings',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
      data: {
        'version': (restaurant['version'] as num?)?.toInt() ?? 0,
        'enabled': settings.enabled,
        'maximumQueueSize': settings.maxActiveTokens,
        'defaultEstimatedMinutesPerParty': settings.averagePreparationMinutes,
        'allowPreOrder': settings.enabled ? true : (currentMap['allowPreOrder'] ?? true),
        'allowRemoteJoin': settings.enabled,
        'ticketExpiryMinutes': currentMap['ticketExpiryMinutes'] ?? 120,
        'autoExpireTickets': currentMap['autoExpireTickets'] ?? true,
      },
    );
  }

  Future<Map<String, dynamic>> _loadRestaurantDetail() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants/$_restaurantId',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
    );
    final raw = response.data?['data'];
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  @override
  Future<void> registerNotificationHook(String orderId, String event) async {
    await _fallback.registerNotificationHook(orderId, event);
  }

  @override
  Future<void> setLive(bool isLive) async {
    if (_token == null || _restaurantId == null) return;
    final restaurant = await _loadRestaurantDetail();
    final current = restaurant['diniticketSettings'];
    final currentMap = current is Map ? Map<String, dynamic>.from(current) : <String, dynamic>{};
    await _dio.put(
      '$_baseUrl/owner/restaurants/$_restaurantId/diniticket-settings',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
      data: {
        'version': (restaurant['version'] as num?)?.toInt() ?? 0,
        'enabled': isLive,
        'maximumQueueSize': currentMap['maximumQueueSize'] ?? 100,
        'defaultEstimatedMinutesPerParty': currentMap['defaultEstimatedMinutesPerParty'] ?? 15,
        'allowPreOrder': currentMap['allowPreOrder'] ?? true,
        'allowRemoteJoin': isLive,
        'ticketExpiryMinutes': currentMap['ticketExpiryMinutes'] ?? 120,
        'autoExpireTickets': currentMap['autoExpireTickets'] ?? true,
      },
    );
  }

  @override
  Future<void> updateMenuEntry(DiniTicketMenuEntry entry) async {
    await _fallback.updateMenuEntry(entry);
  }

  @override
  Future<List<DiniTicketSessionFood>> fetchSessionMenu() async {
    if (_token == null || _restaurantId == null) return const [];
    final response = await _dio.get<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/session-menu',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
    );
    final raw = response.data?['data'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => DiniTicketSessionFood.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  @override
  Future<List<DiniTicketSessionFood>> saveSessionMenu(List<DiniTicketSessionFood> foods) async {
    if (_token == null || _restaurantId == null) return foods;
    final response = await _dio.put<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/session-menu',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
      data: foods.map((e) => e.toJson()).toList(),
    );
    final raw = response.data?['data'];
    if (raw is! List) return foods;
    return raw.whereType<Map>().map((e) => DiniTicketSessionFood.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  @override
  Future<String> uploadSessionFoodImage(Uint8List bytes, String filename) async {
    if (_token == null || _restaurantId == null) return '';
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final response = await _dio.post<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/session-menu/image',
      data: form,
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
    );
    return response.data?['data']?.toString() ?? '';
  }

  Future<Map<String, dynamic>?> _foodAction(
    String foodOrderId,
    String action,
    int version,
  ) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants/$_restaurantId/orders/$foodOrderId/$action',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
      data: {
        'version': version,
        'reason': 'Updated from Restaurant Owner DiniTicket',
      },
    );
    final raw = response.data?['data'];
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  Future<void> _advanceFood(DiniTicketOrder order, {required bool toReady}) async {
    if (order.foodOrderId.isEmpty) return;
    var status = order.foodOrderStatus.toUpperCase();
    var version = order.foodOrderVersion;

    if (status == 'PLACED') {
      final data = await _foodAction(order.foodOrderId, 'accept', version);
      version = (data?['version'] as num?)?.toInt() ?? version;
      status = (data?['status']?.toString() ?? 'ACCEPTED').toUpperCase();
    }
    if (status == 'ACCEPTED') {
      final data = await _foodAction(order.foodOrderId, 'prepare', version);
      version = (data?['version'] as num?)?.toInt() ?? version;
      status = (data?['status']?.toString() ?? 'PREPARING').toUpperCase();
    }
    if (toReady && status == 'PREPARING') {
      await _foodAction(order.foodOrderId, 'ready', version);
    }
  }

  @override
  Future<void> updateOrder(DiniTicketOrder order) async {
    if (_token != null && _restaurantId != null && order.id.isNotEmpty) {
      switch (order.status) {
        case DiniTicketOrderStatus.preparing:
          await _advanceFood(order, toReady: false);
          break;
        case DiniTicketOrderStatus.ready:
          await _advanceFood(order, toReady: true);
          break;
        case DiniTicketOrderStatus.called:
          if (order.ticketStatus.toUpperCase() == 'WAITING') {
            await _dio.put(
              '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/${order.id}/call',
              options: Options(headers: {'Authorization': 'Bearer $_token'}),
              data: {
                'version': order.version,
                'reason': 'Called from Restaurant Owner DiniTicket',
              },
            );
          }
          break;
        case DiniTicketOrderStatus.collected:
          await handover(order);
          break;
        case DiniTicketOrderStatus.completed:
          await complete(order);
          break;
        case DiniTicketOrderStatus.noShow:
          await _dio.put(
            '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/${order.id}/no-show',
            options: Options(headers: {'Authorization': 'Bearer $_token'}),
            data: {
              'version': order.version,
              'reason': 'Marked no-show from Restaurant Owner DiniTicket',
            },
          );
          break;
        case DiniTicketOrderStatus.cancelled:
          await _dio.put(
            '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/${order.id}/cancel',
            options: Options(headers: {'Authorization': 'Bearer $_token'}),
            data: {
              'version': order.version,
              'reason': 'Cancelled from Restaurant Owner DiniTicket',
            },
          );
          break;
        default:
          break;
      }
    }
    await _fallback.updateOrder(order);
  }

  @override
  Future<void> handover(DiniTicketOrder order) async {
    if (_token == null || _restaurantId == null || order.id.isEmpty) return;
    await _dio.put(
      '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/${order.id}/handover',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
      data: {
        'version': order.version,
        'tokenNumber': '${order.tokenNumber}',
      },
    );
  }

  @override
  Future<void> complete(DiniTicketOrder order) async {
    if (_token == null || _restaurantId == null || order.id.isEmpty) return;

    // 1. Fetch the fresh DiniTicket state before completing
    int ticketVersion = order.version;
    String ticketStatus = order.ticketStatus.toUpperCase();
    try {
      final ticketRes = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/${order.id}',
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      final raw = ticketRes.data?['data'];
      if (raw is Map) {
        ticketVersion = (raw['version'] as num?)?.toInt() ?? ticketVersion;
        ticketStatus = (raw['status']?.toString() ?? ticketStatus).toUpperCase();
      }
    } catch (_) {}

    if (ticketStatus == 'COMPLETED') {
      return;
    }

    // 2. Complete the DiniTicket and linked food orders atomically on the backend
    try {
      await _dio.put(
        '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/${order.id}/complete',
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
        data: {
          'version': ticketVersion,
          'reason': 'Completed after verified DiniTicket handover',
        },
      );
    } on DioException catch (dioErr) {
      if (dioErr.response?.statusCode == 409) {
        try {
          final checkRes = await _dio.get<Map<String, dynamic>>(
            '$_baseUrl/owner/restaurants/$_restaurantId/dinitickets/${order.id}',
            options: Options(headers: {'Authorization': 'Bearer $_token'}),
          );
          final finalStatus = (checkRes.data?['data']?['status'] ?? '').toString().toUpperCase();
          if (finalStatus == 'COMPLETED') {
            return;
          }
        } catch (_) {}
      }
      rethrow;
    }
  }
}

