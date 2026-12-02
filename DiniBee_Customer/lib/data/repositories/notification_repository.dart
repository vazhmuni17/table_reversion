import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api_client.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.referenceType,
    this.referenceId,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final String? referenceType;
  final String? referenceId;
  final bool read;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is String) {
        return DateTime.tryParse(value) ?? DateTime.now();
      }
      return DateTime.now();
    }

    return AppNotification(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      type: json['notificationType']?.toString() ?? 'SYSTEM',
      referenceType: json['referenceType']?.toString(),
      referenceId: json['referenceId']?.toString(),
      read: json['read'] == true || json['readFlag'] == true,
      createdAt: parseDate(json['createdAt']),
    );
  }

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      title: title,
      message: message,
      type: type,
      referenceType: referenceType,
      referenceId: referenceId,
      read: read ?? this.read,
      createdAt: createdAt,
    );
  }

  String get category {
    final t = type.toUpperCase();
    if (t.contains('RESERVATION') || t.contains('BOOKING')) return 'Bookings';
    if (t.contains('ORDER') || t.contains('TAKEAWAY') || t.contains('TICKET')) return 'Orders';
    if (t.contains('PROMO') || t.contains('OFFER') || t.contains('DISCOUNT')) return 'Promos';
    if (t.contains('PAYMENT') || t.contains('REFUND') || t.contains('WALLET')) return 'Payments';
    return 'Updates';
  }

  IconData get icon {
    final t = type.toUpperCase();
    if (t.contains('RESERVATION') || t.contains('BOOKING')) return Icons.table_restaurant_rounded;
    if (t.contains('TAKEAWAY') || t.contains('ORDER')) return Icons.shopping_bag_outlined;
    if (t.contains('TICKET')) return Icons.confirmation_number_outlined;
    if (t.contains('PROMO') || t.contains('OFFER')) return Icons.local_offer_outlined;
    if (t.contains('PAYMENT')) return Icons.account_balance_wallet_outlined;
    if (t.contains('REFUND')) return Icons.replay_rounded;
    if (t.contains('ALERT') || t.contains('WARNING')) return Icons.warning_amber_rounded;
    return Icons.notifications_outlined;
  }

  Color get iconColor {
    final t = type.toUpperCase();
    if (t.contains('CONFIRMED') || t.contains('READY') || t.contains('SUCCESS')) return const Color(0xFF1E8E3E);
    if (t.contains('CANCEL') || t.contains('REJECT') || t.contains('FAILED')) return const Color(0xFFD93025);
    if (t.contains('PROMO') || t.contains('OFFER')) return const Color(0xFFD97706);
    if (t.contains('ORDER') || t.contains('TAKEAWAY')) return const Color(0xFF2563EB);
    return const Color(0xFFD97706);
  }

  String get timeAgo {
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
}

class NotificationRepository {
  final Dio _dio = ApiClient().dio;

  Future<List<AppNotification>> getNotifications({int page = 0, int size = 50}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('bookeat_customer_jwt');
      if (token == null || token.trim().isEmpty) {
        return [];
      }

      final response = await _dio.get(
        '/customer/notifications',
        queryParameters: {'page': page, 'size': size},
      );
      final data = response.data is Map ? response.data['data'] : null;
      final content = data is Map ? data['content'] : null;
      if (content is! List) return [];
      return content
          .whereType<Map>()
          .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) {
        debugPrint('Error fetching notifications: $e');
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
      return [];
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final list = await getNotifications(page: 0, size: 50);
      return list.where((n) => !n.read).length;
    } catch (e) {
      return 0;
    }
  }

  Future<bool> markAsRead(String id) async {
    try {
      await _dio.put('/customer/notifications/$id/read');
      return true;
    } catch (e) {
      debugPrint('Error marking notification read: $e');
      return false;
    }
  }

  Future<bool> markAllAsRead() async {
    try {
      await _dio.put('/customer/notifications/read-all');
      return true;
    } catch (e) {
      debugPrint('Error marking all notifications read: $e');
      return false;
    }
  }
}
