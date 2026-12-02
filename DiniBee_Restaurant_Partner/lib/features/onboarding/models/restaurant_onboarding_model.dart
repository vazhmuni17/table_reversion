import 'dart:typed_data';
import '../../../core/business_service.dart';

class OnboardingUpload {
  final String name;
  final Uint8List bytes;
  OnboardingUpload(this.name, this.bytes);
}


// ============================================================
// OPERATING HOURS
// ============================================================

class OperatingHour {
  String day;
  bool isOpen;
  String openingTime;
  String closingTime;

  OperatingHour({
    required this.day,
    this.isOpen = true,
    this.openingTime = '09:00 AM',
    this.closingTime = '10:00 PM',
  });
}

// ============================================================
// RESTAURANT TABLE
// ============================================================

class RestaurantTableModel {
  String tableNumber;
  int capacity;
  String location;
  bool available;

  RestaurantTableModel({
    required this.tableNumber,
    required this.capacity,
    required this.location,
    this.available = true,
  });
}

// ============================================================
// MENU ITEM
// ============================================================

class MenuItemModel {
  String name;
  String description;
  double price;
  String category;
  bool vegetarian;
  bool dineIn;
  bool takeaway;

  MenuItemModel({
    required this.name,
    this.description = '',
    this.price = 0.0,
    this.category = '',
    this.vegetarian = true,
    this.dineIn = true,
    this.takeaway = true,
  });
}

// ============================================================
// MENU CATEGORY
// ============================================================

class MenuCategoryModel {
  String name;
  List<MenuItemModel> items;

  MenuCategoryModel({
    required this.name,
    List<MenuItemModel>? items,
  }) : items = items ?? <MenuItemModel>[];
}

// ============================================================
// STAFF MEMBER
// ============================================================

class StaffMemberModel {
  String name;
  String phone;
  String email;
  String role;
  List<String> permissions;

  StaffMemberModel({
    required this.name,
    this.phone = '',
    this.email = '',
    this.role = 'Manager',
    List<String>? permissions,
  }) : permissions = permissions ?? <String>[];
}

// ============================================================
// RESTAURANT ONBOARDING MODEL
// ============================================================

class RestaurantOnboardingModel {
  // ============================================================
  // BACKEND SYNC STATE
  // ============================================================

  String? restaurantId;

  /// Current optimistic-lock version returned by Spring Boot.
  ///
  /// IMPORTANT:
  /// Every successful onboarding PUT must update this value.
  int? version;

  /// DRAFT
  /// SUBMITTED
  /// UNDER_REVIEW
  /// CHANGES_REQUESTED
  /// APPROVED
  /// REJECTED
  /// SUSPENDED
  String approvalStatus;

  // ============================================================
  // STEP 1 - RESTAURANT DETAILS
  // ============================================================

  String restaurantName;
  String description;
  String phone;
  String email;
  String website;

  String restaurantType;
  String cuisineType;

  Set<BusinessService> selectedServices;

  String? logoPath;
  String? coverImagePath;

  String password;
  String confirmPassword;

  // ============================================================
  // STEP 2 - LOCATION
  // ============================================================

  String addressLine1;
  String addressLine2;
  String city;
  String state;
  String country;
  String postalCode;
  String landmark;

  double? latitude;
  double? longitude;
  String timezone = 'Asia/Kolkata';
  final Map<String, OnboardingUpload> uploads = {};

  // ============================================================
  // STEP 3 - BUSINESS INFORMATION
  // ============================================================

  /// Kept because your existing UI uses it.
  ///
  /// Backend BusinessInfo does not currently have businessName.
  /// It is reused as settlement taxName.
  String businessName;

  String registrationNumber;
  String gstNumber;

  /// Kept for existing UI.
  /// Current BusinessInfo backend DTO does not persist PAN.
  String panNumber;

  String fssaiNumber;

  /// Existing UI file fields.
  /// These must eventually use /documents multipart APIs.
  String? registrationDocument;
  String? gstDocument;
  String? panDocument;
  String? fssaiDocument;

  // ============================================================
  // STEP 4 - OPERATING HOURS
  // ============================================================

  Map<String, OperatingHour> operatingHours;

  // ============================================================
  // STEP 5 - TABLE SETUP
  // ============================================================

  List<RestaurantTableModel> tables;

  // ============================================================
  // STEP 6 - RESERVATION SETTINGS
  // ============================================================

  int maximumGuests;
  int minimumGuests;
  int advanceBookingDays;
  int reservationDuration;
  int gracePeriod;

  bool waitlistEnabled;
  bool specialRequestsEnabled;
  bool customerTableSelection;

  // ============================================================
  // STEP 7 - TAKEAWAY SETTINGS
  // ============================================================

  bool takeawayEnabled;
  bool asapPickupEnabled;
  bool scheduledPickupEnabled;

  int preparationTime;
  double minimumOrderValue;
  double packagingCharge;

  String pickupInstructions;

  // ============================================================
  // STEP 8 - MENU
  // ============================================================

  List<MenuCategoryModel> menuCategories;

  // ============================================================
  // STEP 9 - PAYMENT / SETTLEMENT
  // ============================================================

  String accountHolderName;
  String bankName;
  String accountNumber;
  String ifscCode;
  String upiId;

  /// Kept for UI.
  /// Stored in the onboardingForm preferences.
  String payoutSchedule;

  // ============================================================
  // STEP 10 - POLICIES
  // ============================================================

  String cancellationPolicy;
  String noShowPolicy;
  String lateArrivalPolicy;
  String takeawayCancellationPolicy;
  String refundPolicy;

  // ============================================================
  // STEP 11 - TEAM ACCESS
  // ============================================================

  List<StaffMemberModel> staff;

  // ============================================================
  // CONSTRUCTOR
  // ============================================================

  RestaurantOnboardingModel({
    this.restaurantId,
    this.version,
    this.approvalStatus = 'DRAFT',

    // Step 1
    this.restaurantName = '',
    this.description = '',
    this.phone = '',
    this.email = '',
    this.website = '',
    this.restaurantType = '',
    this.cuisineType = '',
    Set<BusinessService>? selectedServices,
    this.logoPath,
    this.coverImagePath,
    this.password = '',
    this.confirmPassword = '',

    // Step 2
    this.addressLine1 = '',
    this.addressLine2 = '',
    this.city = '',
    this.state = '',
    this.country = 'IN',
    this.postalCode = '',
    this.landmark = '',
    this.latitude,
    this.longitude,

    // Step 3
    this.businessName = '',
    this.registrationNumber = '',
    this.gstNumber = '',
    this.panNumber = '',
    this.fssaiNumber = '',
    this.registrationDocument,
    this.gstDocument,
    this.panDocument,
    this.fssaiDocument,

    // Step 4
    Map<String, OperatingHour>? operatingHours,

    // Step 5
    List<RestaurantTableModel>? tables,

    // Step 6
    this.maximumGuests = 10,
    this.minimumGuests = 1,
    this.advanceBookingDays = 30,
    this.reservationDuration = 90,
    this.gracePeriod = 15,
    this.waitlistEnabled = true,
    this.specialRequestsEnabled = true,
    this.customerTableSelection = true,

    // Step 7
    this.takeawayEnabled = true,
    this.asapPickupEnabled = true,
    this.scheduledPickupEnabled = true,
    this.preparationTime = 20,
    this.minimumOrderValue = 0,
    this.packagingCharge = 0,
    this.pickupInstructions = '',

    // Step 8
    List<MenuCategoryModel>? menuCategories,

    // Step 9
    this.accountHolderName = '',
    this.bankName = '',
    this.accountNumber = '',
    this.ifscCode = '',
    this.upiId = '',
    this.payoutSchedule = 'Weekly',

    // Step 10
    this.cancellationPolicy = '',
    this.noShowPolicy = '',
    this.lateArrivalPolicy = '',
    this.takeawayCancellationPolicy = '',
    this.refundPolicy = '',

    // Step 11
    List<StaffMemberModel>? staff,
  })  : selectedServices =
            selectedServices ?? <BusinessService>{},
        operatingHours =
            operatingHours ?? _defaultOperatingHours(),
        tables = tables ?? <RestaurantTableModel>[],
        menuCategories =
            menuCategories ?? <MenuCategoryModel>[],
        staff = staff ?? <StaffMemberModel>[];

  // ============================================================
  // BACKEND HELPERS
  // ============================================================

  int requireVersion() {
    final currentVersion = version;

    if (currentVersion == null) {
      throw StateError(
        'Restaurant version is missing. '
        'Create or reload the restaurant before saving onboarding.',
      );
    }

    return currentVersion;
  }

  static String normalizeRestaurantType(String value) {
    final clean = value
        .trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');

    if (clean.contains('fine')) {
      return 'FINE_DINING';
    }

    if (clean.contains('cafe') ||
        clean.contains('café')) {
      return 'CAFE';
    }

    if (clean.contains('fast') ||
        clean.contains('quick')) {
      return 'QUICK_SERVICE';
    }

    if (clean.contains('cloud')) {
      return 'CLOUD_KITCHEN';
    }

    if (clean.contains('court')) {
      return 'FOOD_COURT';
    }

    return 'RESTAURANT';
  }

  static String normalizePhone(String value) {
    var raw = value
        .trim()
        .replaceAll(RegExp(r'[^0-9+]'), '');

    if (raw.isEmpty) {
      throw StateError(
        'Restaurant phone number is required.',
      );
    }

    if (raw.startsWith('+')) {
      return raw;
    }

    if (raw.length == 10) {
      return '+91$raw';
    }

    if (raw.length == 12 &&
        raw.startsWith('91')) {
      return '+$raw';
    }

    return '+$raw';
  }

  static String? nullableString(String value) {
    final clean = value.trim();

    if (clean.isEmpty) {
      return null;
    }

    return clean;
  }

  static String backendTime(String value) {
    final clean = value.trim();

    // Already HH:mm.
    if (RegExp(
      r'^([01]\d|2[0-3]):[0-5]\d$',
    ).hasMatch(clean)) {
      return clean;
    }

    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(clean);

    if (match == null) {
      throw FormatException(
        'Invalid operating hour: $value',
      );
    }

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();

    if (hour < 1 || hour > 12 || minute > 59) {
      throw FormatException(
        'Invalid operating hour: $value',
      );
    }

    if (period == 'AM') {
      if (hour == 12) {
        hour = 0;
      }
    } else {
      if (hour != 12) {
        hour += 12;
      }
    }

    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }

  static String normalizeTeamRole(String value) {
    final role = value.trim().toUpperCase().replaceAll(' ', '_');
    return switch (role) {
      'MANAGER' || 'RESTAURANT_MANAGER' => 'RESTAURANT_MANAGER',
      'HOST' || 'HOST/RECEPTION' || 'RECEPTIONIST' || 'WAITER' || 'KITCHEN_STAFF' || 'ACCOUNTANT' || 'CASHIER' || 'CHEF' || 'STAFF' || 'RESTAURANT_STAFF' => 'RESTAURANT_STAFF',
      _ => throw StateError('Unsupported team role: $value'),
    };
  }

  // ============================================================
  // CREATE RESTAURANT
  //
  // POST /api/v1/owner/restaurants
  // ============================================================

  /// Validate before creating a partial draft or making any save requests.
  void validateSubmission() {
    final previousVersion = version;
    version ??= 0; // Only for local DTO validation; never sent to an existing row.
    try {
      toCreateRestaurantRequest();
      if (description.trim().isEmpty) throw StateError('Enter a restaurant description.');
      toLocationRequest();
      toBusinessInfoRequest();
      toOperatingHoursRequest();
      toServicesRequest();
      toTeamAccessRequest();
      if (selectedServices.contains(BusinessService.dineIn) || selectedServices.contains(BusinessService.diniTicket)) {
        toTableSetupRequest();
      }
      toSettlementProfileRequest();
      if (businessName.trim().isEmpty) throw StateError('Enter the legal business name.');
      if (cancellationPolicy.trim().isEmpty || refundPolicy.trim().isEmpty) {
        throw StateError('Enter cancellation and refund policies.');
      }
      if (staff.any((s) => s.email.trim().isEmpty)) throw StateError('Every team member needs an email address.');
      if (panNumber.trim().isNotEmpty && !RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(panNumber.trim().toUpperCase())) {
        throw StateError('Enter a valid PAN number.');
      }
    } finally {
      version = previousVersion;
    }
  }

  bool get isValidForSubmission {
    try {
      validateSubmission();
      return true;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> toFormRequest() => {
    'version': requireVersion(),
    'form': {
      'website': nullableString(website), 'cuisineType': nullableString(cuisineType),
      'businessName': businessName.trim(), 'panNumber': nullableString(panNumber.toUpperCase()),
      'landmark': nullableString(landmark), 'waitlistEnabled': waitlistEnabled,
      'customerTableSelection': customerTableSelection,
      'takeawayEnabled': takeawayEnabled, 'asapPickupEnabled': asapPickupEnabled,
      'scheduledPickupEnabled': scheduledPickupEnabled, 'preparationTime': preparationTime,
      'minimumOrderValue': minimumOrderValue, 'packagingCharge': packagingCharge,
      'pickupInstructions': nullableString(pickupInstructions), 'payoutSchedule': payoutSchedule,
      'noShowPolicy': nullableString(noShowPolicy), 'lateArrivalPolicy': nullableString(lateArrivalPolicy),
      'takeawayCancellationPolicy': nullableString(takeawayCancellationPolicy),
      'tables': tables.map((t) => {'tableNumber': t.tableNumber, 'capacity': t.capacity,
        'location': t.location, 'available': t.available}).toList(),
      'menuCategories': menuCategories.map((c) => {'name': c.name,
        'items': c.items.map((i) => {'name': i.name, 'description': i.description, 'price': i.price,
          'category': i.category, 'vegetarian': i.vegetarian, 'dineIn': i.dineIn, 'takeaway': i.takeaway}).toList()}).toList(),
      'staff': staff.map((s) => {'name': s.name, 'phone': s.phone, 'email': s.email.trim().toLowerCase(),
        'role': s.role, 'permissions': s.permissions}).toList(),
    },
  };

  Map<String, dynamic> toCreateRestaurantRequest() {
    if (restaurantName.trim().isEmpty) {
      throw StateError(
        'Restaurant name is required.',
      );
    }

    if (restaurantType.trim().isEmpty) {
      throw StateError(
        'Restaurant type is required.',
      );
    }

    if (email.trim().isEmpty) {
      throw StateError(
        'Restaurant email is required.',
      );
    }

    return <String, dynamic>{
      'restaurantName': restaurantName.trim(),
      'restaurantType':
          normalizeRestaurantType(restaurantType),
      'email': email.trim().toLowerCase(),
      'phone': normalizePhone(phone),
    };
  }

  // ============================================================
  // RESTAURANT DETAILS
  //
  // PUT /api/v1/owner/restaurants/{id}
  // ============================================================

  Map<String, dynamic> toOnboardingRequest() {
    final descriptionValue = description.trim();

    return <String, dynamic>{
      'version': requireVersion(),
      'restaurantName': restaurantName.trim(),
      'description': descriptionValue,
      'restaurantType':
          normalizeRestaurantType(restaurantType),
      'email': email.trim().toLowerCase(),
      'phone': normalizePhone(phone),

      // UI currently has no alternate phone field.
      'alternatePhone': null,

      // Backend only accepts HTTPS URLs.
      // Flutter local paths cannot be sent here.
      'logoUrl': null,
      'coverImageUrl': null,
    };
  }

  // ============================================================
  // LOCATION
  //
  // PUT /api/v1/owner/restaurants/{id}/location
  // ============================================================

  Map<String, dynamic> toLocationRequest() {
    if (addressLine1.trim().isEmpty) {
      throw StateError(
        'Restaurant address is required.',
      );
    }

    if (city.trim().isEmpty) {
      throw StateError(
        'City is required.',
      );
    }

    if (state.trim().isEmpty) {
      throw StateError(
        'State is required.',
      );
    }

    if (postalCode.trim().isEmpty) {
      throw StateError(
        'Postal code is required.',
      );
    }

    if (latitude == null ||
        longitude == null) {
      throw StateError(
        'Restaurant latitude and longitude are required.',
      );
    }

    var countryCode =
        country.trim().toUpperCase();

    if (countryCode == 'INDIA') countryCode = 'IN';
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(countryCode)) {
      throw StateError('Enter a two-letter country code (for example IN).');
    }
    if (!latitude!.isFinite || !longitude!.isFinite || latitude!.abs() > 90 || longitude!.abs() > 180) {
      throw StateError('Enter valid restaurant coordinates.');
    }

    return <String, dynamic>{
      'version': requireVersion(),
      'addressLine1': addressLine1.trim(),
      'addressLine2':
          nullableString(addressLine2),
      'city': city.trim(),
      'state': state.trim(),
      'postalCode': postalCode.trim(),
      'country': countryCode,
      'latitude': double.parse(latitude!.toStringAsFixed(7)),
      'longitude': double.parse(longitude!.toStringAsFixed(7)),
      'timezone': timezone.trim(),
    };
  }

  // ============================================================
  // BUSINESS INFO
  //
  // PUT /api/v1/owner/restaurants/{id}/business-info
  // ============================================================

  Map<String, dynamic> toBusinessInfoRequest() {
    // Send whatever the user filled in – validation is done by the backend.
    // This allows the step to be saved even when the user has partial data.
    final regNum = registrationNumber.trim();
    final fssai = fssaiNumber.trim();

    if (regNum.isEmpty || !RegExp(r'^[0-9]{14}$').hasMatch(fssai)) {
      throw StateError(
        'Please enter at least your business registration number and FSSAI number.',
      );
    }

    return <String, dynamic>{
      'version': requireVersion(),

      // Exact Spring DTO field.
      'businessRegistrationNumber': regNum,

      'gstNumber': gstNumber.trim().isEmpty
          ? null
          : gstNumber.trim().toUpperCase(),

      'fssaiNumber': fssai,
    };
  }

  // ============================================================
  // OPERATING HOURS
  //
  // PUT /api/v1/owner/restaurants/{id}/operating-hours
  // ============================================================

  Map<String, dynamic> toOperatingHoursRequest() {
    if (operatingHours.length != 7) {
      throw StateError(
        'Operating hours must contain exactly 7 days.',
      );
    }

    final hours =
        operatingHours.values.map((hour) {
      final day = hour.day
          .trim()
          .toUpperCase();

      return <String, dynamic>{
        'dayOfWeek': day,
        'openingTime': hour.isOpen
            ? backendTime(hour.openingTime)
            : null,
        'closingTime': hour.isOpen
            ? backendTime(hour.closingTime)
            : null,
        'closed': !hour.isOpen,
        'closesNextDay': hour.isOpen && backendTime(hour.closingTime).compareTo(backendTime(hour.openingTime)) <= 0,
      };
    }).toList(growable: false);

    return <String, dynamic>{
      'version': requireVersion(),
      'hours': hours,
    };
  }

  // ============================================================
  // SERVICES
  //
  // PUT /api/v1/owner/restaurants/{id}/services
  // ============================================================

  Map<String, dynamic> toServicesRequest() {
    if (selectedServices.isEmpty) {
      throw StateError(
        'Select at least one business service.',
      );
    }

    return <String, dynamic>{
      'version': requireVersion(),
      'services': selectedServices
          .map(
            (service) =>
                service.backendValue,
          )
          .toList(growable: false),
    };
  }

  // ============================================================
  // TABLE SETUP
  //
  // PUT /api/v1/owner/restaurants/{id}/table-setup
  // ============================================================

  Map<String, dynamic> toTableSetupRequest() {
    if (tables.isEmpty) {
      throw StateError(
        'Add at least one table.',
      );
    }

    final plannedSeatCount =
        tables.fold<int>(
      0,
      (total, table) =>
          total + table.capacity,
    );

    final sections = tables
        .map(
          (table) => table.location.trim(),
        )
        .where(
          (location) =>
              location.isNotEmpty,
        )
        .toSet()
        .join(', ');

    return <String, dynamic>{
      'version': requireVersion(),
      'plannedTableCount': tables.length,
      'plannedSeatCount':
          plannedSeatCount,
      'sectionDescription':
          sections.isEmpty ? null : sections,
    };
  }

  // ============================================================
  // RESERVATION SETTINGS
  //
  // PUT /api/v1/owner/restaurants/{id}/reservation-settings
  // ============================================================

  Map<String, dynamic>
      toReservationSettingsRequest() {
    return <String, dynamic>{
      'version': requireVersion(),

      'reservationEnabled': true,

      'minimumGuests':
          minimumGuests,

      'maximumGuestsPerBooking':
          maximumGuests,

      // Current UI does not expose this separately.
      'slotDurationMinutes': 30,

      'reservationDurationMinutes':
          reservationDuration,

      'advanceBookingDays':
          advanceBookingDays,

      // Current UI does not expose this separately.
      'minimumAdvanceMinutes': 30,

      'gracePeriodMinutes':
          gracePeriod,

      'cancellationAllowed': true,

      // Current UI does not expose this separately.
      'cancellationBeforeMinutes': 60,

      'autoConfirm': false,

      'specialRequestAllowed':
          specialRequestsEnabled,

      'preOrderAllowed': true,

      'gpsCheckInEnabled': true,

      'qrCheckInEnabled': true,

      'gpsCheckInRadiusMeters': 100,
    };
  }

  // ============================================================
  // TAKEAWAY SETTINGS
  //
  // PUT /api/v1/owner/restaurants/{id}/takeaway-settings
  // ============================================================

  Map<String, dynamic>
      toTakeawaySettingsRequest() {
    return <String, dynamic>{
      'version': requireVersion(),

      'enabled': takeawayEnabled,

      'regularTakeawayEnabled':
          asapPickupEnabled,

      'onTheWayEnabled':
          scheduledPickupEnabled,

      'minimumOrderAmount':
          minimumOrderValue,

      'averagePreparationMinutes':
          preparationTime,

      // 24 hours.
      'maximumAdvanceOrderMinutes':
          1440,

      'acceptCash': true,

      'acceptOnlinePayment': true,
    };
  }

  // ============================================================
  // DINITICKET SETTINGS
  //
  // PUT /api/v1/owner/restaurants/{id}/diniticket-settings
  // ============================================================

  Map<String, dynamic>
      toDiniTicketSettingsRequest() {
    final enabled =
        selectedServices.contains(
      BusinessService.diniTicket,
    );

    return <String, dynamic>{
      'version': requireVersion(),
      'enabled': enabled,
      'maximumQueueSize': 100,
      'defaultEstimatedMinutesPerParty':
          15,
      'allowPreOrder': true,
      'allowRemoteJoin': true,
      'ticketExpiryMinutes': 120,
      'autoExpireTickets': true,
    };
  }

  // ============================================================
  // MENU SETUP
  //
  // PUT /api/v1/owner/restaurants/{id}/menu-setup
  //
  // Actual menu CRUD belongs to Phase 4.
  // ============================================================

  Map<String, dynamic> toMenuSetupRequest() {
    final itemCount =
        menuCategories.fold<int>(
      0,
      (total, category) =>
          total + category.items.length,
    );

    return <String, dynamic>{
      'version': requireVersion(),

      // IMPORTANT:
      // This must exist in your Java MenuSetupMode enum.
      // Change only if your enum uses another constant.
      'mode': 'CREATE_IN_MENU_MODULE',

      'externalMenuUrl': null,

      'notes':
          '${menuCategories.length} categories and '
          '$itemCount items prepared during onboarding.',

      'acknowledged': true,
    };
  }

  // ============================================================
  // SETTLEMENT / PAYMENT
  //
  // PUT /api/v1/owner/restaurants/{id}/settlement-profile
  // ============================================================

  Map<String, dynamic>
      toSettlementProfileRequest() {
    if (accountHolderName.trim().isEmpty) {
      throw StateError(
        'Account holder name is required.',
      );
    }

    if (bankName.trim().isEmpty) {
      throw StateError(
        'Bank name is required.',
      );
    }

    if (ifscCode.trim().isEmpty) {
      throw StateError(
        'IFSC code is required.',
      );
    }

    if (accountNumber.trim().isEmpty) {
      throw StateError(
        'Account number is required.',
      );
    }

    final taxName =
        businessName.trim().isNotEmpty
            ? businessName.trim()
            : restaurantName.trim();

    return <String, dynamic>{
      'version': requireVersion(),

      'accountHolderName':
          accountHolderName.trim(),

      'bankName':
          bankName.trim(),

      'ifscCode':
          ifscCode.trim().toUpperCase(),

      'upiId':
          nullableString(upiId),

      'taxName': taxName,

      'gstNumber':
          gstNumber.trim().isEmpty
              ? null
              : gstNumber
                  .trim()
                  .toUpperCase(),

      'accountNumber':
          accountNumber.trim(),
    };
  }

  // ============================================================
  // POLICIES
  //
  // PUT /api/v1/owner/restaurants/{id}/policies
  // ============================================================

  Map<String, dynamic> toPoliciesRequest() {
    final cancellation = cancellationPolicy.trim();
    final refund = refundPolicy.trim();

    final additionalPolicies =
        <String>[];

    if (noShowPolicy.trim().isNotEmpty) {
      additionalPolicies.add(
        'No-show policy: '
        '${noShowPolicy.trim()}',
      );
    }

    if (lateArrivalPolicy
        .trim()
        .isNotEmpty) {
      additionalPolicies.add(
        'Late-arrival policy: '
        '${lateArrivalPolicy.trim()}',
      );
    }

    if (takeawayCancellationPolicy
        .trim()
        .isNotEmpty) {
      additionalPolicies.add(
        'Takeaway cancellation policy: '
        '${takeawayCancellationPolicy.trim()}',
      );
    }

    return <String, dynamic>{
      'version': requireVersion(),

      'cancellationPolicy': cancellation,

      'refundPolicy': refund,

      'childPolicy': null,

      'petPolicy': null,

      'dressCode': null,

      'additionalPolicy':
          additionalPolicies.isEmpty
              ? null
              : additionalPolicies.join('\n'),
    };
  }

  // ============================================================
  // TEAM ACCESS
  //
  // PUT /api/v1/owner/restaurants/{id}/team-access
  // ============================================================

  Map<String, dynamic> toTeamAccessRequest() {
    final members = staff
        .where(
          (member) =>
              member.email.trim().isNotEmpty,
        )
        .map(
          (member) => <String, dynamic>{
            'email':
                member.email
                    .trim()
                    .toLowerCase(),

            'role':
                normalizeTeamRole(
              member.role,
            ),
          },
        )
        .toList(growable: false);

    return <String, dynamic>{
      'version': requireVersion(),

      // IMPORTANT:
      // Verify these constants against TeamAccessMode.java.
      'mode':
          members.isEmpty
              ? 'OWNER_ONLY'
              : 'DRAFT_TEAM',

      'acknowledged': true,

      'members': members,
    };
  }

  // ============================================================
  // FINAL SUBMISSION
  //
  // POST /api/v1/owner/restaurants/{id}/submit
  // ============================================================

  Map<String, dynamic> toSubmitRequest() {
    return <String, dynamic>{
      'version': requireVersion(),
    };
  }

  // ============================================================
  // UPDATE BACKEND STATE
  // ============================================================

  void updateBackendState({
    String? restaurantId,
    int? version,
    String? approvalStatus,
  }) {
    if (restaurantId != null &&
        restaurantId.trim().isNotEmpty) {
      this.restaurantId =
          restaurantId.trim();
    }

    if (version != null) {
      this.version = version;
    }

    if (approvalStatus != null &&
        approvalStatus
            .trim()
            .isNotEmpty) {
      this.approvalStatus =
          approvalStatus.trim();
    }
  }

  // ============================================================
  // APPLY BACKEND RESPONSE
  //
  // MUST be called after every successful POST / PUT.
  // ============================================================

  void applyBackendResponse(
    Map<String, dynamic> response,
  ) {
    Map<String, dynamic> payload =
        response;

    final wrappedData =
        response['data'];

    if (wrappedData is Map) {
      payload =
          Map<String, dynamic>.from(
        wrappedData,
      );
    }

    final returnedId =
        payload['id'] ??
        payload['restaurantId'];

    if (returnedId != null &&
        returnedId
            .toString()
            .trim()
            .isNotEmpty) {
      restaurantId =
          returnedId.toString().trim();
    }

    final returnedVersion =
        payload['version'];

    if (returnedVersion is int) {
      version = returnedVersion;
    } else if (returnedVersion != null) {
      version = int.tryParse(
        returnedVersion.toString(),
      );
    }

    final returnedStatus =
        payload['approvalStatus'] ??
        payload['status'];

    if (returnedStatus != null &&
        returnedStatus
            .toString()
            .trim()
            .isNotEmpty) {
      approvalStatus =
          returnedStatus
              .toString()
              .trim();
    }
  }

  // ============================================================
  // DEFAULT OPERATING HOURS
  // ============================================================

  static Map<String, OperatingHour>
      _defaultOperatingHours() {
    return <String, OperatingHour>{
      'Monday': OperatingHour(
        day: 'MONDAY',
      ),
      'Tuesday': OperatingHour(
        day: 'TUESDAY',
      ),
      'Wednesday': OperatingHour(
        day: 'WEDNESDAY',
      ),
      'Thursday': OperatingHour(
        day: 'THURSDAY',
      ),
      'Friday': OperatingHour(
        day: 'FRIDAY',
      ),
      'Saturday': OperatingHour(
        day: 'SATURDAY',
        openingTime: '10:00 AM',
        closingTime: '11:30 PM',
      ),
      'Sunday': OperatingHour(
        day: 'SUNDAY',
        openingTime: '10:00 AM',
        closingTime: '10:00 PM',
      ),
    };
  }
}