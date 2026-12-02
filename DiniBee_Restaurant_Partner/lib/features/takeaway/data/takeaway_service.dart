import 'package:dio/dio.dart';
import '../../../core/network/api_config.dart';
import '../models/takeaway_models.dart';

abstract interface class TakeawayService {
  void updateContext(String token, String restaurantId);
  Future<List<TakeawayOrderModel>> fetchOrders();
  Future<TakeawayDashboardSummary> fetchDashboardSummary();
  Future<void> updateOrder(TakeawayOrderModel order);
  Future<void> registerNotificationHook(String orderId, String event);
  Future<String> verifyOrderId(TakeawayOrderModel order, String enteredOrderId);
  Future<String> collectByOrderId(TakeawayOrderModel order, String enteredOrderId);
}

class MockTakeawayService implements TakeawayService {
  @override
  void updateContext(String token, String restaurantId) {}

  @override
  Future<TakeawayDashboardSummary> fetchDashboardSummary() async {
    return const TakeawayDashboardSummary(
      totalOrdersToday: 0,
      onTheWayTotal: 0,
      newOrders: 0,
      leavingNow: 0,
      preparing: 0,
      nearby: 0,
      arrived: 0,
      ready: 0,
      completedToday: 0,
    );
  }

  @override
  Future<List<TakeawayOrderModel>> fetchOrders() async => const [];

  @override
  Future<void> registerNotificationHook(String orderId, String event) async {}

  @override
  Future<void> updateOrder(TakeawayOrderModel order) async {}

  @override
  Future<String> verifyOrderId(TakeawayOrderModel order, String enteredOrderId) async => 'Order ID verified successfully.';

  @override
  Future<String> collectByOrderId(TakeawayOrderModel order, String enteredOrderId) async => 'Order completed successfully.';
}

class HttpTakeawayService implements TakeawayService {
  HttpTakeawayService({
    Dio? dio,
    String? baseUrl,
    TakeawayService? fallbackService,
  })  : _dio = dio ?? Dio(),
        _customBaseUrl = baseUrl,
        _fallback = fallbackService ?? MockTakeawayService();

  final Dio _dio;
  final String? _customBaseUrl;
  final TakeawayService _fallback;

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

  @override
  Future<TakeawayDashboardSummary> fetchDashboardSummary() async {
    return _fallback.fetchDashboardSummary();
  }

  @override
  Future<List<TakeawayOrderModel>> fetchOrders() async {
    if (_token != null && _restaurantId != null) {
      try {
        final res = await _dio.get<Map<String, dynamic>>(
          '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders',
          options: Options(headers: {'Authorization': 'Bearer $_token'}),
        );
        final content = res.data?['data']?['content'];
        if (content is List) {
          return content
              .whereType<Map>()
              .map((e) => TakeawayOrderModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
        return const [];
      } catch (_) {
        return const [];
      }
    }
    return _fallback.fetchOrders();
  }

  @override
  Future<void> updateOrder(TakeawayOrderModel order) async {
    if (_token != null && _restaurantId != null) {
      try {
        // Always re-read the live order before a transition. The backend uses
        // optimistic locking, so sending a version cached by the UI causes 409.
        final freshRes = await _dio.get<Map<String, dynamic>>(
          '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders/${order.id}',
          options: Options(headers: {'Authorization': 'Bearer $_token'}),
        );
        final freshData = freshRes.data?['data'];
        final liveOrder = freshData is Map
            ? TakeawayOrderModel.fromJson(Map<String, dynamic>.from(freshData))
            : order;
        final Map<String, dynamic> body;
        final String action;
        if (order.status == TakeawayWorkflowStatus.pickedUp ||
            order.status == TakeawayWorkflowStatus.completed) {
          action = 'collected';
          body = <String, dynamic>{
            'version': liveOrder.version,
            'pickupCode': order.qrCode.isNotEmpty ? order.qrCode : '000000000000',
          };
        } else {
          action = switch (order.status) {
            TakeawayWorkflowStatus.confirmed => 'accept',
            TakeawayWorkflowStatus.preparing => 'preparing',
            TakeawayWorkflowStatus.ready => 'ready',
            TakeawayWorkflowStatus.rejected => 'reject',
            _ => 'accept',
          };
          body = <String, dynamic>{
            'version': liveOrder.version,
            'reason': 'Updated by restaurant',
          };
        }
        await _dio.put<Map<String, dynamic>>(
          '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders/${order.id}/$action',
          data: body,
          options: Options(headers: {'Authorization': 'Bearer $_token'}),
        );
        return;
      } catch (e) {
        rethrow;
      }
    }
    await _fallback.updateOrder(order);
  }

  @override
  Future<String> verifyOrderId(TakeawayOrderModel order, String enteredOrderId) async {
    if (_token == null || _restaurantId == null) {
      throw StateError('Restaurant session is not available.');
    }
    final entered = enteredOrderId.trim();
    if (entered.isEmpty || entered.toUpperCase() != order.orderNumber.toUpperCase()) {
      throw StateError('Order ID does not match.');
    }
    // The public 4-character orderNumber is what the customer sees.
    // The UUID remains internal and is used only in the endpoint path.
    final res = await _dio.get<Map<String, dynamic>>(
      '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders/${order.id}',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
    );
    final data = res.data?['data'];
    if (data is! Map || data['orderNumber']?.toString().toUpperCase() != entered.toUpperCase()) {
      throw StateError('Order was not found in live backend data.');
    }
    return 'Order ID verified successfully.';
  }

  @override
  Future<String> collectByOrderId(TakeawayOrderModel order, String enteredOrderId) async {
    if (_token == null || _restaurantId == null) {
      throw StateError('Restaurant session is not available.');
    }
    final entered = enteredOrderId.trim().toUpperCase();
    TakeawayOrderModel liveOrder = order;
    try {
      final freshRes = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders/${order.id}',
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      final freshData = freshRes.data?['data'];
      if (freshData is Map) {
        liveOrder = TakeawayOrderModel.fromJson(Map<String, dynamic>.from(freshData));
      }
    } catch (_) {}

    if (liveOrder.status == TakeawayWorkflowStatus.pickedUp ||
        liveOrder.status == TakeawayWorkflowStatus.completed) {
      return 'Order completed successfully.';
    }

    if (liveOrder.orderNumber.toUpperCase() != entered) {
      throw StateError('Order ID does not match the live order.');
    }

    var currentVersion = liveOrder.version;

    if (liveOrder.status == TakeawayWorkflowStatus.newOrder ||
        liveOrder.status == TakeawayWorkflowStatus.confirmed) {
      try {
        final acceptRes = await _dio.put<Map<String, dynamic>>(
          '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders/${order.id}/accept',
          data: {'version': currentVersion, 'reason': 'Accept before handover'},
          options: Options(headers: {'Authorization': 'Bearer $_token'}),
        );
        final v = acceptRes.data?['data']?['version'];
        if (v is num) currentVersion = v.toInt();
      } catch (_) {}
    }

    if (liveOrder.status == TakeawayWorkflowStatus.newOrder ||
        liveOrder.status == TakeawayWorkflowStatus.confirmed ||
        liveOrder.status == TakeawayWorkflowStatus.waitingForCustomer ||
        liveOrder.status == TakeawayWorkflowStatus.preparing) {
      try {
        final readyRes = await _dio.put<Map<String, dynamic>>(
          '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders/${order.id}/ready',
          data: {'version': currentVersion, 'reason': 'Ready before handover'},
          options: Options(headers: {'Authorization': 'Bearer $_token'}),
        );
        final v = readyRes.data?['data']?['version'];
        if (v is num) currentVersion = v.toInt();
      } catch (_) {}
    }

    try {
      final res = await _dio.put<Map<String, dynamic>>(
        '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders/${order.id}/collect-by-order-id',
        data: <String, dynamic>{'version': currentVersion, 'orderNumber': entered},
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      return res.data?['message']?.toString() ?? 'Order completed successfully.';
    } on DioException catch (dioErr) {
      if (dioErr.response?.statusCode == 409) {
        try {
          final recheckRes = await _dio.get<Map<String, dynamic>>(
            '$_baseUrl/owner/restaurants/$_restaurantId/takeaway/orders/${order.id}',
            options: Options(headers: {'Authorization': 'Bearer $_token'}),
          );
          final statusStr = (recheckRes.data?['data']?['status'] ?? '').toString().toUpperCase();
          if (statusStr == 'COLLECTED' || statusStr == 'COMPLETED') {
            return 'Order completed successfully.';
          }
        } catch (_) {}
      }
      rethrow;
    }
  }

  @override
  Future<void> registerNotificationHook(String orderId, String event) async {
    await _fallback.registerNotificationHook(orderId, event);
  }
}
