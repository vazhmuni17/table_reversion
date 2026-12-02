import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import '../models.dart';

class DiscoveryRepository {
  final Dio _dio = ApiClient().dio;

  Future<List<Restaurant>> getRestaurants() => searchRestaurants();

  Future<List<Restaurant>> searchRestaurants({String? serviceType}) async {
    try {
      final response = await _dio.get('/restaurants/search', queryParameters: {if (serviceType != null) 'serviceType': serviceType});
      
      if (response.statusCode == 200) {
        final data = response.data;
        if (data != null && data['data'] != null && data['data']['content'] != null) {
          final List<dynamic> content = data['data']['content'];
          
          return content.map((json) {
            String cuisineStr = 'Various';
            if (json['cuisines'] != null && json['cuisines'] is List && (json['cuisines'] as List).isNotEmpty) {
              cuisineStr = (json['cuisines'] as List).join(', ');
            } else if (json['cuisine'] != null) {
              cuisineStr = json['cuisine'].toString();
            }

            final ratingVal = json['averageRating'] ?? json['rating'] ?? 0;
            final double rating = (ratingVal is num) ? ratingVal.toDouble() : 0.0;
            final reviewVal = json['reviewCount'] ?? json['ratingsCount'] ?? 0;
            final int reviews = (reviewVal is num) ? reviewVal.toInt() : 0;

            final String restId = json['id']?.toString() ?? 'unknown-id';
            final String restName = json['restaurantName'] ?? json['name'] ?? 'Unknown';

            return Restaurant(
              id: restId,
              name: restName,
              cuisine: cuisineStr,
              diningStyle: json['diningStyle']?.toString() ?? '',
              rating: rating,
              reviewCount: reviews,
              waitTime: json['nextAvailableTime']?.toString() ?? '',
              distance: json['distanceKm'] != null ? '${json['distanceKm']} km' : '',
              priceLevel: json['priceRange']?.toString() ?? '',
              image: json['coverImageUrl']?.toString() ?? json['logoUrl']?.toString() ?? '',
              logoImage: json['logoUrl']?.toString() ?? '',
              coverImage: json['coverImageUrl']?.toString() ?? '',
              address: json['addressLine1']?.toString() ?? '',
              city: json['city']?.toString() ?? '',
            );
          }).toList();
        }
      }
      return [];
    } catch (e) {
      debugPrint('Error searching restaurants: $e');
      return []; // Return empty or throw based on app preference
    }
  }
  Future<Restaurant?> getRestaurant(String id) async {
    try {
      final response = await _dio.get('/restaurants/$id');
      final dynamic detail = response.data is Map ? response.data['data'] : null;
      if (detail is! Map) return null;
      final dynamic raw = detail['restaurant'] ?? detail;
      if (raw is! Map) return null;
      String cuisine = 'Various';
      if (raw['cuisines'] is List && (raw['cuisines'] as List).isNotEmpty) cuisine = (raw['cuisines'] as List).join(', ');
      final ratingVal = raw['averageRating'] ?? 0;
      final double rating = ratingVal is num ? ratingVal.toDouble() : 0.0;
      final reviewVal = raw['reviewCount'] ?? 0;
      final int reviews = reviewVal is num ? reviewVal.toInt() : 0;

      final parts = <String>[
        raw['addressLine1']?.toString() ?? '',
        detail['addressLine2']?.toString() ?? '',
        raw['city']?.toString() ?? '',
        detail['state']?.toString() ?? '',
        detail['postalCode']?.toString() ?? '',
        detail['country']?.toString() ?? '',
      ].where((e) => e.trim().isNotEmpty).toList();
      return Restaurant(id: '${raw['id'] ?? id}', name: '${raw['restaurantName'] ?? ''}', cuisine: cuisine, diningStyle: '${raw['diningStyle'] ?? ''}',
        rating: rating, reviewCount: reviews, waitTime: '', distance: '', priceLevel: '',
        image: '${raw['coverImageUrl'] ?? raw['logoUrl'] ?? ''}', logoImage: '${raw['logoUrl'] ?? ''}', coverImage: '${raw['coverImageUrl'] ?? ''}',
        restaurantType: '${detail['restaurantType'] ?? ''}', address: parts.join(', '), city: '${raw['city'] ?? ''}',
        openingTime: '${detail['openingTime'] ?? ''}', closingTime: '${detail['closingTime'] ?? ''}', closedToday: detail['closedToday'] == true);
    } catch (_) { return null; }
  }

  Future<String?> getRestaurantPhone(String id) async {
    try {
      final response = await _dio.get('/restaurants/$id');
      final dynamic detail = response.data is Map ? response.data['data'] : null;
      if (detail is! Map) return null;
      final phone = detail['phone']?.toString().trim();
      return phone == null || phone.isEmpty ? null : phone;
    } catch (_) {
      return null;
    }
  }

}
