import 'dart:typed_data';
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../models/app_models.dart';
import '../data/diniticket_service.dart';
import '../models/diniticket_models.dart';

class DiniTicketProvider extends ChangeNotifier {
  DiniTicketProvider(this._service, {bool autoLoad = false}) {
    if (autoLoad) ensureLoaded();
  }

  final DiniTicketService _service;
  bool _started = false;
  Timer? _liveRefreshTimer;
  String? _contextToken;
  String? _contextRestaurantId;

  bool get started => _started;
  bool get hasLiveContext =>
      (_contextToken?.isNotEmpty ?? false) && (_contextRestaurantId?.isNotEmpty ?? false);

  bool isContextFor(String token, String restaurantId) =>
      _contextToken == token && _contextRestaurantId == restaurantId;

  Future<void> ensureLoaded() async {
    if (_started) return;
    _started = true;
    await load();
  }

  void updateContext(String token, String restaurantId) {
    final cleanToken = token.trim();
    final cleanRestaurantId = restaurantId.trim();
    if (cleanToken.isEmpty || cleanRestaurantId.isEmpty) return;

    // IndexedStack builds the DiniTicket page before the saved owner session
    // has finished restoring. Never let that first empty load permanently mark
    // the provider as started. Bind/rebind whenever the authenticated context
    // becomes available or changes after logout/login.
    if (isContextFor(cleanToken, cleanRestaurantId)) {
      if (_liveRefreshTimer == null) _startLiveRefresh();
      if (!_started) unawaited(ensureLoaded());
      return;
    }

    _contextToken = cleanToken;
    _contextRestaurantId = cleanRestaurantId;
    _service.updateContext(cleanToken, cleanRestaurantId);
    _startLiveRefresh();
    _started = false;
    loading = true;
    errorMessage = null;
    unawaited(ensureLoaded());
  }

  void _startLiveRefresh() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!loading && hasLiveContext) unawaited(refresh());
    });
  }

  void resetForLogout() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = null;
    _contextToken = null;
    _contextRestaurantId = null;
    _started = false;
    loading = false;
    errorMessage = null;
    currentToken = 0;
    waitingCount = 0;
    preparingCount = 0;
    readyCount = 0;
    completedTodayCount = 0;
    orders = [];
    menu = [];
    notifyListeners();
  }

  bool loading = true;
  String? errorMessage;
  bool isLive = false;
  int currentToken = 0;
  int waitingCount = 0;
  int preparingCount = 0;
  int readyCount = 0;
  int completedTodayCount = 0;
  List<DiniTicketOrder> orders = [];
  List<DiniTicketMenuEntry> menu = [];
  DiniTicketSettings settings = const DiniTicketSettings(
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
  );

  Future<void> refresh() async {
    if (!hasLiveContext) return;
    try {
      final snapshot = await _service.fetchSnapshot();
      _applySnapshot(snapshot);
      errorMessage = null;
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> load() async {
    // Do not consume the one-time load before authentication/session restore.
    if (!hasLiveContext) {
      _started = false;
      loading = false;
      return;
    }
    loading = true;
    try {
      final snapshot = await _service.fetchSnapshot();
      _applySnapshot(snapshot);
      errorMessage = null;
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Exception: ', '');
      _started = false; // allow retry after a transient auth/network failure
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void _applySnapshot(DiniTicketSnapshot snapshot) {
    currentToken = snapshot.currentToken;
    waitingCount = snapshot.waitingCount;
    preparingCount = snapshot.preparingCount;
    readyCount = snapshot.readyCount;
    completedTodayCount = snapshot.completedTodayCount;
    orders = snapshot.orders;
    menu = snapshot.menu;
    settings = snapshot.settings;
    isLive = settings.enabled;
  }

  List<DiniTicketOrder> get activeOrders =>
      orders.where((order) => !order.status.isHistory).toList();

  List<DiniTicketOrder> get historyOrders =>
      orders.where((order) => order.status.isHistory).toList();

  DiniTicketOrder? findOrder(String id) {
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  int count(DiniTicketOrderStatus status) =>
      orders.where((order) => order.status == status).length;

  Future<void> setLive(bool value) async {
    final previousLive = isLive;
    final previousSettings = settings;
    isLive = value;
    settings = settings.copyWith(enabled: value);
    errorMessage = null;
    notifyListeners();
    try {
      await _service.setLive(value);
      // Re-read the server value so the LIVE badge and the customer API always
      // reflect the same persisted DiniTicket state.
      await refresh();
    } catch (error) {
      isLive = previousLive;
      settings = previousSettings;
      errorMessage = error.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  List<DiniTicketOrder> get waitingQueue {
    final result = orders
        .where((order) => order.ticketStatus.toUpperCase() == 'WAITING')
        .toList()
      ..sort((a, b) => a.tokenNumber.compareTo(b.tokenNumber));
    return result;
  }

  Future<void> serveNext() async {
    final queue = waitingQueue;
    if (queue.isEmpty) return;
    final next = queue.first;
    final called = next.copyWith(status: DiniTicketOrderStatus.called);
    try {
      await _service.updateOrder(called);
      await _service.registerNotificationHook(called.id, 'token_called');
    } finally {
      await refresh();
    }
  }

  Future<bool> handover(String id) async {
    final order = findOrder(id);
    if (order == null) return false;
    try {
      await _service.handover(order);
      await _service.registerNotificationHook(id, 'order_collected');
      await refresh();
      return true;
    } catch (_) {
      await refresh();
      final latest = findOrder(id);
      return latest == null || latest.status.isHistory;
    }
  }

  Future<bool> completeOrder(String id) async {
    final order = findOrder(id);
    if (order == null) return false;
    try {
      await _service.complete(order);
      await _service.registerNotificationHook(id, 'order_completed');
      await refresh();
      return true;
    } catch (_) {
      await refresh();
      final latest = findOrder(id);
      return latest == null || latest.status.isHistory;
    }
  }

  void updateOrder(DiniTicketOrder updated) {
    if (orders.indexWhere((order) => order.id == updated.id) < 0) return;
    // v34: backend is the source of truth. Do not paint a token/order as
    // completed locally before the REST transition has actually succeeded.
    // A failed/stale-version transition previously made Restaurant Partner
    // show Completed while the customer still correctly saw CALLED.
    unawaited(_persistOrderAndRefresh(updated));
  }

  Future<void> _persistOrderAndRefresh(DiniTicketOrder updated) async {
    try {
      await _service.updateOrder(updated);
      errorMessage = null;
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      await refresh();
    }
  }

  Future<bool> advanceOrder(String id) async {
    final original = findOrder(id);
    if (original == null) return false;
    final next = switch (original.status) {
      DiniTicketOrderStatus.waiting => DiniTicketOrderStatus.preparing,
      DiniTicketOrderStatus.preparing => DiniTicketOrderStatus.ready,
      DiniTicketOrderStatus.ready => DiniTicketOrderStatus.called,
      DiniTicketOrderStatus.called => DiniTicketOrderStatus.collected,
      DiniTicketOrderStatus.collected => DiniTicketOrderStatus.completed,
      _ => original.status,
    };
    if (next == original.status) return true;

    Future<void> persist(DiniTicketOrder order) => _service.updateOrder(
          order.copyWith(
            status: next,
            completedAt: next == DiniTicketOrderStatus.completed ? 'Just now' : null,
          ),
        );

    try {
      await persist(original);
    } catch (firstError) {
      // A 409 normally means the screen is holding an older ticket/food-order
      // version. Refresh from the server and retry once with the newest version.
      await refresh();
      final latest = findOrder(id);
      if (latest == null || latest.status == next || latest.status.isHistory) {
        errorMessage = null;
        notifyListeners();
        return true;
      }
      try {
        await persist(latest);
      } catch (secondError) {
        await refresh();
        final afterRetry = findOrder(id);
        if (afterRetry == null || afterRetry.status == next || afterRetry.status.isHistory) {
          errorMessage = null;
          notifyListeners();
          return true;
        }
        errorMessage = secondError.toString().replaceFirst('Exception: ', '');
        return false;
      }
    }

    await refresh();
    errorMessage = null;
    return true;
  }

  void startPreparing(String id) => setOrderStatus(id, DiniTicketOrderStatus.preparing);

  void markReady(String id) {
    setOrderStatus(id, DiniTicketOrderStatus.ready);
    unawaited(_service.registerNotificationHook(id, 'order_ready'));
  }

  void callToken(String id) {
    setOrderStatus(id, DiniTicketOrderStatus.called);
    unawaited(_service.registerNotificationHook(id, 'token_called'));
  }

  void markCollected(String id) {
    setOrderStatus(id, DiniTicketOrderStatus.collected);
    unawaited(_service.registerNotificationHook(id, 'order_collected'));
  }

  Future<bool> cancelOrder(String id) =>
      setOrderStatus(id, DiniTicketOrderStatus.cancelled);

  Future<bool> markNoShow(String id) =>
      setOrderStatus(id, DiniTicketOrderStatus.noShow);

  Future<bool> setOrderStatus(String id, DiniTicketOrderStatus status) async {
    final original = findOrder(id);
    if (original == null) return false;

    Future<void> persist(DiniTicketOrder order) => _service.updateOrder(
          order.copyWith(
            status: status,
            completedAt: status.isHistory ? 'Just now' : null,
          ),
        );

    try {
      await persist(original);
    } catch (firstError) {
      // Owner screens can keep an older optimistic-lock version while queue/order
      // state changes in the background. Refresh and retry once with server truth.
      await refresh();
      final latest = findOrder(id);
      if (latest == null) {
        errorMessage = firstError.toString().replaceFirst('Exception: ', '');
        notifyListeners();
        return false;
      }
      if (latest.status == status) {
        errorMessage = null;
        return true;
      }
      try {
        await persist(latest);
      } catch (secondError) {
        errorMessage = secondError.toString().replaceFirst('Exception: ', '');
        await refresh();
        return false;
      }
    }

    await refresh();
    errorMessage = null;
    return findOrder(id)?.status == status;
  }

  void setCustomerStatus(String id, DiniTicketCustomerStatus status) {
    final order = findOrder(id);
    if (order != null) updateOrder(order.copyWith(customerStatus: status));
  }

  void verify(String id) {
    final order = findOrder(id);
    if (order != null) updateOrder(order.copyWith(verified: true));
  }

  Future<List<DiniTicketSessionFood>> loadSessionMenu() async {
    if (!hasLiveContext) return const [];
    return _service.fetchSessionMenu();
  }

  Future<List<DiniTicketSessionFood>> saveSessionMenu(List<DiniTicketSessionFood> foods) async {
    final saved = await _service.saveSessionMenu(foods);
    await refresh();
    return saved;
  }

  Future<String> uploadSessionFoodImage(Uint8List bytes, String filename) {
    return _service.uploadSessionFoodImage(bytes, filename);
  }

  void updateSettings(DiniTicketSettings value) {
    settings = value;
    isLive = value.enabled;
    notifyListeners();
    unawaited(_service.saveSettings(value));
  }

  void toggleMenuAvailability(int index, bool value) {
    if (index < 0 || index >= menu.length) return;
    final availability = value
        ? MenuAvailability.available
        : MenuAvailability.unavailable;
    final entry = menu[index];
    final updated = entry.copyWith(item: entry.item.copyWith(availability: availability));
    menu = [...menu]..[index] = updated;
    notifyListeners();
    unawaited(_service.updateMenuEntry(updated));
  }

  void toggleDiniTicketMenu(int index, bool value) {
    if (index < 0 || index >= menu.length) return;
    final updated = menu[index].copyWith(diniTicketEnabled: value);
    menu = [...menu]..[index] = updated;
    notifyListeners();
    unawaited(_service.updateMenuEntry(updated));
  }

  @override
  void dispose() {
    _liveRefreshTimer?.cancel();
    super.dispose();
  }

  void _adjustSummary(DiniTicketOrderStatus from, DiniTicketOrderStatus to) {
    if (from == to) return;
    if (from == DiniTicketOrderStatus.waiting && waitingCount > 0) waitingCount -= 1;
    if (from == DiniTicketOrderStatus.preparing && preparingCount > 0) preparingCount -= 1;
    if (from == DiniTicketOrderStatus.ready && readyCount > 0) readyCount -= 1;
    if (to == DiniTicketOrderStatus.waiting) waitingCount += 1;
    if (to == DiniTicketOrderStatus.preparing) preparingCount += 1;
    if (to == DiniTicketOrderStatus.ready) readyCount += 1;
    if (!from.isHistory &&
        (to == DiniTicketOrderStatus.completed || to == DiniTicketOrderStatus.collected)) {
      completedTodayCount += 1;
    }
  }
}
