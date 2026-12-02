import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import '../models.dart';

class MenuRepository {
  final Dio _dio = ApiClient().dio;

  Future<List<Dish>> getRestaurantMenu(String restaurantId, {String? serviceType}) async {
    try {
      final response = await _dio.get(
        '/restaurants/$restaurantId/menu',
        queryParameters: {if (serviceType != null) 'serviceType': serviceType},
      );
      
      if (response.statusCode == 200) {
        final data = response.data;
        if (data != null && data['data'] != null && data['data']['content'] != null) {
          final List<dynamic> content = data['data']['content'];
          
          return content.map((json) {
            final priceVal = json['sellingPrice'] ?? json['discountPrice'] ?? json['basePrice'] ?? json['price'] ?? 0;
            final double price = (priceVal is num) ? priceVal.toDouble() : 0.0;
            final String? badge = json['specialTag'] ?? (json['featured'] == true ? 'Featured' : null);

            final rawImage = json['imageUrl']?.toString().trim();
            // Never replace a missing backend image with the same fake food photo.
            // BackendImage will render a neutral restaurant icon when no image exists.
            final String image = (rawImage != null && rawImage.isNotEmpty) ? rawImage : '';

            return Dish(
              id: json['id']?.toString() ?? 'unknown-dish',
              name: json['name'] ?? 'Unknown Dish',
              description: json['description'] ?? '',
              price: price,
              image: image,
              badge: badge,
              category: (json['categoryName'] ?? json['category']?['name'] ?? json['category'] ?? 'All').toString(),
            );
          }).toList();
        }
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching menu: $e');
      return [];
    }
  }
}
