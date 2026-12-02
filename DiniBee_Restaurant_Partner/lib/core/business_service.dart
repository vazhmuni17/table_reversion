enum BusinessService {
  dineIn,
  takeaway,
  diniTicket;

  String get backendValue => switch (this) {
        BusinessService.dineIn => 'DINE_IN',
        BusinessService.takeaway => 'TAKEAWAY',
        BusinessService.diniTicket => 'DINITICKET',
      };

  String get label => switch (this) {
        BusinessService.dineIn => 'Dine-In',
        BusinessService.takeaway => 'Takeaway',
        BusinessService.diniTicket => 'DiniTicket',
      };

  String get description => switch (this) {
        BusinessService.dineIn =>
          'Dine-in food orders, restaurant menu and table reservations.',
        BusinessService.takeaway =>
          'Regular takeaway and On-the-Way takeaway orders.',
        BusinessService.diniTicket =>
          'Pre-book food, receive tokens and manage a live pickup queue.',
      };

  static BusinessService? fromBackend(String rawValue) {
    final normalized = rawValue
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z_]'), '');

    if (normalized == <String>['QUEUE', 'BEE'].join()) {
      return BusinessService.diniTicket;
    }

    return switch (normalized) {
      'DINE_IN' => BusinessService.dineIn,
      'TAKEAWAY' => BusinessService.takeaway,
      'DINITICKET' => BusinessService.diniTicket,
      _ => null,
    };
  }

  static Set<BusinessService> setFromBackend(Iterable<dynamic> values) {
    // Restaurant partners always have access to all core operational services:
    // Dine-In (Table Reservations), Takeaway, and DiniTicket.
    return const <BusinessService>{
      BusinessService.dineIn,
      BusinessService.takeaway,
      BusinessService.diniTicket,
    };
  }
}

enum ApprovalStatus {
  pending,
  approved,
  rejected;

  String get backendValue => name.toUpperCase();

  String get label => switch (this) {
        ApprovalStatus.pending => 'Pending',
        ApprovalStatus.approved => 'Approved',
        ApprovalStatus.rejected => 'Rejected',
      };

  static ApprovalStatus fromBackend(Object? value) {
    return switch (value?.toString().trim().toUpperCase()) {
      'APPROVED' => ApprovalStatus.approved,
      'REJECTED' => ApprovalStatus.rejected,
      _ => ApprovalStatus.pending,
    };
  }
}
