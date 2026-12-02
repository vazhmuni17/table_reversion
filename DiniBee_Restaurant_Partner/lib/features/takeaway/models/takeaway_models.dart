enum TakeawayOrderType { regular, onTheWay }

extension TakeawayOrderTypeX on TakeawayOrderType {
  String get label => switch (this) {
        TakeawayOrderType.regular => 'Regular',
        TakeawayOrderType.onTheWay => 'On the Way',
      };
}

enum TakeawayWorkflowStatus {
  newOrder,
  confirmed,
  waitingForCustomer,
  preparing,
  ready,
  pickedUp,
  completed,
  rejected,
  cancelled,
}

extension TakeawayWorkflowStatusX on TakeawayWorkflowStatus {
  String get label => switch (this) {
        TakeawayWorkflowStatus.newOrder => 'New',
        TakeawayWorkflowStatus.confirmed => 'Confirmed',
        TakeawayWorkflowStatus.waitingForCustomer => 'Waiting',
        TakeawayWorkflowStatus.preparing => 'Preparing',
        TakeawayWorkflowStatus.ready => 'Ready',
        TakeawayWorkflowStatus.pickedUp => 'Picked Up',
        TakeawayWorkflowStatus.completed => 'Completed',
        TakeawayWorkflowStatus.rejected => 'Rejected',
        TakeawayWorkflowStatus.cancelled => 'Cancelled',
      };

  bool get isFinished => switch (this) {
        TakeawayWorkflowStatus.completed ||
        TakeawayWorkflowStatus.rejected ||
        TakeawayWorkflowStatus.cancelled => true,
        _ => false,
      };
}

enum CustomerJourneyStatus { notStarted, leavingNow, onTheWay, nearby, arrived }

extension CustomerJourneyStatusX on CustomerJourneyStatus {
  String get label => switch (this) {
        CustomerJourneyStatus.notStarted => 'Not Started',
        CustomerJourneyStatus.leavingNow => 'Leaving Now',
        CustomerJourneyStatus.onTheWay => 'On the Way',
        CustomerJourneyStatus.nearby => 'Nearby',
        CustomerJourneyStatus.arrived => 'Arrived',
      };
}

enum TakeawayPaymentStatus { pending, paid, failed, refunded }

extension TakeawayPaymentStatusX on TakeawayPaymentStatus {
  String get label => switch (this) {
        TakeawayPaymentStatus.pending => 'Pending',
        TakeawayPaymentStatus.paid => 'Paid',
        TakeawayPaymentStatus.failed => 'Failed',
        TakeawayPaymentStatus.refunded => 'Refunded',
      };
}

class TakeawayLineItem {
  const TakeawayLineItem({
    required this.name,
    required this.quantity,
    required this.price,
    required this.asset,
  });

  final String name;
  final int quantity;
  final int price;
  final String asset;

  int get total => quantity * price;
}

class TakeawayDashboardSummary {
  const TakeawayDashboardSummary({
    required this.totalOrdersToday,
    required this.onTheWayTotal,
    required this.newOrders,
    required this.leavingNow,
    required this.preparing,
    required this.nearby,
    required this.arrived,
    required this.ready,
    required this.completedToday,
  });

  final int totalOrdersToday;
  final int onTheWayTotal;
  final int newOrders;
  final int leavingNow;
  final int preparing;
  final int nearby;
  final int arrived;
  final int ready;
  final int completedToday;
}

class TakeawayOrderModel {
  factory TakeawayOrderModel.fromJson(Map<String, dynamic> json) {
    final order = _map(json['order']);
    final tracking = _map(json['tracking']);
    final items = (order['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) {
          final value = Map<String, dynamic>.from(item);
          return TakeawayLineItem(
            name: _string(value['itemName'] ?? value['name']),
            quantity: _int(value['quantity'], fallback: 1),
            price: _int(value['unitPrice'] ?? value['baseUnitPrice']),
            asset: _string(value['asset'] ?? value['imageUrl']),
          );
        })
        .toList(growable: false);
    final distance = _double(tracking['distanceKm']);

    int eta = _int(tracking['estimatedArrivalMinutes']);
    if (eta == 0 && tracking['estimatedArrival'] != null) {
      try {
        final arrival = DateTime.parse(tracking['estimatedArrival'].toString());
        final diff = arrival.difference(DateTime.now()).inMinutes;
        eta = diff > 0 ? diff : 0;
      } catch (_) {}
    }

    return TakeawayOrderModel(
      id: _string(json['id']),
      orderNumber: _string(json['orderNumber']),
      version: _int(json['version']),
      customer: _string(json['customerName'] ?? order['orderNumber'] ?? json['orderNumber'] ?? 'Customer'),
      phone: _string(json['customerPhone']),
      type: tracking.isEmpty ? TakeawayOrderType.regular : TakeawayOrderType.onTheWay,
      status: _workflowStatus(json['status']),
      journeyStatus: _journeyStatus(tracking, distance),
      paymentStatus: _paymentStatus(json['paymentStatus']),
      items: items,
      total: _int(order['total'] ?? json['total']),
      orderTime: _string(json['pickupTime'] ?? order['createdAt']),
      destination: _string(json['destination'] ?? order['specialInstructions']),
      distanceKm: distance,
      etaMinutes: eta,
      qrCode: _string(json['pickupCode']),
      verified: json['collectedAt'] != null,
      completedTime: _nullableString(json['collectedAt']),
    );
  }

  const TakeawayOrderModel({
    required this.id,
    required this.orderNumber,
    this.version = 0,
    required this.customer,
    required this.phone,
    required this.type,
    required this.status,
    required this.journeyStatus,
    required this.paymentStatus,
    required this.items,
    required this.total,
    required this.orderTime,
    required this.destination,
    required this.distanceKm,
    required this.etaMinutes,
    required this.qrCode,
    this.verified = false,
    this.completedTime,
  });

  final String id;
  final String orderNumber;
  final int version;
  final String customer;
  final String phone;
  final TakeawayOrderType type;
  final TakeawayWorkflowStatus status;
  final CustomerJourneyStatus journeyStatus;
  final TakeawayPaymentStatus paymentStatus;
  final List<TakeawayLineItem> items;
  final int total;
  final String orderTime;
  final String destination;
  final double distanceKm;
  final int etaMinutes;
  final String qrCode;
  final bool verified;
  final String? completedTime;

  static Map<String, dynamic> _map(Object? value) => value is Map
      ? Map<String, dynamic>.from(value)
      : <String, dynamic>{};

  static String _string(Object? value) => value?.toString() ?? '';

  static String? _nullableString(Object? value) => value?.toString();

  static int _int(Object? value, {int fallback = 0}) {
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double _double(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static TakeawayWorkflowStatus _workflowStatus(Object? value) {
    return switch (value?.toString().toUpperCase()) {
      'ACCEPTED' => TakeawayWorkflowStatus.confirmed,
      'PREPARING' => TakeawayWorkflowStatus.preparing,
      'READY_FOR_PICKUP' => TakeawayWorkflowStatus.ready,
      'COLLECTED' => TakeawayWorkflowStatus.completed,
      'COMPLETED' => TakeawayWorkflowStatus.completed,
      'REJECTED' => TakeawayWorkflowStatus.rejected,
      'CANCELLED' => TakeawayWorkflowStatus.cancelled,
      _ => TakeawayWorkflowStatus.newOrder,
    };
  }

  static CustomerJourneyStatus _journeyStatus(
    Map<String, dynamic> tracking,
    double distance,
  ) {
    if (tracking.isEmpty) return CustomerJourneyStatus.notStarted;
    if (distance <= 0) return CustomerJourneyStatus.arrived;
    if (distance < 1) return CustomerJourneyStatus.nearby;
    return CustomerJourneyStatus.onTheWay;
  }

  static TakeawayPaymentStatus _paymentStatus(Object? value) {
    return switch (value?.toString().toUpperCase()) {
      'PAID' => TakeawayPaymentStatus.paid,
      'REFUNDED' => TakeawayPaymentStatus.refunded,
      'FAILED' => TakeawayPaymentStatus.failed,
      _ => TakeawayPaymentStatus.pending,
    };
  }

  int get itemCount => items.fold(0, (count, item) => count + item.quantity);

  String get distanceLabel {
    if (distanceKm <= 0) return 'Arrived';
    if (distanceKm < 1) return '${(distanceKm * 1000).round()} m';
    return '${distanceKm.toStringAsFixed(1)} km';
  }

  TakeawayOrderModel copyWith({
    int? version,
    TakeawayWorkflowStatus? status,
    CustomerJourneyStatus? journeyStatus,
    TakeawayPaymentStatus? paymentStatus,
    double? distanceKm,
    int? etaMinutes,
    bool? verified,
    String? completedTime,
  }) {
    return TakeawayOrderModel(
      id: id,
      orderNumber: orderNumber,
      version: version ?? this.version,
      customer: customer,
      phone: phone,
      type: type,
      status: status ?? this.status,
      journeyStatus: journeyStatus ?? this.journeyStatus,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      items: items,
      total: total,
      orderTime: orderTime,
      destination: destination,
      distanceKm: distanceKm ?? this.distanceKm,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      qrCode: qrCode,
      verified: verified ?? this.verified,
      completedTime: completedTime ?? this.completedTime,
    );
  }
}
