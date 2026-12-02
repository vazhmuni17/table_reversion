import '../../../models/app_models.dart';

String formatDiniTicketTokenNumber(int tokenNumber) =>
    tokenNumber.toString().padLeft(4, '0');

String formatDiniTicketCode(int tokenNumber) =>
    'DT-${formatDiniTicketTokenNumber(tokenNumber)}';


enum DiniTicketOrderStatus {
  waiting,
  preparing,
  ready,
  called,
  collected,
  completed,
  cancelled,
  noShow,
}

extension DiniTicketOrderStatusX on DiniTicketOrderStatus {
  String get label => switch (this) {
        DiniTicketOrderStatus.waiting => 'Waiting',
        DiniTicketOrderStatus.preparing => 'Preparing',
        DiniTicketOrderStatus.ready => 'Ready',
        DiniTicketOrderStatus.called => 'Called',
        DiniTicketOrderStatus.collected => 'Handed Over',
        DiniTicketOrderStatus.completed => 'Completed',
        DiniTicketOrderStatus.cancelled => 'Cancelled',
        DiniTicketOrderStatus.noShow => 'No Show',
      };

  bool get isHistory => switch (this) {
        DiniTicketOrderStatus.completed ||
        DiniTicketOrderStatus.cancelled ||
        DiniTicketOrderStatus.noShow => true,
        _ => false,
      };
}

enum DiniTicketCustomerStatus { notStarted, onTheWay, arrived }

extension DiniTicketCustomerStatusX on DiniTicketCustomerStatus {
  String get label => switch (this) {
        DiniTicketCustomerStatus.notStarted => 'Not started',
        DiniTicketCustomerStatus.onTheWay => 'On the way',
        DiniTicketCustomerStatus.arrived => 'Arrived',
      };
}

enum DiniTicketPaymentStatus { pending, paid, failed, refunded }

extension DiniTicketPaymentStatusX on DiniTicketPaymentStatus {
  String get label => switch (this) {
        DiniTicketPaymentStatus.pending => 'Pending',
        DiniTicketPaymentStatus.paid => 'Paid',
        DiniTicketPaymentStatus.failed => 'Failed',
        DiniTicketPaymentStatus.refunded => 'Refunded',
      };
}

class DiniTicketOrderItem {
  const DiniTicketOrderItem({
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

class DiniTicketOrder {
  const DiniTicketOrder({
    required this.id,
    this.version = 0,
    required this.tokenNumber,
    required this.customerName,
    required this.phone,
    required this.preBookTime,
    required this.orderedAt,
    required this.items,
    required this.amount,
    required this.status,
    required this.customerStatus,
    required this.paymentStatus,
    required this.qrCode,
    this.verified = false,
    this.completedAt,
    this.ticketStatus = 'WAITING',
    this.foodOrderId = '',
    this.foodOrderVersion = 0,
    this.foodOrderStatus = '',
    this.estimatedWaitMinutes = 0,
    this.orderNumber = '',
    this.issuedAt = '',
  });

  final String id;
  final int version;
  final int tokenNumber;
  final String customerName;
  final String phone;
  final String preBookTime;
  final String orderedAt;
  final List<DiniTicketOrderItem> items;
  final int amount;
  final DiniTicketOrderStatus status;
  final DiniTicketCustomerStatus customerStatus;
  final DiniTicketPaymentStatus paymentStatus;
  final String qrCode;
  final bool verified;
  final String? completedAt;
  final String ticketStatus;
  final String foodOrderId;
  final int foodOrderVersion;
  final String foodOrderStatus;
  final int estimatedWaitMinutes;
  final String orderNumber;
  /// ISO-8601 ticket creation timestamp from backend; used by history date filters.
  final String issuedAt;

  int get itemCount => items.fold(0, (count, item) => count + item.quantity);

  DiniTicketOrder copyWith({
    DiniTicketOrderStatus? status,
    DiniTicketCustomerStatus? customerStatus,
    DiniTicketPaymentStatus? paymentStatus,
    bool? verified,
    String? completedAt,
  }) {
    return DiniTicketOrder(
      id: id,
      version: version,
      tokenNumber: tokenNumber,
      customerName: customerName,
      phone: phone,
      preBookTime: preBookTime,
      orderedAt: orderedAt,
      items: items,
      amount: amount,
      status: status ?? this.status,
      customerStatus: customerStatus ?? this.customerStatus,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      qrCode: qrCode,
      verified: verified ?? this.verified,
      completedAt: completedAt ?? this.completedAt,
      ticketStatus: ticketStatus,
      foodOrderId: foodOrderId,
      foodOrderVersion: foodOrderVersion,
      foodOrderStatus: foodOrderStatus,
      estimatedWaitMinutes: estimatedWaitMinutes,
      orderNumber: orderNumber,
      issuedAt: issuedAt,
    );
  }
}

class DiniTicketSessionFood {
  const DiniTicketSessionFood({
    this.id = '',
    required this.name,
    required this.price,
    this.imageUrl = '',
    this.preparationTimeMinutes = 0,
    this.available = true,
  });

  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final int preparationTimeMinutes;
  final bool available;

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'imageUrl': imageUrl.isEmpty ? null : imageUrl,
        'preparationTimeMinutes': preparationTimeMinutes,
        'available': available,
      };

  factory DiniTicketSessionFood.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['price'];
    return DiniTicketSessionFood(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      price: rawPrice is num ? rawPrice.toDouble() : double.tryParse('$rawPrice') ?? 0,
      imageUrl: json['imageUrl']?.toString() ?? '',
      preparationTimeMinutes: (json['preparationTimeMinutes'] as num?)?.toInt() ?? 0,
      available: json['available'] != false,
    );
  }
}

class DiniTicketMenuEntry {
  const DiniTicketMenuEntry({
    required this.item,
    required this.diniTicketEnabled,
  });

  final MenuItemModel item;
  final bool diniTicketEnabled;

  DiniTicketMenuEntry copyWith({
    MenuItemModel? item,
    bool? diniTicketEnabled,
  }) {
    return DiniTicketMenuEntry(
      item: item ?? this.item,
      diniTicketEnabled: diniTicketEnabled ?? this.diniTicketEnabled,
    );
  }
}

class DiniTicketSettings {
  const DiniTicketSettings({
    required this.enabled,
    required this.preBookOpening,
    required this.preBookClosing,
    required this.serviceStart,
    required this.serviceEnd,
    required this.availableDays,
    required this.maxPreBookings,
    required this.maxActiveTokens,
    required this.averagePreparationMinutes,
    required this.automaticAcceptance,
  });

  final bool enabled;
  final String preBookOpening;
  final String preBookClosing;
  final String serviceStart;
  final String serviceEnd;
  final Set<int> availableDays;
  final int maxPreBookings;
  final int maxActiveTokens;
  final int averagePreparationMinutes;
  final bool automaticAcceptance;

  DiniTicketSettings copyWith({
    bool? enabled,
    String? preBookOpening,
    String? preBookClosing,
    String? serviceStart,
    String? serviceEnd,
    Set<int>? availableDays,
    int? maxPreBookings,
    int? maxActiveTokens,
    int? averagePreparationMinutes,
    bool? automaticAcceptance,
  }) {
    return DiniTicketSettings(
      enabled: enabled ?? this.enabled,
      preBookOpening: preBookOpening ?? this.preBookOpening,
      preBookClosing: preBookClosing ?? this.preBookClosing,
      serviceStart: serviceStart ?? this.serviceStart,
      serviceEnd: serviceEnd ?? this.serviceEnd,
      availableDays: availableDays ?? this.availableDays,
      maxPreBookings: maxPreBookings ?? this.maxPreBookings,
      maxActiveTokens: maxActiveTokens ?? this.maxActiveTokens,
      averagePreparationMinutes:
          averagePreparationMinutes ?? this.averagePreparationMinutes,
      automaticAcceptance: automaticAcceptance ?? this.automaticAcceptance,
    );
  }
}

class DiniTicketSnapshot {
  const DiniTicketSnapshot({
    required this.currentToken,
    required this.waitingCount,
    required this.preparingCount,
    required this.readyCount,
    required this.completedTodayCount,
    required this.orders,
    required this.menu,
    required this.settings,
  });

  final int currentToken;
  final int waitingCount;
  final int preparingCount;
  final int readyCount;
  final int completedTodayCount;
  final List<DiniTicketOrder> orders;
  final List<DiniTicketMenuEntry> menu;
  final DiniTicketSettings settings;
}
