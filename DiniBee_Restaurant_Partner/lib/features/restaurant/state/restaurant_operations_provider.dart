import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../models/app_models.dart';
import '../data/restaurant_operations_service.dart';

class RestaurantOperationsProvider extends ChangeNotifier {
  RestaurantOperationsProvider(this._service, {bool autoLoad = false}) {
    if (autoLoad) ensureLoaded();
  }

  final RestaurantOperationsService _service;
  bool _started = false;
  bool loading = true;
  List<Reservation> reservations = const <Reservation>[];
  List<FoodOrder> foodOrders = const <FoodOrder>[];
  List<MenuItemModel> menuItems = const <MenuItemModel>[];
  int todayRevenue = 0;
  int pendingPayments = 0;
  int notificationCount = 0;
  List<String> schedule = const <String>[];

  bool get started => _started;

  Future<void> ensureLoaded() async {
    if (_started) return;
    _started = true;
    await load();
  }

  String? _activeRestaurantId;
  String? _activeToken;

  void updateContext(String token, String restaurantId) {
    final restaurantChanged = _activeRestaurantId != restaurantId;
    final tokenChanged = _activeToken != token;
    _activeRestaurantId = restaurantId;
    _activeToken = token;
    _service.updateContext(token, restaurantId);

    // Never keep reservation data from the previous restaurant/session.
    // The owner Reservations page must always be scoped to the restaurant
    // contained in the current authenticated session.
    if (restaurantChanged || tokenChanged) {
      reservations = const <Reservation>[];
      foodOrders = const <FoodOrder>[];
      menuItems = const <MenuItemModel>[];
      todayRevenue = 0;
      pendingPayments = 0;
      notificationCount = 0;
      schedule = const <String>[];
      loading = true;
      _started = false;
      notifyListeners();
    }
  }

  Future<void> load() async {
    final snapshot = await _service.fetchSnapshot();
    reservations = snapshot.reservations;
    foodOrders = snapshot.foodOrders;
    menuItems = snapshot.menuItems;
    todayRevenue = snapshot.todayRevenue;
    pendingPayments = snapshot.pendingPayments;
    notificationCount = snapshot.notificationCount;
    schedule = snapshot.schedule;
    loading = false;
    notifyListeners();
  }

  int reservationCount(BookingType type) =>
      reservations.where((reservation) => reservation.type == type).length;

  int get regularReservationCount => reservationCount(BookingType.regular);
  int get groupReservationCount => reservationCount(BookingType.group);
  int get corporateReservationCount => reservationCount(BookingType.corporate);

  int get totalReservationCount =>
      regularReservationCount + groupReservationCount + corporateReservationCount;

  int reservationStatusCount(ReservationStatus status) =>
      reservations.where((reservation) => reservation.status == status).length;

  int orderTypeCount(BookingType type) =>
      foodOrders.where((order) => order.bookingType == type).length;

  int orderStatusCount(OrderStatus status) =>
      foodOrders.where((order) => order.status == status).length;

  int get activeTableCount => reservations
      .where(
        (reservation) =>
            reservation.isToday &&
            (reservation.status == ReservationStatus.arrived ||
                reservation.status == ReservationStatus.ordering ||
                reservation.status == ReservationStatus.dining),
      )
      .map((reservation) => reservation.table)
      .toSet()
      .length;

  Reservation? findReservation(String id) {
    for (final reservation in reservations) {
      if (reservation.id == id) return reservation;
    }
    return null;
  }

  FoodOrder? findFoodOrder(String id) {
    for (final order in foodOrders) {
      if (order.id == id) return order;
    }
    return null;
  }

  List<BookingMember> membersFor(Reservation reservation) => [];

  List<OrderLineItem> combinedOrderFor(Reservation reservation) => [];

  void updateReservation(
    Reservation updated, {
    String? notificationEvent,
  }) {
    final index = reservations.indexWhere((item) => item.id == updated.id);
    if (index < 0) return;
    reservations = <Reservation>[...reservations]..[index] = updated;
    notifyListeners();
    unawaited(_service.updateReservation(updated));
    if (notificationEvent != null) {
      unawaited(
        _service.registerNotificationHook(updated.id, notificationEvent),
      );
    }
  }

  Future<String?> setReservationStatus(String id, ReservationStatus status) async {
    final reservation = findReservation(id);
    if (reservation == null) return 'Reservation not found. Please refresh.';
    try {
      await _service.setReservationState(reservation, status);
      await load();
      return null;
    } on DioException catch (e) {
      await load();
      final body = e.response?.data;
      if (body is Map) {
        final msg = body['message'] ?? body['error'];
        if (msg != null && msg.toString().trim().isNotEmpty) {
          return msg.toString().trim();
        }
      }
      return 'Unable to update booking (${e.response?.statusCode ?? 'network'}). Refresh and try again.';
    } catch (e) {
      await load();
      return 'Unable to update booking: $e';
    }
  }

  Future<List<LiveTableOption>> liveTables() => _service.fetchLiveTables();

  Future<bool> assignTableLive(String id, LiveTableOption table) async {
    final reservation = findReservation(id);
    if (reservation == null || reservation.startsAt.isEmpty) return false;
    try {
      await _service.editReservation(
        reservation,
        tableId: table.id,
        startsAt: reservation.startsAt,
        guests: reservation.guests,
        specialRequest: reservation.specialRequest,
      );
      await load();
      return true;
    } catch (_) {
      await load();
      return false;
    }
  }

  Future<bool> editReservationLive(
    String id, {
    required String tableId,
    required String startsAt,
    required int guests,
    required String specialRequest,
  }) async {
    final reservation = findReservation(id);
    if (reservation == null) return false;
    try {
      await _service.editReservation(
        reservation,
        tableId: tableId,
        startsAt: startsAt,
        guests: guests,
        specialRequest: specialRequest,
      );
      await load();
      return true;
    } catch (_) {
      await load();
      return false;
    }
  }

  // --- Dine-In & Synchronization Methods ---

  int get waitingForArrivalCount => reservations
      .where((r) => r.isToday && r.status == ReservationStatus.confirmed && r.arrivalStatus == ArrivalStatus.notArrived)
      .length;

  int get arrivedCount => reservations
      .where((r) => r.isToday && r.arrivalStatus == ArrivalStatus.arrived && r.status != ReservationStatus.completed)
      .length;

  int get checkedInCount => reservations
      .where((r) => r.isToday && (r.status == ReservationStatus.arrived || r.status == ReservationStatus.dining || r.status == ReservationStatus.ordering))
      .length;

  int get currentlyDiningCount => reservations
      .where((r) => r.isToday && (r.status == ReservationStatus.dining || r.status == ReservationStatus.ordering || r.status == ReservationStatus.arrived))
      .length;

  int get completedDineInCount => reservations
      .where((r) => r.status == ReservationStatus.completed)
      .length;

  int get occupiedTableCount => reservations
      .where((r) => r.tableStatus == TableStatus.occupied || r.status == ReservationStatus.dining || r.status == ReservationStatus.ordering)
      .map((r) => r.table)
      .toSet()
      .length;

  int get cleaningTableCount => reservations
      .where((r) => r.tableStatus == TableStatus.cleaning)
      .map((r) => r.table)
      .toSet()
      .length;

  Future<bool> toggleCustomerArrival(String id) async {
    final reservation = findReservation(id);
    if (reservation == null) return false;
    final arrived = reservation.arrivalStatus != ArrivalStatus.arrived;
    final isCorp = reservation.type == BookingType.corporate;
    try {
      await _service.setCustomerArrival(id, arrived, isCorporate: isCorp);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }

  void markCustomerArrived(String id) {
    unawaited(toggleCustomerArrival(id));
  }

  void customerCheckIn(String id) {
    final reservation = findReservation(id);
    if (reservation == null) return;
    final updated = reservation.copyWith(
      status: ReservationStatus.dining,
      arrivalStatus: ArrivalStatus.arrived,
      tableStatus: TableStatus.occupied,
      checkInTime: DateTime.now(),
    );
    updateReservation(updated, notificationEvent: 'customer_checked_in');
  }

  void customerCheckOut(String id) {
    final reservation = findReservation(id);
    if (reservation == null) return;
    final updated = reservation.copyWith(
      status: ReservationStatus.completed,
      tableStatus: TableStatus.cleaning,
      checkOutTime: DateTime.now(),
    );
    updateReservation(updated, notificationEvent: 'customer_checked_out');
  }

  void markTableCleaned(String tableIdOrName) {
    final cleanName = tableIdOrName.replaceAll('Table ', '').replaceAll('T', '');
    for (int i = 0; i < reservations.length; i++) {
      final r = reservations[i];
      final rTable = r.table.replaceAll('Table ', '').replaceAll('T', '');
      if (rTable == cleanName && r.tableStatus == TableStatus.cleaning) {
        final updated = r.copyWith(tableStatus: TableStatus.available);
        reservations = <Reservation>[...reservations]..[i] = updated;
      }
    }
    notifyListeners();
  }

  void updateFoodOrder(FoodOrder updated) {
    final index = foodOrders.indexWhere((item) => item.id == updated.id);
    if (index < 0) return;
    foodOrders = <FoodOrder>[...foodOrders]..[index] = updated;
    notifyListeners();
    unawaited(_service.updateFoodOrder(updated));
  }

  void setFoodOrderStatus(String id, OrderStatus status) {
    final order = findFoodOrder(id);
    if (order == null) return;
    final updated = order.copyWith(status: status);
    updateFoodOrder(updated);
    unawaited(
      _service.registerNotificationHook(updated.id, 'food_order_${status.name}'),
    );
  }

  void updateMenuItem(MenuItemModel current, MenuItemModel updated) {
    final index = menuItems.indexOf(current);
    if (index < 0) return;
    menuItems = <MenuItemModel>[...menuItems]..[index] = updated;
    notifyListeners();
    unawaited(_service.updateMenuItem(updated));
  }

  Future<bool> createMenuItem(Map<String, dynamic> body) async {
    final success = await _service.createMenuItem(body);
    if (success) {
      await load();
    }
    return success;
  }

  Future<bool> updateMenuItemFull(String itemId, Map<String, dynamic> body) async {
    final success = await _service.updateMenuItemFull(itemId, body);
    if (success) {
      await load();
    }
    return success;
  }

  Future<bool> deleteMenuItem(String itemId, int version) async {
    final success = await _service.deleteMenuItem(itemId, version);
    if (success) {
      await load();
    }
    return success;
  }

  Future<String?> uploadMenuImage(Uint8List bytes, String filename) {
    return _service.uploadMenuImage(bytes, filename);
  }
}
