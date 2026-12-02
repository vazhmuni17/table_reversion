import 'package:dio/dio.dart';
import '../../core/api_client.dart';

class LiveDiniTicket {
  const LiveDiniTicket({required this.id, required this.ticketNumber, required this.restaurantId, required this.queuePosition, required this.estimatedWaitMinutes, required this.status});
  final String id, ticketNumber, restaurantId, status;
  final int queuePosition, estimatedWaitMinutes;
  factory LiveDiniTicket.fromJson(Map json) => LiveDiniTicket(
    id: '${json['id'] ?? ''}', ticketNumber: '${json['ticketNumber'] ?? ''}', restaurantId: '${json['restaurantId'] ?? ''}',
    queuePosition: (json['queuePosition'] as num?)?.toInt() ?? 0, estimatedWaitMinutes: (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
    status: '${json['status'] ?? ''}',
  );
}

class DiniTicketRepository {
  final Dio _dio = ApiClient().dio;
  Future<LiveDiniTicket> create(String restaurantId, {int guestCount = 1}) async {
    final r = await _dio.post('/customer/dinitickets', data: {'restaurantId': restaurantId, 'guestCount': guestCount}, options: Options(headers: {'Idempotency-Key':'diniticket-${DateTime.now().microsecondsSinceEpoch}'}));
    return LiveDiniTicket.fromJson(Map<String,dynamic>.from(r.data['data'] as Map));
  }

  Future<String> createPreorder({required String restaurantId,required String ticketId,required List<Map<String,dynamic>> items,String? specialInstructions}) async {
    final r=await _dio.post('/customer/orders',options:Options(headers:{'Idempotency-Key':'dt-order-${DateTime.now().microsecondsSinceEpoch}'}),data:{'restaurantId':restaurantId,'orderType':'DINITICKET_PREORDER','reservationId':null,'diniTicketId':ticketId,'items':items,'specialInstructions':specialInstructions});
    final d=r.data is Map?r.data['data']:null;
    if(d is! Map||'${d['id']??''}'.isEmpty) throw Exception('Unable to create DiniTicket preorder');
    return '${d['id']}';
  }

  Future<String?> preorderIdForTicket(String ticketId) async {
    var page = 0;
    const size = 100;
    while (page < 1000) {
      final r = await _dio.get('/customer/orders', queryParameters: {'page': page, 'size': size});
      final data = r.data is Map ? r.data['data'] : null;
      final content = data is Map ? data['content'] : null;
      if (content is! List || content.isEmpty) return null;
      for (final raw in content) {
        if (raw is Map &&
            raw['orderType']?.toString().toUpperCase() == 'DINITICKET_PREORDER' &&
            raw['diniTicketId']?.toString() == ticketId) {
          final id = raw['id']?.toString() ?? '';
          if (id.isNotEmpty) return id;
        }
      }
      final last = data['last'] == true;
      final totalPages = data['totalPages'] is num ? (data['totalPages'] as num).toInt() : 0;
      if (last || (totalPages > 0 && page + 1 >= totalPages) || content.length < size) return null;
      page++;
    }
    return null;
  }


  Future<LiveDiniTicket?> latestActiveForRestaurant(String restaurantId) async {
    const activeStatuses = <String>{'WAITING', 'CALLED', 'ARRIVED', 'SEATED', 'HANDED_OVER'};
    var page = 0;
    const size = 100;
    while (page < 1000) {
      final r = await _dio.get('/customer/dinitickets/all', queryParameters: {'page': page, 'size': size});
      final data = r.data is Map ? r.data['data'] : null;
      final content = data is Map ? data['content'] : null;
      if (content is! List || content.isEmpty) return null;
      for (final raw in content) {
        if (raw is! Map) continue;
        final ticket = LiveDiniTicket.fromJson(raw);
        if (ticket.restaurantId == restaurantId && activeStatuses.contains(ticket.status.toUpperCase())) {
          return ticket;
        }
      }
      final last = data['last'] == true;
      final totalPages = data['totalPages'] is num ? (data['totalPages'] as num).toInt() : 0;
      if (last || (totalPages > 0 && page + 1 >= totalPages) || content.length < size) return null;
      page++;
    }
    return null;
  }

  Future<List<LiveDiniTicket>> current() async {
    final r = await _dio.get('/customer/dinitickets/current');
    final data = r.data['data'];
    if (data is! List) return const [];
    return data.whereType<Map>().map((e)=>LiveDiniTicket.fromJson(e)).toList();
  }
  Future<LiveDiniTicket> get(String id) async {
    final r=await _dio.get('/customer/dinitickets/$id');
    return LiveDiniTicket.fromJson(Map<String,dynamic>.from(r.data['data'] as Map));
  }
}
