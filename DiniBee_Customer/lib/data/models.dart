import 'package:flutter/material.dart';

class CuisineChoice {
  const CuisineChoice({
    required this.name,
    required this.image,
    this.icon,
  });

  final String name;
  final String image;
  final IconData? icon;
}

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.cuisine,
    required this.diningStyle,
    required this.rating,
    required this.reviewCount,
    required this.waitTime,
    required this.distance,
    required this.priceLevel,
    required this.image,
    this.logoImage = '',
    this.coverImage = '',
    this.restaurantType = '',
    this.address = '',
    this.city = '',
    this.openingTime = '',
    this.closingTime = '',
    this.closedToday = false,
  });

  final String id;
  final String name;
  final String cuisine;
  final String diningStyle;
  final double rating;
  final int reviewCount;
  final String waitTime;
  final String distance;
  final String priceLevel;
  final String image;
  final String logoImage;
  final String coverImage;
  final String restaurantType;
  final String address;
  final String city;
  final String openingTime;
  final String closingTime;
  final bool closedToday;
}

class Dish {
  const Dish({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.image,
    this.badge,
    this.category = 'All',
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final String image;
  final String? badge;
  final String category;
}

class BookingSummary {
  const BookingSummary({
    required this.id,
    required this.restaurant,
    required this.date,
    required this.time,
    required this.guests,
    required this.table,
    required this.status,
    this.type = 'REGULAR',
    this.foodOrderId = '',
    this.cancellationAllowed = false,
    this.cancellationDeadline,
  });

  final String id;
  final Restaurant restaurant;
  final String date;
  final String time;
  final int guests;
  final String table;
  final String status;
  final String type;
  final String foodOrderId;
  final bool cancellationAllowed;
  final DateTime? cancellationDeadline;

  bool get canCancelNow => cancellationAllowed &&
      cancellationDeadline != null &&
      DateTime.now().toUtc().isBefore(cancellationDeadline!.toUtc());
}

class BookingDraftState extends ChangeNotifier {
  static final BookingDraftState instance = BookingDraftState._internal();
  BookingDraftState._internal();

  Restaurant? restaurant; // Added restaurant field

  String selectedDate = '';
  String selectedTime = '';
  int guests = 2;
  int selectedTable = 5;
  String selectedFloor = 'Ground Floor';
  String seatingType = 'Indoor';
  String specialRequest = '';
  bool isMembershipMember = false;

  String? selectedTableId;
  String? selectedStartsAtIso;
  DateTime? selectedDateDateTime;
  final Map<Dish, int> preOrderItems = <Dish, int>{};
  String? lastCreatedReservationId;
  double lastPaidAmount = 0.0;

  bool get hasPreOrder => preOrderItems.isNotEmpty;
  double get preOrderSubtotal => preOrderItems.entries.fold(0.0, (sum, e) => sum + (e.key.price * e.value));

  String get guestsText => '$guests Guest${guests > 1 ? "s" : ""}';
  String get tableText => 'Table $selectedTable ($seatingType)';
  String get tableHeaderMetaText => 'Table $selectedTable · $seatingType';
  String get dateTimeText => '$selectedDate, $selectedTime';

  void _safeNotify() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  void setPreOrder(Map<Dish, int> items) {
    preOrderItems.clear();
    preOrderItems.addAll(items);
    _safeNotify();
  }

  void clearPreOrder() {
    preOrderItems.clear();
    _safeNotify();
  }

  void toggleMembership(bool isMember) {
    if (isMembershipMember != isMember) {
      isMembershipMember = isMember;
      _safeNotify();
    }
  }

  void updateGuests(int newCount) {
    if (guests != newCount) {
      guests = newCount;
      _safeNotify();
    }
  }

  void updateTable(int tableNum, {String? floor, String? seating, String? tableId}) {
    final changed = selectedTable != tableNum ||
        (floor != null && selectedFloor != floor) ||
        (seating != null && seatingType != seating) ||
        (tableId != null && selectedTableId != tableId);

    selectedTable = tableNum;
    if (floor != null) selectedFloor = floor;
    if (seating != null) seatingType = seating;
    if (tableId != null) selectedTableId = tableId;

    if (changed) {
      _safeNotify();
    }
  }

  void updateDateTime(String date, String time, {String? startsAtIso, DateTime? dateTime}) {
    final changed = selectedDate != date ||
        selectedTime != time ||
        (startsAtIso != null && selectedStartsAtIso != startsAtIso) ||
        (dateTime != null && selectedDateDateTime != dateTime);

    final slotChanged = selectedDate != date || selectedTime != time ||
        (startsAtIso != null && selectedStartsAtIso != startsAtIso);
    selectedDate = date;
    selectedTime = time;
    if (startsAtIso != null) selectedStartsAtIso = startsAtIso;
    if (dateTime != null) selectedDateDateTime = dateTime;
    // A table allocation is valid only for the slot it was selected for.
    // Never carry a stale table into a newly selected date/time.
    if (slotChanged) selectedTableId = null;

    if (changed) {
      _safeNotify();
    }
  }
}
