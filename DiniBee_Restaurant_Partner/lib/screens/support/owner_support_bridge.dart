import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_config.dart';
import '../../features/session/data/owner_session_store.dart';

class OwnerTicketTimelineItem {
  OwnerTicketTimelineItem({required this.title, required this.timestamp, this.subtitle, this.isCompleted = false, this.isCurrent = false});
  final String title;
  final String timestamp;
  final String? subtitle;
  final bool isCompleted;
  final bool isCurrent;
}

class OwnerTicketMessage {
  OwnerTicketMessage({required this.sender, required this.time, required this.text, this.isSupport = true, this.hasImage = false, this.attachmentUrl});
  final String sender;
  final String time;
  final String text;
  final bool isSupport;
  final bool hasImage;
  final String? attachmentUrl;
}

class OwnerSupportTicketModel {
  OwnerSupportTicketModel({required this.id, required this.version, required this.ticketId, required this.category, required this.subject, required this.description, required this.createdDate, this.status = 'OPEN', this.attachmentPath, List<OwnerTicketMessage>? initialMessages}) : messages = initialMessages ?? [];
  final String id;
  int version;
  final String ticketId;
  final String category;
  final String subject;
  final String description;
  final String createdDate;
  String status;
  final String? attachmentPath;
  final List<OwnerTicketMessage> messages;

  factory OwnerSupportTicketModel.fromJson(Map<String, dynamic> j) => OwnerSupportTicketModel(
    id: '${j['id'] ?? ''}',
    version: (j['version'] as num?)?.toInt() ?? 0,
    ticketId: '${j['ticketNumber'] ?? ''}',
    category: '${j['category'] ?? ''}',
    subject: '${j['subject'] ?? ''}',
    description: '${j['description'] ?? ''}',
    createdDate: _formatDate(j['createdAt']),
    status: '${j['status'] ?? 'OPEN'}',
  );
}

class OwnerSupportTicketBridge extends ChangeNotifier {
  static final OwnerSupportTicketBridge instance = OwnerSupportTicketBridge._internal();
  OwnerSupportTicketBridge._internal();

  final Dio _dio = Dio(BaseOptions(baseUrl: ApiConfig.baseUrl, connectTimeout: const Duration(seconds: 30), receiveTimeout: const Duration(seconds: 30), headers: {'Accept':'application/json','Content-Type':'application/json'}));
  final SecureOwnerSessionStore _store = SecureOwnerSessionStore();
  final List<OwnerSupportTicketModel> _tickets = [];
  OwnerSupportTicketModel? _activeTicket;
  bool loading = false;
  String? error;

  List<OwnerSupportTicketModel> get tickets => List.unmodifiable(_tickets);
  OwnerSupportTicketModel? get activeTicket => _activeTicket;

  Future<Options> _options({bool idempotent = false}) async {
    final session = await _store.read();
    if (session == null || session.token.trim().isEmpty) throw Exception('Owner session expired. Please sign in again.');
    return Options(headers: {
      'Authorization': 'Bearer ${session.token}',
      if (idempotent) 'Idempotency-Key': '${DateTime.now().microsecondsSinceEpoch}',
    });
  }

  static dynamic _data(dynamic body) => body is Map ? (body['data'] ?? body) : body;
  static List<dynamic> _content(dynamic body) {
    final d = _data(body);
    if (d is List) return d;
    if (d is Map) {
      final c = d['content'] ?? d['items'];
      if (c is List) return c;
    }
    return const [];
  }

  Future<void> loadTickets() async {
    loading = true; error = null; notifyListeners();
    try {
      final r = await _dio.get('/owner/support/tickets', queryParameters: {'page':0,'size':100}, options: await _options());
      _tickets
        ..clear()
        ..addAll(_content(r.data).whereType<Map>().map((e) => OwnerSupportTicketModel.fromJson(Map<String,dynamic>.from(e))));
      if (_activeTicket != null) {
        final i = _tickets.indexWhere((e) => e.id == _activeTicket!.id);
        _activeTicket = i >= 0 ? _tickets[i] : null;
      }
    } on DioException catch (e) { error = _message(e); }
    catch (e) { error = e.toString().replaceFirst('Exception: ', ''); }
    finally { loading = false; notifyListeners(); }
  }

  Future<OwnerSupportTicketModel> createTicket({required String category, required String subject, required String description, String? attachmentPath}) async {
    // Backend SupportPriority is LOW, NORMAL, HIGH, URGENT. "MEDIUM" caused
    // every new Partner support chat/ticket to fail with HTTP 400.
    final r = await _dio.post('/owner/support/tickets', data: {'category':category.trim(),'subject':subject.trim(),'description':description.trim(),'priority':'NORMAL'}, options: await _options(idempotent:true));
    final raw = _data(r.data);
    final ticket = OwnerSupportTicketModel.fromJson(Map<String,dynamic>.from(raw as Map));
    _tickets.insert(0,ticket); _activeTicket=ticket; notifyListeners();
    return ticket;
  }

  Future<void> selectTicket(OwnerSupportTicketModel ticket) async {
    _activeTicket = ticket; notifyListeners();
    await loadMessages(ticket.id);
  }

  Future<void> loadMessages(String ticketId) async {
    if (_activeTicket?.id != ticketId) return;
    try {
      final r = await _dio.get('/owner/support/tickets/$ticketId/messages', queryParameters:{'page':0,'size':100}, options:await _options());
      final list = _content(r.data).whereType<Map>().map((e) {
        final j=Map<String,dynamic>.from(e);
        final support=j['fromSupport']==true;
        final attachment=j['attachmentUrl']?.toString();
        return OwnerTicketMessage(sender:support?'DiniBee Support':'You', time:_formatDate(j['createdAt']), text:'${j['message'] ?? ''}', isSupport:support, hasImage:attachment?.isNotEmpty==true, attachmentUrl:attachment);
      }).toList();
      _activeTicket!.messages..clear()..addAll(list);
      notifyListeners();
    } on DioException catch(e) { error=_message(e); notifyListeners(); }
  }

  Future<OwnerSupportTicketModel?> ensureLiveChat() async {
    if (_activeTicket != null && _activeTicket!.status.toUpperCase() != 'CLOSED') {
      await loadMessages(_activeTicket!.id);
      return _activeTicket;
    }
    await loadTickets();
    final open = _tickets.where((t) =>
      t.category.toUpperCase() == 'LIVE_CHAT' && t.status.toUpperCase() != 'CLOSED').toList();
    if (open.isNotEmpty) {
      _activeTicket = open.first;
      notifyListeners();
      await loadMessages(_activeTicket!.id);
      return _activeTicket;
    }
    return createTicket(
      category: 'LIVE_CHAT',
      subject: 'Restaurant Partner Live Chat',
      description: 'Live chat support conversation',
    );
  }

  Future<void> addMessage(String text) async {
    if (text.trim().isEmpty) return;
    var ticket = _activeTicket ?? await ensureLiveChat();
    if (ticket == null) throw Exception('Unable to open live support conversation.');
    try {
      await _dio.post('/owner/support/tickets/${ticket.id}/messages', data:{'message':text.trim()}, options:await _options(idempotent:true));
    } on DioException catch (e) {
      // A support ticket can be closed by an admin while this screen still has
      // the previous ticket cached. The backend correctly returns 409 in that
      // case. Refresh the ticket state and retry once on a current live chat.
      if (e.response?.statusCode != 409) rethrow;

      _activeTicket = null;
      await loadTickets();
      final open = _tickets.where((t) =>
        t.category.toUpperCase() == 'LIVE_CHAT' &&
        t.status.toUpperCase() != 'CLOSED').toList();
      if (open.isNotEmpty) {
        _activeTicket = open.first;
        notifyListeners();
        ticket = _activeTicket!;
      } else {
        ticket = await createTicket(
          category: 'LIVE_CHAT',
          subject: 'Restaurant Partner Live Chat',
          description: 'Live chat support conversation',
        );
      }
      await _dio.post('/owner/support/tickets/${ticket.id}/messages', data:{'message':text.trim()}, options:await _options(idempotent:true));
    }
    await loadMessages(ticket.id);
  }

  static String _message(DioException e) {
    final d=e.response?.data;
    if(d is Map) return '${d['message'] ?? d['error'] ?? 'Support request failed.'}';
    return 'Support request failed (${e.response?.statusCode ?? 'network'}).';
  }
}

String _formatDate(dynamic value) {
  if(value==null) return '';
  final d=DateTime.tryParse(value.toString())?.toLocal();
  if(d==null) return value.toString();
  const m=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  final h=d.hour==0?12:(d.hour>12?d.hour-12:d.hour);
  final ap=d.hour>=12?'PM':'AM';
  return '${d.day.toString().padLeft(2,'0')} ${m[d.month-1]} ${d.year}, ${h.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')} $ap';
}
