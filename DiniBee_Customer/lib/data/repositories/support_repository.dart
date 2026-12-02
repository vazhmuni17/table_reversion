import 'package:dio/dio.dart';
import '../../core/api_client.dart';

class SupportRepository {
  final Dio _dio = ApiClient().dio;
  String _key() => '${DateTime.now().microsecondsSinceEpoch}';
  Map<String,dynamic> _data(dynamic r) => r is Map && r['data'] is Map ? Map<String,dynamic>.from(r['data']) : <String,dynamic>{};

  Future<List<Map<String,dynamic>>> listTickets() async {
    final out=<Map<String,dynamic>>[]; var page=0;
    while(true){
      final r=await _dio.get('/customer/support/tickets',queryParameters:{'page':page,'size':100}); final d=_data(r.data); final c=d['content'];
      if(c is! List || c.isEmpty) break; out.addAll(c.whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
      if(d['last']==true || c.length<100) break; page++;
    }
    return out;
  }

  Future<Map<String,dynamic>> createTicket({required String category,required String subject,required String description}) async {
    // Backend SupportPriority is LOW, NORMAL, HIGH, URGENT. "MEDIUM" is not
    // a valid enum value and makes Spring reject ticket creation with HTTP 400.
    final r=await _dio.post('/customer/support/tickets',options:Options(headers:{'Idempotency-Key':_key()}),data:{'category':category,'subject':subject,'description':description,'priority':'NORMAL'});
    return _data(r.data);
  }

  Future<List<Map<String,dynamic>>> listMessages(String id) async {
    final out=<Map<String,dynamic>>[]; var page=0;
    while(true){ final r=await _dio.get('/customer/support/tickets/$id/messages',queryParameters:{'page':page,'size':100}); final d=_data(r.data); final c=d['content'];
      if(c is! List || c.isEmpty) break; out.addAll(c.whereType<Map>().map((e)=>Map<String,dynamic>.from(e))); if(d['last']==true || c.length<100) break; page++; }
    return out;
  }

  Future<void> sendMessage(String id,String message) async { await _dio.post('/customer/support/tickets/$id/messages',options:Options(headers:{'Idempotency-Key':_key()}),data:{'message':message}); }
}
