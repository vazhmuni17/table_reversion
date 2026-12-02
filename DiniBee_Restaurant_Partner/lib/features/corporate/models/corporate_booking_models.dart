import 'dart:convert';

class CorporateBookingModel {
  const CorporateBookingModel({
    required this.id,
    required this.bookingNumber,
    required this.customerId,
    required this.customerName,
    required this.restaurantId,
    required this.restaurantName,
    this.restaurantAddress = '',
    this.restaurantPhone = '',
    required this.companyName,
    required this.contactPerson,
    required this.contactEmail,
    required this.contactPhone,
    required this.eventType,
    required this.eventDate,
    required this.startTime,
    required this.guestCount,
    required this.estimatedBudget,
    this.additionalRequirements,
    required this.status,
    this.changeRequestNotes,
    this.rejectionReason,
    this.advancePaidAmount = 0.0,
    this.paymentReference,
    this.createdAt,
    this.updatedAt,
    this.currentQuotation,
    this.quotationHistory = const [],
  });

  final String id;
  final String bookingNumber;
  final String customerId;
  final String customerName;
  final String restaurantId;
  final String restaurantName;
  final String restaurantAddress;
  final String restaurantPhone;
  final String companyName;
  final String contactPerson;
  final String contactEmail;
  final String contactPhone;
  final String eventType;
  final String eventDate;
  final String startTime;
  final int guestCount;
  final double estimatedBudget;
  final String? additionalRequirements;
  final String status;
  final String? changeRequestNotes;
  final String? rejectionReason;
  final double advancePaidAmount;
  final String? paymentReference;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final CorporateQuotationModel? currentQuotation;
  final List<CorporateQuotationModel> quotationHistory;

  factory CorporateBookingModel.fromJson(Map<String, dynamic> json) {
    CorporateQuotationModel? current;
    if (json['currentQuotation'] is Map<String, dynamic>) {
      current = CorporateQuotationModel.fromJson(json['currentQuotation']);
    }

    final historyList = <CorporateQuotationModel>[];
    if (json['quotationHistory'] is List) {
      for (final q in json['quotationHistory']) {
        if (q is Map<String, dynamic>) {
          historyList.add(CorporateQuotationModel.fromJson(q));
        }
      }
    }

    return CorporateBookingModel(
      id: json['id']?.toString() ?? '',
      bookingNumber: json['bookingNumber']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? '',
      restaurantId: json['restaurantId']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? '',
      restaurantAddress: json['restaurantAddress']?.toString() ?? '',
      restaurantPhone: json['restaurantPhone']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      contactPerson: json['contactPerson']?.toString() ?? '',
      contactEmail: json['contactEmail']?.toString() ?? '',
      contactPhone: json['contactPhone']?.toString() ?? '',
      eventType: json['eventType']?.toString() ?? 'TEAM_LUNCH',
      eventDate: json['eventDate']?.toString() ?? '',
      startTime: json['startTime']?.toString() ?? '',
      guestCount: (json['guestCount'] as num?)?.toInt() ?? 1,
      estimatedBudget: (json['estimatedBudget'] as num?)?.toDouble() ?? 0.0,
      additionalRequirements: json['additionalRequirements']?.toString(),
      status: json['status']?.toString() ?? 'REQUESTED',
      changeRequestNotes: json['changeRequestNotes']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      advancePaidAmount: (json['advancePaidAmount'] as num?)?.toDouble() ?? 0.0,
      paymentReference: json['paymentReference']?.toString(),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) : null,
      currentQuotation: current,
      quotationHistory: historyList,
    );
  }
}

class CorporateQuotationModel {
  const CorporateQuotationModel({
    required this.id,
    required this.bookingRequestId,
    required this.versionNumber,
    this.perPersonPrice = 0.0,
    required this.subtotal,
    this.taxPercent = 5.0,
    this.taxAmount = 0.0,
    this.additionalCharges = 0.0,
    this.additionalChargesNotes,
    this.discountAmount = 0.0,
    required this.totalAmount,
    required this.advanceAmount,
    this.termsAndConditions,
    required this.status,
    this.createdAt,
    this.items = const [],
  });

  final String id;
  final String bookingRequestId;
  final int versionNumber;
  final double perPersonPrice;
  final double subtotal;
  final double taxPercent;
  final double taxAmount;
  final double additionalCharges;
  final String? additionalChargesNotes;
  final double discountAmount;
  final double totalAmount;
  final double advanceAmount;
  final String? termsAndConditions;
  final String status;
  final DateTime? createdAt;
  final List<CorporateQuotationItemModel> items;

  factory CorporateQuotationModel.fromJson(Map<String, dynamic> json) {
    final itemsList = <CorporateQuotationItemModel>[];
    if (json['items'] is List) {
      for (final it in json['items']) {
        if (it is Map<String, dynamic>) {
          itemsList.add(CorporateQuotationItemModel.fromJson(it));
        }
      }
    }

    return CorporateQuotationModel(
      id: json['id']?.toString() ?? '',
      bookingRequestId: json['bookingRequestId']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      perPersonPrice: (json['perPersonPrice'] as num?)?.toDouble() ?? 0.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      taxPercent: (json['taxPercent'] as num?)?.toDouble() ?? 5.0,
      taxAmount: (json['taxAmount'] as num?)?.toDouble() ?? 0.0,
      additionalCharges: (json['additionalCharges'] as num?)?.toDouble() ?? 0.0,
      additionalChargesNotes: json['additionalChargesNotes']?.toString(),
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      advanceAmount: (json['advanceAmount'] as num?)?.toDouble() ?? 0.0,
      termsAndConditions: json['termsAndConditions']?.toString(),
      status: json['status']?.toString() ?? 'SENT',
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
      items: itemsList,
    );
  }
}

class CorporateQuotationItemModel {
  const CorporateQuotationItemModel({
    required this.id,
    this.menuItemId,
    required this.itemName,
    this.category,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.notes,
  });

  final String id;
  final String? menuItemId;
  final String itemName;
  final String? category;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? notes;

  factory CorporateQuotationItemModel.fromJson(Map<String, dynamic> json) {
    return CorporateQuotationItemModel(
      id: json['id']?.toString() ?? '',
      menuItemId: json['menuItemId']?.toString(),
      itemName: json['itemName']?.toString() ?? '',
      category: json['category']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes']?.toString(),
    );
  }
}
