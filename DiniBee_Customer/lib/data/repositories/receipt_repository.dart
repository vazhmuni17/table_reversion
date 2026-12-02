import 'package:dio/dio.dart';
import '../../core/api_client.dart';

class LiveReceiptData {
  const LiveReceiptData({required this.reservation, required this.orders});
  final Map<String, dynamic> reservation;
  final List<Map<String, dynamic>> orders;
}

class ReceiptRepository {
  final Dio _dio = ApiClient().dio;

  Future<LiveReceiptData> load(String reservationId) async {
    final reservationRes = await _dio.get('/customer/reservations/$reservationId');
    final r0 = reservationRes.data is Map ? reservationRes.data['data'] : null;
    if (r0 is! Map) throw StateError('Reservation not found');
    final reservation = Map<String, dynamic>.from(r0);

    final orders = <Map<String, dynamic>>[];
    var page = 0;
    while (true) {
      final res = await _dio.get('/customer/orders', queryParameters: {'page': page, 'size': 100});
      final data = res.data is Map ? res.data['data'] : null;
      final content = data is Map ? data['content'] : null;
      if (content is! List || content.isEmpty) break;
      for (final raw in content) {
        if (raw is Map && raw['reservationId']?.toString() == reservationId) {
          orders.add(Map<String, dynamic>.from(raw));
        }
      }
      if (data is! Map || data['last'] == true || content.length < 100) break;
      page++;
    }
    return LiveReceiptData(reservation: reservation, orders: orders);
  }
}
