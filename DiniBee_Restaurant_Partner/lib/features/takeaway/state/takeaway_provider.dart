import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/takeaway_service.dart';
import '../models/takeaway_models.dart';

class TakeawayProvider extends ChangeNotifier {
  TakeawayProvider(this._service, {bool autoLoad = false}) {
    if (autoLoad) ensureLoaded();
  }

  final TakeawayService _service;
  bool _started = false;
  String? _restaurantId;

  bool get started => _started;

  Future<void> ensureLoaded() async {
    if (_started) return;
    _started = true;
    await load();
  }

  void updateContext(String token, String restaurantId) {
    final changed = _restaurantId != restaurantId;
    _restaurantId = restaurantId;
    _service.updateContext(token, restaurantId);
    if (changed) {
      _started = false;
      orders = [];
      _recalculateSummary();
    }
  }

  bool loading = true;
  List<TakeawayOrderModel> orders = [];
  TakeawayDashboardSummary summary = const TakeawayDashboardSummary(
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

  void _recalculateSummary() {
    summary = TakeawayDashboardSummary(
      totalOrdersToday: orders.length,
      onTheWayTotal: orders.where((order) => order.type == TakeawayOrderType.onTheWay && !order.status.isFinished).length,
      newOrders: orders.where((order) => order.status == TakeawayWorkflowStatus.newOrder).length,
      leavingNow: orders.where((order) => order.journeyStatus == CustomerJourneyStatus.leavingNow).length,
      preparing: orders.where((order) => order.status == TakeawayWorkflowStatus.preparing).length,
      nearby: orders.where((order) => order.journeyStatus == CustomerJourneyStatus.nearby).length,
      arrived: orders.where((order) => order.journeyStatus == CustomerJourneyStatus.arrived).length,
      ready: orders.where((order) => order.status == TakeawayWorkflowStatus.ready).length,
      completedToday: orders.where((order) => order.status == TakeawayWorkflowStatus.completed).length,
    );
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final requestedRestaurantId = _restaurantId;
    try {
      final loaded = await _service.fetchOrders();
      if (requestedRestaurantId != _restaurantId) return;
      orders = loaded;
      _recalculateSummary();
    } catch (_) {
      orders = [];
      _recalculateSummary();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await load();
  }

  TakeawayOrderModel? findOrder(String id) {
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  List<TakeawayOrderModel> get onTheWayOrders =>
      orders.where((order) => order.type == TakeawayOrderType.onTheWay).toList();

  List<TakeawayOrderModel> get history =>
      orders.where((order) => order.status.isFinished).toList();

  int statusCount(TakeawayWorkflowStatus status) =>
      orders.where((order) => order.status == status).length;

  int journeyCount(CustomerJourneyStatus status) =>
      orders.where((order) => order.journeyStatus == status).length;

  void update(TakeawayOrderModel updated, {String? notificationEvent}) {
    final index = orders.indexWhere((order) => order.id == updated.id);
    if (index < 0) return;
    orders = [...orders]..[index] = updated;
    _recalculateSummary();
    notifyListeners();
    unawaited(_service.updateOrder(updated));
    if (notificationEvent != null) {
      unawaited(_service.registerNotificationHook(updated.id, notificationEvent));
    }
  }

  void accept(String id) {
    final order = findOrder(id);
    if (order == null) return;
    update(
      order.copyWith(status: TakeawayWorkflowStatus.confirmed),
      notificationEvent: 'order_confirmed',
    );
  }

  void waitForCustomer(String id) {
    final order = findOrder(id);
    if (order == null) return;
    update(
      order.copyWith(status: TakeawayWorkflowStatus.waitingForCustomer),
      notificationEvent: 'waiting_for_customer',
    );
  }

  void reject(String id) {
    final order = findOrder(id);
    if (order != null) {
      update(order.copyWith(status: TakeawayWorkflowStatus.rejected),
          notificationEvent: 'order_rejected');
    }
  }

  void startPreparing(String id) {
    final order = findOrder(id);
    if (order != null) {
      update(order.copyWith(status: TakeawayWorkflowStatus.preparing),
          notificationEvent: 'preparation_started');
    }
  }

  void markReady(String id) {
    final order = findOrder(id);
    if (order != null) {
      update(order.copyWith(status: TakeawayWorkflowStatus.ready),
          notificationEvent: 'order_ready');
    }
  }

  void updateJourney(String id, CustomerJourneyStatus status) {
    final order = findOrder(id);
    if (order == null) return;
    final progress = switch (status) {
      CustomerJourneyStatus.leavingNow => (distance: order.distanceKm, eta: order.etaMinutes),
      CustomerJourneyStatus.onTheWay => (distance: order.distanceKm > 0.8 ? order.distanceKm - 0.8 : 0.8, eta: order.etaMinutes > 5 ? order.etaMinutes - 5 : 5),
      CustomerJourneyStatus.nearby => (distance: 0.4, eta: 3),
      CustomerJourneyStatus.arrived => (distance: 0.0, eta: 0),
      CustomerJourneyStatus.notStarted => (distance: order.distanceKm, eta: order.etaMinutes),
    };
    update(
      order.copyWith(
        journeyStatus: status,
        distanceKm: progress.distance,
        etaMinutes: progress.eta,
      ),
      notificationEvent: 'customer_${status.name}',
    );
  }

  Future<String> verifyLiveOrderId(String id, String enteredOrderId) async {
    final order = findOrder(id);
    if (order == null) throw StateError('Order not found.');
    final message = await _service.verifyOrderId(order, enteredOrderId);
    final index = orders.indexWhere((item) => item.id == id);
    if (index >= 0) {
      orders = [...orders]..[index] = order.copyWith(verified: true);
      notifyListeners();
    }
    return message;
  }

  Future<String> collectLiveByOrderId(String id, String enteredOrderId) async {
    final order = findOrder(id);
    if (order == null) throw StateError('Order not found.');
    final message = await _service.collectByOrderId(order, enteredOrderId);
    await load();
    return message;
  }

  void confirmHandover(String id) {
    final order = findOrder(id);
    if (order == null || !order.verified) return;
    update(
      order.copyWith(status: TakeawayWorkflowStatus.pickedUp),
      notificationEvent: 'order_handed_over',
    );
  }

  void complete(String id) {
    final order = findOrder(id);
    if (order != null) {
      update(
        order.copyWith(
          status: TakeawayWorkflowStatus.completed,
          completedTime: 'Just now',
        ),
        notificationEvent: 'order_completed',
      );
    }
  }

  void cancel(String id) {
    final order = findOrder(id);
    if (order != null) {
      update(order.copyWith(status: TakeawayWorkflowStatus.cancelled),
          notificationEvent: 'order_cancelled');
    }
  }
}
