import 'package:flutter/foundation.dart';

class SynchronizedBooking {
  SynchronizedBooking({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.tableNumber,
    required this.restaurantName,
    required this.bookingDate,
    required this.bookingTime,
    required this.guestCount,
    this.arrivalStatus = 'NOT_ARRIVED',
    this.bookingStatus = 'CONFIRMED',
    this.paymentStatus = 'PENDING',
    this.tableStatus = 'RESERVED',
    this.checkInTime,
    this.checkOutTime,
    this.arrivedAt,
    this.foodSubtotal = 760,
    this.taxAmount = 70,
    this.otherCharges = 30,
    this.discountAmount = 0,
    this.loyaltyDiscount = 0,
    this.earnedPoints = 84,
  });

  final String id;
  final String customerName;
  final String phone;
  final String tableNumber;
  final String restaurantName;
  final String bookingDate;
  final String bookingTime;
  final int guestCount;

  String arrivalStatus;
  String bookingStatus;
  String paymentStatus;
  String tableStatus;

  DateTime? checkInTime;
  DateTime? checkOutTime;
  DateTime? arrivedAt;

  int foodSubtotal;
  int taxAmount;
  int otherCharges;
  int discountAmount;
  int loyaltyDiscount;
  int earnedPoints;

  int get finalPayableAmount =>
      (foodSubtotal + taxAmount + otherCharges - discountAmount - loyaltyDiscount)
          .clamp(0, 999999);

  Duration get liveDuration {
    if (checkInTime == null) return Duration.zero;
    final end = checkOutTime ?? DateTime.now();
    return end.difference(checkInTime!);
  }

  String get formattedDuration {
    final d = liveDuration;
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}

class DineInSyncBridge extends ChangeNotifier {
  static final DineInSyncBridge instance = DineInSyncBridge._internal();
  DineInSyncBridge._internal();

  final Map<String, SynchronizedBooking> _bookings = {};
  final Map<String, String> _tableStatuses = {
    'T1': 'AVAILABLE',
    'T2': 'AVAILABLE',
    'T3': 'RESERVED',
    'T4': 'RESERVED',
    'T5': 'RESERVED',
    'T6': 'RESERVED',
    'T7': 'RESERVED',
    'T8': 'RESERVED',
    'T9': 'RESERVED',
    'T10': 'RESERVED',
    'T12': 'RESERVED',
  };


  List<SynchronizedBooking> get allBookings => _bookings.values.toList();

  SynchronizedBooking? getBooking(String id) => _bookings[id];

  SynchronizedBooking? get activeCustomerBooking =>
      _bookings.isEmpty ? null : _bookings.values.first;

  String getTableStatus(String tableNumber) {
    for (final b in _bookings.values) {
      if (b.tableNumber == tableNumber || b.tableNumber == 'Table $tableNumber') {
        if (b.bookingStatus == 'CHECKED_IN' || b.bookingStatus == 'DINING') {
          return 'OCCUPIED';
        }
        if (b.bookingStatus == 'COMPLETED' && b.tableStatus == 'CLEANING') {
          return 'CLEANING';
        }
      }
    }
    return _tableStatuses[tableNumber] ?? 'AVAILABLE';
  }

  // --- ACTIONS ---

  void markCustomerArrived(String bookingId) {
    final b = _bookings[bookingId];
    if (b != null && b.arrivalStatus == 'NOT_ARRIVED') {
      b.arrivalStatus = 'ARRIVED';
      b.arrivedAt = DateTime.now();
      notifyListeners();
    }
  }

  void customerCheckIn(String bookingId) {
    final b = _bookings[bookingId];
    if (b != null && b.arrivalStatus == 'ARRIVED') {
      b.bookingStatus = 'CHECKED_IN';
      b.tableStatus = 'OCCUPIED';
      b.checkInTime = DateTime.now();
      _tableStatuses[b.tableNumber] = 'OCCUPIED';
      notifyListeners();
    }
  }

  void updateFoodBill(String bookingId, {required int subtotal, int tax = 70, int other = 30}) {
    final b = _bookings[bookingId];
    if (b != null) {
      b.foodSubtotal = subtotal;
      b.taxAmount = tax;
      b.otherCharges = other;
      notifyListeners();
    }
  }

  void applyLoyaltyDiscount(String bookingId, int discount) {
    final b = _bookings[bookingId];
    if (b != null) {
      b.loyaltyDiscount = discount;
      notifyListeners();
    }
  }

  void finalizeBill(String bookingId) {
    final b = _bookings[bookingId];
    if (b != null) {
      b.bookingStatus = 'BILL_GENERATED';
      b.paymentStatus = 'PENDING';
      notifyListeners();
    }
  }

  void confirmPayment(String bookingId) {
    final b = _bookings[bookingId];
    if (b != null) {
      b.paymentStatus = 'PAID';
      b.bookingStatus = 'PAID';
      notifyListeners();
    }
  }

  void customerCheckOut(String bookingId) {
    final b = _bookings[bookingId];
    if (b != null && b.paymentStatus == 'PAID') {
      b.bookingStatus = 'COMPLETED';
      b.tableStatus = 'CLEANING';
      b.checkOutTime = DateTime.now();
      _tableStatuses[b.tableNumber] = 'CLEANING';
      notifyListeners();
    }
  }

  void markTableCleaned(String tableNumber) {
    final cleanNum = tableNumber.replaceAll('Table ', '').replaceAll('T', '');
    for (final b in _bookings.values) {
      final bNum = b.tableNumber.replaceAll('Table ', '').replaceAll('T', '');
      if (bNum == cleanNum) {
        b.tableStatus = 'AVAILABLE';
      }
    }
    _tableStatuses['T$cleanNum'] = 'AVAILABLE';
    _tableStatuses[tableNumber] = 'AVAILABLE';
    notifyListeners();
  }
}
