import 'package:dio/dio.dart';
import '../../core/api_client.dart';

class TakeawayPickupSlot {
  const TakeawayPickupSlot({required this.startsAt, required this.label});
  final String startsAt;
  final String label;
}

class TakeawaySlotRepository {
  final Dio _dio = ApiClient().dio;

  Future<List<TakeawayPickupSlot>> list(String restaurantId, DateTime date) async {
    if (restaurantId.isEmpty) return const [];
    final d = '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final response = await _dio.get('/restaurants/$restaurantId/takeaway-slots', queryParameters: {'date': d});
    final raw = response.data is Map ? response.data['data'] : null;
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => TakeawayPickupSlot(
      startsAt: (e['startsAt'] ?? '').toString(),
      label: (e['label'] ?? '').toString(),
    )).where((e) => e.startsAt.isNotEmpty && e.label.isNotEmpty).toList();
  }
}
