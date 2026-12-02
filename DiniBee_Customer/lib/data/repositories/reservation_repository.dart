import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import '../models.dart';

class ReservationRepository {
  final Dio _dio = ApiClient().dio;

  Future<Map<String, dynamic>> createReservation({
    required String restaurantId,
    required String tableId,
    required String startsAt,
    required int guests,
    String specialRequest = '',
  }) async {
    final response = await _dio.post(
      '/customer/reservations',
      options: Options(headers: {'Idempotency-Key': _idempotencyKey()}),
      data: {
        'restaurantId': restaurantId,
        'tableId': tableId,
        'startsAt': startsAt,
        'guestCount': guests,
        'specialRequest': specialRequest.trim().isEmpty ? null : specialRequest.trim(),
      },
    );
    final data = response.data is Map ? response.data['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  Future<List<BookingSummary>> listReservations({int page = 0, int size = 100}) async {
    try {
      final restaurantCache = <String, Restaurant>{};
      final result = <BookingSummary>[];
      var currentPage = page;

      // Load every backend page so Completed/Cancelled history is not lost
      // when the customer has more reservations than the first page.
      while (true) {
        final response = await _dio.get(
          '/customer/reservations',
          queryParameters: {'page': currentPage, 'size': size},
        );
        final data = response.data is Map ? response.data['data'] : null;
        final content = data is Map ? data['content'] : null;
        if (content is! List || content.isEmpty) break;

        for (final raw in content) {
          if (raw is! Map) continue;
          final json = Map<String, dynamic>.from(raw);
          final restaurantId = json['restaurantId']?.toString() ?? '';
          final restaurant = restaurantCache[restaurantId] ?? await _restaurant(restaurantId);
          if (restaurantId.isNotEmpty) restaurantCache[restaurantId] = restaurant;
          result.add(BookingSummary(
            id: json['id']?.toString() ?? '',
            restaurant: restaurant,
            date: json['reservationDate']?.toString() ?? _dateFromOffset(json['startsAt']),
            time: json['startTime']?.toString() ?? _timeFromOffset(json['startsAt']),
            guests: _asInt(json['guestCount']),
            table: (json['tableName'] ?? json['tableNumber'] ?? json['tableId'] ?? '').toString(),
            status: (json['status'] ?? json['bookingStatus'] ?? '').toString(),
            type: (json['bookingType'] ?? 'REGULAR').toString(),
            cancellationAllowed: json['cancellationAllowed'] == true,
            cancellationDeadline: DateTime.tryParse(json['cancellationDeadline']?.toString() ?? ''),
          ));
        }

        final last = data is Map ? data['last'] : null;
        final totalPages = data is Map ? _asInt(data['totalPages']) : 0;
        if (last == true || (totalPages > 0 && currentPage + 1 >= totalPages) || content.length < size) break;
        currentPage++;
      }
      return result;
    } catch (e) {
      debugPrint('Error fetching reservations: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getReservation(String id) async {
    final response = await _dio.get('/customer/reservations/$id');
    final data = response.data is Map ? response.data['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : null;
  }

  Future<void> cancelReservation(String id, {int? version, String reason = 'Cancelled by customer'}) async {
    var v = version ?? 0;
    if (v == 0) {
      try {
        final detail = await getReservation(id);
        if (detail != null && detail['version'] is num) {
          v = (detail['version'] as num).toInt();
        }
      } catch (_) {}
    }
    try {
      await _dio.put('/customer/reservations/$id/cancel', data: {'version': v, 'reason': reason});
    } on DioException catch (e) {
      // A 409 can be an optimistic-lock conflict when another screen refreshed
      // the reservation. Reload once and retry with the authoritative version.
      if (e.response?.statusCode == 409) {
        final detail = await getReservation(id);
        final fresh = detail?['version'];
        if (fresh is num && fresh.toInt() != v) {
          await _dio.put('/customer/reservations/$id/cancel',
              data: {'version': fresh.toInt(), 'reason': reason});
          return;
        }
      }
      rethrow;
    }
  }

  Future<void> completeReservation(String id) async {
    await _dio.put('/customer/reservations/$id/complete');
  }

  Future<Restaurant> _restaurant(String id) async {
    if (id.isEmpty) return _emptyRestaurant();
    try {
      final response = await _dio.get('/restaurants/$id');
      final data = response.data is Map ? response.data['data'] : null;
      final dynamic raw = data is Map ? (data['restaurant'] ?? data) : null;
      if (raw is! Map) return _emptyRestaurant(id: id);
      final cuisines = raw['cuisines'] is List
          ? (raw['cuisines'] as List).map((e) => e.toString()).join(', ')
          : (raw['cuisine']?.toString() ?? '');
      final logo = (raw['logoUrl'] ?? '').toString();
      final cover = (raw['coverImageUrl'] ?? '').toString();
      return Restaurant(
        id: raw['id']?.toString() ?? id,
        name: (raw['restaurantName'] ?? raw['name'] ?? '').toString(),
        cuisine: cuisines,
        diningStyle: (raw['diningStyle'] ?? '').toString(),
        rating: (raw['averageRating'] as num?)?.toDouble() ?? 0,
        reviewCount: (raw['reviewCount'] as num?)?.toInt() ?? 0,
        waitTime: '',
        distance: raw['distanceKm'] == null ? '' : '${raw['distanceKm']} km',
        priceLevel: (raw['priceRange'] ?? '').toString(),
        image: logo.isNotEmpty ? logo : cover,
        logoImage: logo,
        coverImage: cover,
      );
    } catch (e) {
      debugPrint('Unable to load restaurant $id for booking card: $e');
      return _emptyRestaurant(id: id);
    }
  }

  Future<Map<String, dynamic>> placeDineInOrder({
    required String reservationId,
    required String restaurantId,
    required Map<String, int> quantities,
    bool preOrder = false,
  }) async {
    final items = quantities.entries
        .where((e) => e.value > 0)
        .map((e) => {
              'menuItemId': e.key,
              'variantId': null,
              'addonIds': <String>[],
              'quantity': e.value,
              'notes': null,
            })
        .toList();
    if (items.isEmpty) throw StateError('Select at least one food item');
    final response = await _dio.post(
      '/customer/orders',
      options: Options(headers: {'Idempotency-Key': _idempotencyKey()}),
      data: {
        'restaurantId': restaurantId,
        'orderType': preOrder ? 'DINE_IN_PREORDER' : 'DINE_IN',
        'reservationId': reservationId,
        'diniTicketId': null,
        'items': items,
        'specialInstructions': null,
      },
    );
    final data = response.data is Map ? response.data['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  Restaurant _emptyRestaurant({String id = ''}) => Restaurant(id: id, name: '', cuisine: '', diningStyle: '', rating: 0, reviewCount: 0, waitTime: '', distance: '', priceLevel: '', image: '');
  int _asInt(dynamic value) => value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  String _dateFromOffset(dynamic value) {
    final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (d == null) return '';
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _timeFromOffset(dynamic value) {
    final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (d == null) return '';
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final suffix = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:${d.minute.toString().padLeft(2, '0')} $suffix';
  }
  String _idempotencyKey() => '${DateTime.now().microsecondsSinceEpoch}-${DateTime.now().millisecondsSinceEpoch}';
}
