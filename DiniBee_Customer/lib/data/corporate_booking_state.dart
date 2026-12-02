import 'package:flutter/material.dart';

enum CorporateEventType {
  teamLunch,
  teamDinner,
  clientMeeting,
  businessMeeting,
  conference,
  celebration,
  training,
  other,
}

enum CorporateGuestType {
  employee,
  client,
  partner,
  executive,
  externalGuest,
}

enum CorporateBillingMode {
  companyPays,
  employeePays,
  split,
  companyContributionWithEmployeeBalance,
}

enum CorporatePaymentTerm {
  payNow,
  payAtRestaurant,
  companyCredit,
  invoiceNet7,
  invoiceNet15,
  invoiceNet30,
  custom,
}

class CorporateParticipantItem {
  CorporateParticipantItem({
    required this.name,
    required this.price,
    required this.quantity,
  });

  final String name;
  final double price;
  int quantity;

  double get totalPrice => price * quantity;
}

class CorporateParticipant {
  CorporateParticipant({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.department,
    required this.employeeId,
    required this.guestType,
    required this.allocatedBudget,
    List<CorporateParticipantItem>? items,
  }) : items = items ?? <CorporateParticipantItem>[];

  final String id;
  final String name;
  final String email;
  final String phone;
  final String department;
  final String employeeId;
  final CorporateGuestType guestType;
  final double allocatedBudget;
  final List<CorporateParticipantItem> items;

  double get orderTotal => items.fold(0, (sum, i) => sum + i.totalPrice);
  double get remainingBudget => allocatedBudget - orderTotal;
  bool get isBudgetExceeded => orderTotal > allocatedBudget;
  double get exceededAmount => isBudgetExceeded ? (orderTotal - allocatedBudget) : 0.0;
}

class CorporateBooking {
  CorporateBooking({
    required this.id,
    required this.companyName,
    required this.companyAccountId,
    required this.contactPerson,
    required this.phone,
    required this.email,
    required this.eventName,
    required this.eventType,
    required this.date,
    required this.time,
    required this.guestCount,
    required this.tableArea,
    required this.seatingPreference,
    required this.estimatedBudget,
    this.specialRequirements = '',
    this.isRecurring = false,
  });

  final String id;
  final String companyName;
  final String companyAccountId;
  final String contactPerson;
  final String phone;
  final String email;
  final String eventName;
  final CorporateEventType eventType;
  final String date;
  final String time;
  final int guestCount;
  final String tableArea;
  final String seatingPreference;
  final double estimatedBudget;
  final String specialRequirements;
  final bool isRecurring;
}

class CorporateInvoice {
  CorporateInvoice({
    required this.invoiceNumber,
    required this.restaurantName,
    required this.companyName,
    required this.eventName,
    required this.date,
    required this.guestCount,
    required this.subtotal,
    required this.tax,
    required this.totalAmount,
    required this.paymentTerms,
    required this.dueDate,
    required this.paymentStatus,
  });

  final String invoiceNumber;
  final String restaurantName;
  final String companyName;
  final String eventName;
  final String date;
  final int guestCount;
  final double subtotal;
  final double tax;
  final double totalAmount;
  final String paymentTerms;
  final String dueDate;
  final String paymentStatus;
}

class CorporateBookingState extends ChangeNotifier {
  static final CorporateBookingState instance = CorporateBookingState._internal();
  CorporateBookingState._internal() {
    _initDefaultState();
  }

  CorporateBooking? activeBooking;
  final List<CorporateParticipant> _participants = <CorporateParticipant>[];
  double perGuestBudget = 1000.0;
  CorporateBillingMode selectedBillingMode = CorporateBillingMode.companyPays;
  CorporatePaymentTerm selectedPaymentTerm = CorporatePaymentTerm.invoiceNet30;

  List<CorporateParticipant> get participants => List.unmodifiable(_participants);

  double get allocatedTotalBudget => perGuestBudget * (activeBooking?.guestCount ?? 0);
  double get totalUsedBudget => _participants.fold(0.0, (sum, p) => sum + p.orderTotal);
  double get remainingTotalBudget => (allocatedTotalBudget - totalUsedBudget).clamp(0.0, double.infinity);
  double get averageSpendPerGuest => _participants.isEmpty ? 0.0 : (totalUsedBudget / _participants.length);
  bool get isOverTotalBudget => totalUsedBudget > allocatedTotalBudget;

  void _initDefaultState() {
    activeBooking = null;
    _participants.clear();
  }

  void createCorporateBooking({
    required String companyName,
    required String companyAccountId,
    required String contactPerson,
    required String phone,
    required String email,
    required String eventName,
    required CorporateEventType eventType,
    required String date,
    required String time,
    required int guestCount,
    required String tableArea,
    required String seatingPreference,
    required double estimatedBudget,
    required String specialRequirements,
    required bool isRecurring,
    String? backendId,
  }) {
    final id = (backendId != null && backendId.isNotEmpty) ? backendId : 'CORP-${(8000 + _participants.length * 50).toString()}';
    activeBooking = CorporateBooking(
      id: id,
      companyName: companyName,
      companyAccountId: companyAccountId,
      contactPerson: contactPerson,
      phone: phone,
      email: email,
      eventName: eventName,
      eventType: eventType,
      date: date,
      time: time,
      guestCount: guestCount,
      tableArea: tableArea,
      seatingPreference: seatingPreference,
      estimatedBudget: estimatedBudget,
      specialRequirements: specialRequirements,
      isRecurring: isRecurring,
    );
    perGuestBudget = estimatedBudget > 0 ? (estimatedBudget / guestCount) : 1000.0;
    notifyListeners();
  }

  void addParticipant({
    required String name,
    required String email,
    required String phone,
    required String department,
    required String employeeId,
    required CorporateGuestType guestType,
  }) {
    _participants.add(CorporateParticipant(
      id: 'cp${_participants.length + 1}',
      name: name,
      email: email,
      phone: phone,
      department: department,
      employeeId: employeeId,
      guestType: guestType,
      allocatedBudget: perGuestBudget,
    ));
    notifyListeners();
  }

  void updateBillingAndTerms(CorporateBillingMode mode, CorporatePaymentTerm term) {
    selectedBillingMode = mode;
    selectedPaymentTerm = term;
    notifyListeners();
  }
}
