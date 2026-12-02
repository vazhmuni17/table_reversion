import 'package:dio/dio.dart';
import '../../core/api_client.dart';
import 'availability_repository.dart';

class SpecialBookingRepository {
  final Dio _dio = ApiClient().dio;
  final AvailabilityRepository _availability = AvailabilityRepository();

  Future<Map<String, dynamic>> createGroup({
    required String restaurantId,
    required DateTime date,
    required int hour,
    required int minute,
    required int guests,
    required String displayName,
    required String specialRequest,
  }) async {
    final slot = await _resolveSlot(restaurantId, date, hour, minute, guests);
    late final Response<dynamic> response;
    try {
      response = await _dio.post('/customer/group-bookings',
      options: Options(headers: {'Idempotency-Key': _key()}),
      data: {
        'reservation': {
          'restaurantId': restaurantId,
          'tableId': slot.$2,
          'startsAt': slot.$1,
          'guestCount': guests,
          'specialRequest': specialRequest.trim().isEmpty ? null : specialRequest.trim(),
        },
        'displayName': displayName,
        'memberLimit': guests,
        'paymentMode': 'HOST_PAYS',
      },
    );
    } on DioException catch (e) {
      throw StateError(_bookingError(e, 'group'));
    }
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> generateGroupInvitation({required String groupId, required int version}) async {
    final response = await _dio.post('/customer/group-bookings/$groupId/invite', queryParameters: {'version': version});
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> inspectGroupInvite(String inviteCode) async {
    final response = await _dio.get('/customer/group-bookings/invite/$inviteCode');
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> joinGroup({required String inviteCode, required String displayName}) async {
    final response = await _dio.post('/customer/group-bookings/join/$inviteCode', data: {'displayName': displayName});
    return _mapData(response.data);
  }

  Future<void> remindGroupGuests(String groupId) async {
    await _dio.post('/customer/group-bookings/$groupId/remind');
  }

  Future<Map<String, dynamic>> getGroupBooking(String groupId) async {
    final response = await _dio.get('/customer/group-bookings/$groupId');
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> getGroupOrders(String groupId) async {
    final response = await _dio.get('/customer/group-bookings/$groupId/orders');
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> createCorporate({
    required String restaurantId,
    required DateTime date,
    required int hour,
    required int minute,
    required int guests,
    required String companyName,
    required String billingAddress,
    required String contactPerson,
    required String email,
    required String phone,
    required double budget,
    required String specialRequest,
    String? corporateAccountId,
  }) async {
    final slot = await _resolveSlot(restaurantId, date, hour, minute, guests);
    // "Company Account / ID" in the UI is the customer's company reference,
    // not BookEat's internal CorporateAccount UUID. Always create the account
    // from the visible company/contact fields. Sending a user-entered value as
    // corporateAccountId causes request validation / resource lookup failures.
    final data = <String, dynamic>{
      'reservation': {
        'restaurantId': restaurantId,
        'tableId': slot.$2,
        'startsAt': slot.$1,
        'guestCount': guests,
        'specialRequest': specialRequest.trim().isEmpty ? null : specialRequest.trim(),
      },
      'account': {
        'companyName': companyName.trim(),
        'gstNumber': null,
        'billingAddress': billingAddress.trim(),
        'contactPersonName': contactPerson.trim(),
        'contactEmail': email.trim(),
        'contactPhone': phone.trim(),
      },
      'budgetLimit': budget,
      'billingType': 'COMPANY',
      'recurrenceType': 'NONE',
      'occurrences': 1,
      'interval': 1,
      'invoiceRequired': true,
    };
    late final Response<dynamic> response;
    try {
      response = await _dio.post('/customer/corporate-bookings',
        options: Options(headers: {'Idempotency-Key': _key()}), data: data);
    } on DioException catch (e) {
      final body = e.response?.data;
      String message = 'Unable to create corporate booking.';
      if (body is Map) {
        final nested = body['error'];
        message = (body['message'] ?? (nested is Map ? nested['message'] : null) ?? message).toString();
      }
      throw StateError(message);
    }
    final envelope = response.data is Map ? response.data['data'] : null;
    if (envelope is List && envelope.isNotEmpty && envelope.first is Map) {
      return Map<String, dynamic>.from(envelope.first as Map);
    }
    return <String, dynamic>{};
  }

  Future<(String, String)> _resolveSlot(String restaurantId, DateTime date, int hour, int minute, int guests) async {
    final requestedMinutes = hour * 60 + minute;
    final all = await _availability.getAvailabilityDetails(
      restaurantId: restaurantId,
      date: date,
      guests: guests,
    );

    if (all.timeSlots.isEmpty) {
      throw StateError(_availabilityError(all, guests));
    }

    // IMPORTANT: availableTimeSlots can contain slots for which the follow-up
    // table query has no table after concurrent bookings/settings changes.
    // Do not fail on the first/nearest slot. Try every backend-provided slot,
    // nearest to the requested time, until a real table is returned.
    final candidates = <({AvailabilitySlot slot, DateTime local, int distance})>[];
    for (final slot in all.timeSlots) {
      final local = DateTime.tryParse(slot.startsAt)?.toLocal();
      if (local == null) continue;
      final slotMinutes = local.hour * 60 + local.minute;
      candidates.add((
        slot: slot,
        local: local,
        distance: (slotMinutes - requestedMinutes).abs(),
      ));
    }
    candidates.sort((a, b) => a.distance.compareTo(b.distance));

    for (final candidate in candidates) {
      final slotTime =
          '${candidate.local.hour.toString().padLeft(2, '0')}:'
          '${candidate.local.minute.toString().padLeft(2, '0')}';
      try {
        final exact = await _availability.getAvailabilityDetails(
          restaurantId: restaurantId,
          date: date,
          guests: guests,
          time: slotTime,
        );
        final usable = exact.tables.where((t) => t.id.isNotEmpty).toList();
        if (usable.isNotEmpty) {
          // Keep the server's original startsAt value (including timezone).
          return (candidate.slot.startsAt, usable.first.id);
        }
      } catch (_) {
        // A single stale slot must not block the remaining valid slots.
      }
    }

    throw StateError(
      'Booking times were returned, but no live table is available for $guests guests. '
      'Please choose another date/time or guest count.',
    );
  }

  String _availabilityError(AvailabilityData data, int guests) {
    final reason = data.reason.toUpperCase();
    switch (reason) {
      case 'INVALID_GUEST_COUNT':
        return 'Booking $guests guests exceeds this restaurant\'s reservation guest limits. '
            'Ask the restaurant to increase Maximum Guests Per Booking in Reservation Settings.';
      case 'NO_TABLE_CAPACITY':
        return 'A visible ${guests}-seater does not necessarily allow $guests bookings. '
            'Check the table\'s Maximum Guests, Active status, and Available status in Table Management.';
      case 'CLOSED':
        return 'The restaurant is closed for the selected booking date/time. '
            'Select an operating day or change the operating hours.';
      case 'OUTSIDE_BOOKING_WINDOW':
        return 'The date is outside the restaurant\'s advance booking window. '
            'Change the date or reservation settings.';
      case 'RESERVATIONS_DISABLED':
        return 'Restaurant reservations are not enabled. '
            'Enable reservations in the Restaurant Partner settings.';
      case 'RESTAURANT_UNAVAILABLE':
        return 'The restaurant is not enabled for dine-in reservations.';
      case 'NO_AVAILABLE_SLOT':
        return 'The $guests-guest table has no free reservation slot on this date. '
            'Check restaurant opening hours, advance notice, and existing bookings.';
      default:
        return data.message.isNotEmpty
            ? data.message
            : 'No live booking slot is available for $guests guests. '
              'Check reservation settings, table limits, date, and opening hours.';
    }
  }

  Map<String, dynamic> _mapData(dynamic raw) {
    final data = raw is Map ? raw['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }
  String _bookingError(DioException e, String type) {
    final data = e.response?.data;
    String? code;
    String? message;
    if (data is Map) {
      code = data['errorCode']?.toString();
      message = data['message']?.toString();
      if (message == null && data['error'] is Map) {
        message = (data['error'] as Map)['message']?.toString();
      }
    }
    if (e.response?.statusCode == 409) {
      return 'The $type booking conflicts with an existing reservation or restaurant booking rules. '
          '${message ?? code ?? 'Select another available time or table.'} '
          'If an invitation was already created, check My Bookings before trying again.';
    }
    return message ?? code ?? 'Unable to create $type booking. Please try again.';
  }

  String _key() => '${DateTime.now().microsecondsSinceEpoch}-${DateTime.now().millisecondsSinceEpoch}';
}
