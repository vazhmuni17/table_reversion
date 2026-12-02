import 'package:dio/dio.dart';

import '../../core/api_client.dart';

class CustomerReview {
  final String id;
  final int version;
  final String restaurantId;
  final String? reservationId;
  final String? foodOrderId;
  final String customerName;
  final int rating;
  final int? foodRating;
  final int? serviceRating;
  final int? ambienceRating;
  final String comment;
  final String? ownerReply;
  final String status;
  final DateTime? createdAt;

  const CustomerReview({
    required this.id,
    required this.version,
    required this.restaurantId,
    this.reservationId,
    this.foodOrderId,
    required this.customerName,
    required this.rating,
    this.foodRating,
    this.serviceRating,
    this.ambienceRating,
    required this.comment,
    this.ownerReply,
    required this.status,
    this.createdAt,
  });

  factory CustomerReview.fromJson(Map<String, dynamic> json) {
    final rawName = json['customerName']?.toString().trim() ?? '';
    return CustomerReview(
      id: json['id']?.toString() ?? '',
      version: (json['version'] as num?)?.toInt() ?? 0,
      restaurantId: json['restaurantId']?.toString() ?? '',
      reservationId: json['reservationId']?.toString(),
      foodOrderId: json['foodOrderId']?.toString(),
      customerName: rawName.isNotEmpty ? rawName : 'Verified Diner',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      foodRating: (json['foodRating'] as num?)?.toInt(),
      serviceRating: (json['serviceRating'] as num?)?.toInt(),
      ambienceRating: (json['ambienceRating'] as num?)?.toInt(),
      comment: json['comment']?.toString() ?? '',
      ownerReply: json['ownerReply']?.toString(),
      status: json['status']?.toString() ?? 'VISIBLE',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

class ReviewRepository {
  ReviewRepository({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<List<CustomerReview>> getRestaurantReviews(
    String restaurantId, {
    int page = 0,
    int size = 30,
  }) async {
    final res = await _dio.get(
      '/restaurants/$restaurantId/reviews',
      queryParameters: <String, dynamic>{'page': page, 'size': size},
    );
    return _extractReviewPage(res.data);
  }

  Future<List<CustomerReview>> getOwnReviews({
    int page = 0,
    int size = 50,
  }) async {
    final res = await _dio.get(
      '/customer/reviews',
      queryParameters: <String, dynamic>{'page': page, 'size': size},
    );
    return _extractReviewPage(res.data);
  }

  Future<CustomerReview?> findOwnReviewForTarget({
    String? reservationId,
    String? foodOrderId,
  }) async {
    final cleanResId = reservationId?.trim() ?? '';
    final cleanFoodId = foodOrderId?.trim() ?? '';
    if (cleanResId.isEmpty && cleanFoodId.isEmpty) return null;
    try {
      final reviews = await getOwnReviews(size: 100);
      for (final review in reviews) {
        if (cleanResId.isNotEmpty && review.reservationId == cleanResId) {
          return review;
        }
        if (cleanFoodId.isNotEmpty && review.foodOrderId == cleanFoodId) {
          return review;
        }
      }
    } catch (_) {
      // Best-effort lookup; if backend doesn't return own review IDs yet, treat as new submission.
    }
    return null;
  }

  Future<CustomerReview> submitReview({
    String? reservationId,
    String? foodOrderId,
    String? existingReviewId,
    int existingReviewVersion = 0,
    required int rating,
    int? foodRating,
    int? serviceRating,
    int? ambienceRating,
    required String comment,
  }) async {
    final cleanExistingId = existingReviewId?.trim() ?? '';
    final cleanReservationId = reservationId?.trim() ?? '';
    final cleanFoodOrderId = foodOrderId?.trim() ?? '';
    if (cleanExistingId.isEmpty &&
        cleanReservationId.isEmpty &&
        cleanFoodOrderId.isEmpty) {
      throw StateError(
        'Cannot submit review without a completed booking or takeaway order reference.',
      );
    }

    final trimmedComment = comment.trim();
    if (cleanExistingId.isNotEmpty) {
      return updateReview(
        reviewId: cleanExistingId,
        version: existingReviewVersion,
        rating: rating,
        foodRating: foodRating,
        serviceRating: serviceRating,
        ambienceRating: ambienceRating,
        comment: trimmedComment,
      );
    }

    final payload = <String, dynamic>{
      if (cleanReservationId.isNotEmpty) 'reservationId': cleanReservationId,
      if (cleanFoodOrderId.isNotEmpty) 'foodOrderId': cleanFoodOrderId,
      'rating': rating,
      if (foodRating != null) 'foodRating': foodRating,
      if (serviceRating != null) 'serviceRating': serviceRating,
      if (ambienceRating != null) 'ambienceRating': ambienceRating,
      if (trimmedComment.isNotEmpty) 'comment': trimmedComment,
    };

    final idempotencyKey =
        'review-${DateTime.now().microsecondsSinceEpoch}';
    final options = Options(headers: <String, String>{
      'Idempotency-Key': idempotencyKey,
    });

    try {
      Response<dynamic> res;
      try {
        res = await _dio.post(
          '/customer/reviews',
          data: payload,
          options: options,
        );
      } on DioException catch (e) {
        final code = e.response?.statusCode ?? 0;
        if (code == 404 || code == 405 || code == 501) {
          res = await _dio.post(
            '/customer/reviews/submit',
            data: payload,
            options: options,
          );
        } else {
          rethrow;
        }
      }

      final data = res.data is Map ? res.data['data'] : null;
      if (data is Map) {
        return CustomerReview.fromJson(Map<String, dynamic>.from(data));
      }
      throw StateError('Unexpected empty response from review server.');
    } on DioException catch (e) {
      throw StateError(_extractErrorMessage(e));
    }
  }

  Future<CustomerReview> updateReview({
    required String reviewId,
    required int version,
    required int rating,
    int? foodRating,
    int? serviceRating,
    int? ambienceRating,
    required String comment,
  }) async {
    final trimmedComment = comment.trim();
    final payload = <String, dynamic>{
      'version': version,
      'rating': rating,
      if (foodRating != null) 'foodRating': foodRating,
      if (serviceRating != null) 'serviceRating': serviceRating,
      if (ambienceRating != null) 'ambienceRating': ambienceRating,
      if (trimmedComment.isNotEmpty) 'comment': trimmedComment,
    };
    try {
      final res = await _dio.put('/customer/reviews/$reviewId', data: payload);
      final data = res.data is Map ? res.data['data'] : null;
      if (data is Map) {
        return CustomerReview.fromJson(Map<String, dynamic>.from(data));
      }
      throw StateError('Unexpected empty response from review server.');
    } on DioException catch (e) {
      throw StateError(_extractErrorMessage(e));
    }
  }

  List<CustomerReview> _extractReviewPage(dynamic body) {
    if (body is! Map) return const <CustomerReview>[];
    final data = body['data'];
    final List<dynamic> list;
    if (data is Map && data['content'] is List) {
      list = data['content'] as List<dynamic>;
    } else if (data is List) {
      list = data;
    } else {
      return const <CustomerReview>[];
    }

    return list
        .whereType<Map>()
        .map((m) => CustomerReview.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  String _extractErrorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      final errors = data['errors'];
      if (errors is List && errors.isNotEmpty) {
        final msgs = errors
            .whereType<Map>()
            .map((m) => m['message']?.toString() ?? '')
            .where((s) => s.trim().isNotEmpty)
            .toList();
        if (msgs.isNotEmpty) return msgs.join('\n');
      }
      final raw = data['message'] ??
          (data['error'] is Map ? data['error']['message'] : null);
      final msg = raw?.toString().trim() ?? '';
      if (msg.isNotEmpty) return msg;
    }
    if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
      return 'Please log in with your customer account to submit a review.';
    }
    if (e.response?.statusCode == 409) {
      return 'Only completed bookings or takeaway orders can be reviewed.';
    }
    return 'Unable to save review right now. Please try again.';
  }
}
