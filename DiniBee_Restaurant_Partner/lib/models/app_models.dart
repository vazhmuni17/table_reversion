import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/business_service.dart';

enum BookingType { regular, group, corporate }

extension BookingTypeX on BookingType {
  String get label => switch (this) {
        BookingType.regular => 'Regular',
        BookingType.group => 'Group',
        BookingType.corporate => 'Corporate',
      };

  String get backendValue => name.toUpperCase();

  IconData get icon => switch (this) {
        BookingType.regular => Icons.person_outline_rounded,
        BookingType.group => Icons.groups_2_outlined,
        BookingType.corporate => Icons.business_outlined,
      };

  Color get color => switch (this) {
        BookingType.regular => AppColors.info,
        BookingType.group => AppColors.warning,
        BookingType.corporate => AppColors.purple,
      };
}

enum ReservationStatus {
  pending,
  confirmed,
  arrived,
  ordering,
  dining,
  completed,
  cancelled,
  noShow,
}

extension ReservationStatusX on ReservationStatus {
  String get label => switch (this) {
        ReservationStatus.pending => 'Pending',
        ReservationStatus.confirmed => 'Confirmed',
        ReservationStatus.arrived => 'Arrived',
        ReservationStatus.ordering => 'Ordering',
        ReservationStatus.dining => 'Dining',
        ReservationStatus.completed => 'Completed',
        ReservationStatus.cancelled => 'Cancelled',
        ReservationStatus.noShow => 'No Show',
      };

  Color get color => switch (this) {
        ReservationStatus.pending || ReservationStatus.ordering =>
          AppColors.warning,
        ReservationStatus.confirmed || ReservationStatus.completed =>
          AppColors.success,
        ReservationStatus.arrived || ReservationStatus.dining => AppColors.info,
        ReservationStatus.cancelled => AppColors.danger,
        ReservationStatus.noShow => const Color(0xFF9F3A38),
      };

  Color get background => switch (this) {
        ReservationStatus.pending || ReservationStatus.ordering =>
          AppColors.warningSoft,
        ReservationStatus.confirmed || ReservationStatus.completed =>
          AppColors.successSoft,
        ReservationStatus.arrived || ReservationStatus.dining =>
          AppColors.infoSoft,
        ReservationStatus.cancelled => AppColors.dangerSoft,
        ReservationStatus.noShow => const Color(0xFFFCE8E6),
      };

  IconData get icon => switch (this) {
        ReservationStatus.pending => Icons.schedule_outlined,
        ReservationStatus.confirmed => Icons.event_available_outlined,
        ReservationStatus.arrived => Icons.login_rounded,
        ReservationStatus.ordering => Icons.restaurant_menu_outlined,
        ReservationStatus.dining => Icons.restaurant_outlined,
        ReservationStatus.completed => Icons.task_alt_rounded,
        ReservationStatus.cancelled => Icons.cancel_outlined,
        ReservationStatus.noShow => Icons.person_off_outlined,
      };

  bool get isClosed => switch (this) {
        ReservationStatus.completed ||
        ReservationStatus.cancelled ||
        ReservationStatus.noShow => true,
        _ => false,
      };
}

enum BookingPaymentStatus {
  pending,
  partiallyPaid,
  paid,
  failed,
  refunded,
  invoiceDue,
}

extension BookingPaymentStatusX on BookingPaymentStatus {
  String get label => switch (this) {
        BookingPaymentStatus.pending => 'Pending',
        BookingPaymentStatus.partiallyPaid => 'Partially Paid',
        BookingPaymentStatus.paid => 'Paid',
        BookingPaymentStatus.failed => 'Failed',
        BookingPaymentStatus.refunded => 'Refunded',
        BookingPaymentStatus.invoiceDue => 'Invoice Due',
      };

  Color get color => switch (this) {
        BookingPaymentStatus.paid => AppColors.success,
        BookingPaymentStatus.pending ||
        BookingPaymentStatus.partiallyPaid ||
        BookingPaymentStatus.invoiceDue => AppColors.warning,
        BookingPaymentStatus.failed => AppColors.danger,
        BookingPaymentStatus.refunded => AppColors.body,
      };

  Color get background => color.withValues(alpha: 0.10);
}

enum ArrivalStatus {
  notArrived,
  arrived,
}

extension ArrivalStatusX on ArrivalStatus {
  String get label => switch (this) {
        ArrivalStatus.notArrived => 'Not Arrived',
        ArrivalStatus.arrived => 'Arrived',
      };

  String get backendValue => switch (this) {
        ArrivalStatus.notArrived => 'NOT_ARRIVED',
        ArrivalStatus.arrived => 'ARRIVED',
      };

  Color get color => switch (this) {
        ArrivalStatus.notArrived => AppColors.body,
        ArrivalStatus.arrived => AppColors.success,
      };

  Color get background => color.withValues(alpha: 0.12);
}

enum TableStatus {
  available,
  reserved,
  occupied,
  cleaning,
  disabled,
}

extension TableStatusX on TableStatus {
  String get label => switch (this) {
        TableStatus.available => 'Available',
        TableStatus.reserved => 'Reserved',
        TableStatus.occupied => 'Occupied',
        TableStatus.cleaning => 'Cleaning',
        TableStatus.disabled => 'Disabled',
      };

  Color get color => switch (this) {
        TableStatus.available => AppColors.success,
        TableStatus.reserved => AppColors.warning,
        TableStatus.occupied => const Color(0xFF5A5C64),
        TableStatus.cleaning => const Color(0xFFE65100),
        TableStatus.disabled => AppColors.danger,
      };

  Color get background => color.withValues(alpha: 0.12);
}

class Reservation {
  const Reservation({
    this.id = '#RES0000',
    this.backendVersion = 0,
    this.tableId = '',
    this.startsAt = '',
    required this.name,
    this.phone = '',
    this.email = '',
    this.date = '',
    required this.time,
    required this.guests,
    required this.table,
    this.area = 'Main Dining',
    this.type = BookingType.regular,
    this.status = ReservationStatus.pending,
    this.arrivalStatus = ArrivalStatus.notArrived,
    this.paymentStatus = BookingPaymentStatus.pending,
    this.paymentAmount = 0,
    this.specialRequest = '',
    this.preOrderItems = const <OrderLineItem>[],
    this.isToday = false,
    this.joinedCount = 0,
    this.ordersSubmitted = 0,
    this.budget = 0,
    this.budgetUsed = 0,
    this.billingMethod = 'Pay at Restaurant',
    this.event = '',
    this.recurring = '',
    this.checkInTime,
    this.checkOutTime,
    this.arrivedAt,
    this.tableStatus = TableStatus.reserved,
    this.foodSubtotal = 0,
    this.taxAmount = 0,
    this.otherCharges = 0,
    this.discountAmount = 0,
    this.loyaltyDiscount = 0,
    this.earnedPoints = 0,
  });

  final String id;
  final int backendVersion;
  final String tableId;
  final String startsAt;
  final String name;
  final String phone;
  final String email;
  final String date;
  final String time;
  final int guests;
  final String table;
  final String area;
  final BookingType type;
  final ReservationStatus status;
  final ArrivalStatus arrivalStatus;
  final BookingPaymentStatus paymentStatus;
  final int paymentAmount;
  final String specialRequest;
  final List<OrderLineItem> preOrderItems;
  final bool isToday;
  final int joinedCount;
  final int ordersSubmitted;
  final int budget;
  final int budgetUsed;
  final String billingMethod;
  final String event;
  final String recurring;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final DateTime? arrivedAt;
  final TableStatus tableStatus;
  final int foodSubtotal;
  final int taxAmount;
  final int otherCharges;
  final int discountAmount;
  final int loyaltyDiscount;
  final int earnedPoints;

  int get budgetRemaining => (budget - budgetUsed).clamp(0, budget).toInt();
  int get finalPayableAmount => (foodSubtotal + taxAmount + otherCharges - discountAmount - loyaltyDiscount).clamp(0, 999999);

  Duration get diningDuration {
    if (checkInTime == null) return Duration.zero;
    final end = checkOutTime ?? DateTime.now();
    return end.difference(checkInTime!);
  }

  String get formattedDuration {
    final d = diningDuration;
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  Reservation copyWith({
    int? backendVersion,
    String? tableId,
    String? startsAt,
    String? table,
    String? area,
    ReservationStatus? status,
    ArrivalStatus? arrivalStatus,
    BookingPaymentStatus? paymentStatus,
    int? paymentAmount,
    List<OrderLineItem>? preOrderItems,
    int? joinedCount,
    int? ordersSubmitted,
    int? budgetUsed,
    DateTime? checkInTime,
    DateTime? checkOutTime,
    DateTime? arrivedAt,
    TableStatus? tableStatus,
    int? foodSubtotal,
    int? taxAmount,
    int? otherCharges,
    int? discountAmount,
    int? loyaltyDiscount,
    int? earnedPoints,
  }) {
    return Reservation(
      id: id,
      backendVersion: backendVersion ?? this.backendVersion,
      tableId: tableId ?? this.tableId,
      startsAt: startsAt ?? this.startsAt,
      name: name,
      phone: phone,
      email: email,
      date: date,
      time: time,
      guests: guests,
      table: table ?? this.table,
      area: area ?? this.area,
      type: type,
      status: status ?? this.status,
      arrivalStatus: arrivalStatus ?? this.arrivalStatus,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentAmount: paymentAmount ?? this.paymentAmount,
      specialRequest: specialRequest,
      preOrderItems: preOrderItems ?? this.preOrderItems,
      isToday: isToday,
      joinedCount: joinedCount ?? this.joinedCount,
      ordersSubmitted: ordersSubmitted ?? this.ordersSubmitted,
      budget: budget,
      budgetUsed: budgetUsed ?? this.budgetUsed,
      billingMethod: billingMethod,
      event: event,
      recurring: recurring,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      arrivedAt: arrivedAt ?? this.arrivedAt,
      tableStatus: tableStatus ?? this.tableStatus,
      foodSubtotal: foodSubtotal ?? this.foodSubtotal,
      taxAmount: taxAmount ?? this.taxAmount,
      otherCharges: otherCharges ?? this.otherCharges,
      discountAmount: discountAmount ?? this.discountAmount,
      loyaltyDiscount: loyaltyDiscount ?? this.loyaltyDiscount,
      earnedPoints: earnedPoints ?? this.earnedPoints,
    );
  }
}

class OrderLineItem {
  const OrderLineItem({
    required this.name,
    required this.quantity,
    required this.price,
    this.asset = '',
    this.owner = '',
    this.instructions = '',
  });

  final String name;
  final int quantity;
  final int price;
  final String asset;
  final String owner;
  final String instructions;

  int get total => quantity * price;
}

class BookingMember {
  const BookingMember({
    required this.name,
    required this.role,
    required this.invitationStatus,
    required this.orderStatus,
    required this.amount,
    this.department = '',
    this.attendance = 'Expected',
  });

  final String name;
  final String role;
  final String invitationStatus;
  final String orderStatus;
  final int amount;
  final String department;
  final String attendance;
}

enum MenuAvailability { available, unavailable, outOfStock }

extension MenuAvailabilityX on MenuAvailability {
  String get label => switch (this) {
        MenuAvailability.available => 'Available',
        MenuAvailability.unavailable => 'Unavailable',
        MenuAvailability.outOfStock => 'Out of Stock',
      };

  Color get color => switch (this) {
        MenuAvailability.available => AppColors.success,
        MenuAvailability.unavailable => AppColors.warning,
        MenuAvailability.outOfStock => AppColors.danger,
      };
}

class MenuItemModel {
  const MenuItemModel({
    this.id,
    this.version = 0,
    required this.name,
    this.categoryId,
    required this.category,
    required this.description,
    required this.price,
    this.discountPrice,
    required this.asset,
    this.imageUrl,
    required this.availability,
    this.foodType = 'VEG',
    this.spiceLevel = 'MEDIUM',
    this.preparationTimeMinutes = 15,
    this.services = const <BusinessService>{
      BusinessService.dineIn,
      BusinessService.takeaway,
      BusinessService.diniTicket,
    },
  });

  final String? id;
  final int version;
  final String name;
  final String? categoryId;
  final String category;
  final String description;
  final int price;
  final int? discountPrice;
  final String asset;
  final String? imageUrl;
  final MenuAvailability availability;
  final String foodType;
  final String spiceLevel;
  final int preparationTimeMinutes;
  final Set<BusinessService> services;

  bool availableFor(BusinessService service) => services.contains(service);

  MenuItemModel copyWith({
    String? id,
    int? version,
    String? name,
    String? categoryId,
    String? category,
    String? description,
    int? price,
    int? discountPrice,
    String? asset,
    String? imageUrl,
    MenuAvailability? availability,
    String? foodType,
    String? spiceLevel,
    int? preparationTimeMinutes,
    Set<BusinessService>? services,
  }) =>
      MenuItemModel(
        id: id ?? this.id,
        version: version ?? this.version,
        name: name ?? this.name,
        categoryId: categoryId ?? this.categoryId,
        category: category ?? this.category,
        description: description ?? this.description,
        price: price ?? this.price,
        discountPrice: discountPrice ?? this.discountPrice,
        asset: asset ?? this.asset,
        imageUrl: imageUrl ?? this.imageUrl,
        availability: availability ?? this.availability,
        foodType: foodType ?? this.foodType,
        spiceLevel: spiceLevel ?? this.spiceLevel,
        preparationTimeMinutes:
            preparationTimeMinutes ?? this.preparationTimeMinutes,
        services: services ?? this.services,
      );
}

enum OrderStatus {
  newOrder,
  accepted,
  pending,
  preparing,
  ready,
  served,
  completed,
}

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.newOrder => 'New',
        OrderStatus.accepted => 'Accepted',
        OrderStatus.pending => 'Pending',
        OrderStatus.preparing => 'Preparing',
        OrderStatus.ready => 'Ready',
        OrderStatus.served => 'Served',
        OrderStatus.completed => 'Completed',
      };

  Color get color => switch (this) {
        OrderStatus.newOrder => AppColors.info,
        OrderStatus.accepted || OrderStatus.pending => AppColors.warning,
        OrderStatus.preparing => const Color(0xFF2563EB),
        OrderStatus.ready || OrderStatus.served => AppColors.success,
        OrderStatus.completed => AppColors.body,
      };

  Color get background => color.withValues(alpha: 0.10);
}

class FoodOrder {
  const FoodOrder({
    required this.id,
    required this.customer,
    required this.time,
    required this.table,
    required this.guests,
    required this.itemCount,
    required this.total,
    required this.status,
    this.assets = const <String>[],
    this.bookingType = BookingType.regular,
    this.bookingId = '',
    this.paymentStatus = BookingPaymentStatus.pending,
    this.specialInstructions = '',
    this.customerPhone = '',
    this.items = const <OrderLineItem>[],
  });

  final String id;
  final String customer;
  final String time;
  final String table;
  final int guests;
  final int itemCount;
  final int total;
  final OrderStatus status;
  final List<String> assets;
  final BookingType bookingType;
  final String bookingId;
  final BookingPaymentStatus paymentStatus;
  final String specialInstructions;
  final String customerPhone;
  final List<OrderLineItem> items;

  FoodOrder copyWith({OrderStatus? status}) => FoodOrder(
        id: id,
        customer: customer,
        time: time,
        table: table,
        guests: guests,
        itemCount: itemCount,
        total: total,
        status: status ?? this.status,
        assets: assets,
        bookingType: bookingType,
        bookingId: bookingId,
        paymentStatus: paymentStatus,
        specialInstructions: specialInstructions,
        customerPhone: customerPhone,
        items: items,
      );
}

class MenuCategory {
  const MenuCategory({
    required this.name,
    required this.itemCount,
    required this.asset,
    this.active = true,
  });

  final String name;
  final int itemCount;
  final String asset;
  final bool active;
}
