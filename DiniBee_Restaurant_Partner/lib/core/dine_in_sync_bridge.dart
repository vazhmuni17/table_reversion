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
  DineInSyncBridge._internal() {
    _initDefaultBookings();
  }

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

  void _initDefaultBookings() {
    final defaultBooking = SynchronizedBooking(
      id: '#DB4582',
      customerName: 'Rahul Kumar',
      phone: '+91 98765 43210',
      tableNumber: 'T12',
      restaurantName: 'The Golden Fork',
      bookingDate: 'Today',
      bookingTime: '7:18 PM',
      guestCount: 2,
      arrivalStatus: 'NOT_ARRIVED',
      bookingStatus: 'CONFIRMED',
      paymentStatus: 'PENDING',
      tableStatus: 'RESERVED',
    );
    _bookings[defaultBooking.id] = defaultBooking;

    final booking2 = SynchronizedBooking(
      id: '#RB2043',
      customerName: 'Priya Sharma',
      phone: '+91 98765 41001',
      tableNumber: 'T08',
      restaurantName: 'The Golden Fork',
      bookingDate: 'Today',
      bookingTime: '1:00 PM',
      guestCount: 3,
      arrivalStatus: 'ARRIVED',
      bookingStatus: 'CHECKED_IN',
      paymentStatus: 'PENDING',
      tableStatus: 'OCCUPIED',
      checkInTime: DateTime.now().subtract(const Duration(minutes: 15, seconds: 20)),
      arrivedAt: DateTime.now().subtract(const Duration(minutes: 20)),
    );
    _bookings[booking2.id] = booking2;

    final booking3 = SynchronizedBooking(
      id: '#RB2046',
      customerName: 'Arjun Mehta',
      phone: '+91 98765 99887',
      tableNumber: 'T05',
      restaurantName: 'The Golden Fork',
      bookingDate: 'Today',
      bookingTime: '5:00 PM',
      guestCount: 2,
      arrivalStatus: 'ARRIVED',
      bookingStatus: 'DINING',
      paymentStatus: 'PENDING',
      tableStatus: 'OCCUPIED',
      checkInTime: DateTime.now().subtract(const Duration(hours: 1, minutes: 24, seconds: 36)),
      arrivedAt: DateTime.now().subtract(const Duration(hours: 1, minutes: 30)),
    );
    _bookings[booking3.id] = booking3;
  }

  List<SynchronizedBooking> get allBookings => _bookings.values.toList();

  SynchronizedBooking? getBooking(String id) => _bookings[id];

  SynchronizedBooking get activeCustomerBooking =>
      _bookings['#DB4582'] ?? _bookings.values.first;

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

  void setTableStatus(String tableNumber, String status) {
    _tableStatuses[tableNumber] = status;
    final cleanNum = tableNumber.replaceAll('Table ', '').replaceAll('T', '');
    _tableStatuses['T$cleanNum'] = status;
    for (final b in _bookings.values) {
      final bNum = b.tableNumber.replaceAll('Table ', '').replaceAll('T', '');
      if (bNum == cleanNum) {
        b.tableStatus = status;
      }
    }
    notifyListeners();
  }

  void markTableCleaned(String tableNumber) {
    setTableStatus(tableNumber, 'AVAILABLE');
  }
}
