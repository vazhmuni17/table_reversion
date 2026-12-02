import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/network/api_config.dart';
import '../features/session/data/owner_session_store.dart';
import '../features/session/models/owner_session.dart';
import 'web_notification_stub.dart'
    if (dart.library.js_interop) 'web_notification_web.dart';

class OwnerNotificationRecord {
  final String id;
  final String title;
  final String message;
  final String type;
  final String? referenceId;
  final bool read;

  const OwnerNotificationRecord({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.referenceId,
    required this.read,
  });

  factory OwnerNotificationRecord.fromJson(Map<String, dynamic> json) {
    return OwnerNotificationRecord(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      type: json['notificationType']?.toString() ?? 'SYSTEM',
      referenceId: json['referenceId']?.toString(),
      read: json['read'] == true || json['isRead'] == true || json['readFlag'] == true,
    );
  }
}

class OwnerNotificationService {
  OwnerNotificationService._();
  static final OwnerNotificationService instance = OwnerNotificationService._();

  static const MethodChannel _channel = MethodChannel('tech.dinibee/notifications');
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const String _seenStorageKey = 'dinibee_owner_seen_notif_ids';

  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  final Set<String> _seenIds = <String>{};
  Timer? _pollingTimer;
  bool _isPolling = false;
  bool _initialLoad = true;
  bool _requestedPermissionAfterAuth = false;
  String? _currentToken;
  String? _lastSyncedToken;

  void updateToken(String? token) {
    final cleanToken = token?.trim();
    if (cleanToken != null && cleanToken.isNotEmpty) {
      final tokenChanged = cleanToken != _currentToken;
      _currentToken = cleanToken;
      unawaited(_syncNativeConfig(cleanToken));
      if (!_requestedPermissionAfterAuth) {
        _requestedPermissionAfterAuth = true;
        unawaited(requestPermission());
      }
      if (_pollingTimer == null || tokenChanged) {
        startPolling();
      }
    } else {
      final hadToken = _currentToken != null && _currentToken!.isNotEmpty;
      _currentToken = null;
      _lastSyncedToken = null;
      _requestedPermissionAfterAuth = false;
      _initialLoad = true;
      unreadCount.value = 0;
      stopPolling();
      if (hadToken || !kIsWeb) {
        unawaited(_stopNativeSync());
      }
    }
  }

  Future<void> initialize() async {
    try {
      final savedStr = await _storage.read(key: _seenStorageKey);
      if (savedStr != null && savedStr.isNotEmpty) {
        _seenIds.addAll(savedStr.split(',').where((e) => e.trim().isNotEmpty));
      }
    } catch (_) {}

    await _pullNativeSeenIds();
    await requestPermission();

    final token = await _getToken();
    if (token != null && token.isNotEmpty) {
      await _syncNativeConfig(token);
      _requestedPermissionAfterAuth = true;
    }

    startPolling();
  }

  Future<void> requestPermission() async {
    if (kIsWeb) {
      await requestWebBrowserNotificationPermission();
      return;
    }
    try {
      await _channel.invokeMethod('requestPermission');
    } catch (_) {}
  }

  void startPolling() {
    _pollingTimer?.cancel();
    pollOnce();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) => pollOnce());
  }

  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<String?> _getToken({bool forceStore = false}) async {
    if (!forceStore && _currentToken != null && _currentToken!.isNotEmpty) {
      return _currentToken;
    }
    try {
      final session = await SecureOwnerSessionStore().read();
      final stored = session?.token.trim();
      if (stored != null && stored.isNotEmpty) {
        _currentToken = stored;
        return stored;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _syncNativeConfig(String? token) async {
    if (kIsWeb) return;
    final cleanToken = token?.trim() ?? '';
    if (cleanToken.isEmpty) return;
    if (cleanToken == _lastSyncedToken) return;
    _lastSyncedToken = cleanToken;
    try {
      await _channel.invokeMethod('syncNotificationConfig', {
        'baseUrl': ApiConfig.baseUrl,
        'accessToken': cleanToken,
        'notificationsPath': '/owner/notifications',
      });
    } catch (_) {}
  }

  Future<void> _stopNativeSync() async {
    if (kIsWeb) return;
    _lastSyncedToken = null;
    try {
      await _channel.invokeMethod('stopNotificationSync');
    } catch (_) {}
  }

  Future<void> _pullNativeSeenIds() async {
    if (kIsWeb) return;
    try {
      final nativeIds = await _channel.invokeMethod<List<dynamic>>('getSeenNotificationIds');
      if (nativeIds != null && nativeIds.isNotEmpty) {
        for (final item in nativeIds) {
          final id = item?.toString().trim() ?? '';
          if (id.isNotEmpty) {
            _seenIds.add(id);
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _pushNativeSeenIds(List<String> ids) async {
    if (kIsWeb || ids.isEmpty) return;
    try {
      await _channel.invokeMethod('markNotificationsSeen', {'ids': ids});
    } catch (_) {}
  }

  Future<String?> _tryRefreshToken() async {
    try {
      final store = SecureOwnerSessionStore();
      final session = await store.read();
      final rToken = session?.refreshToken.trim() ?? '';
      if (rToken.isEmpty) return null;

      final dio = Dio(BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ));

      final res = await dio.post(
        '/auth/refresh-token',
        data: {'refreshToken': rToken},
      );

      final envelope = res.data;
      final data = envelope is Map && envelope.containsKey('data') ? envelope['data'] : envelope;
      final newAccess = data is Map ? (data['accessToken'] ?? data['token'])?.toString().trim() : null;
      final newRefresh = data is Map ? data['refreshToken']?.toString().trim() : null;

      if (newAccess != null && newAccess.isNotEmpty && session != null) {
        final updated = OwnerSession(
          token: newAccess,
          refreshToken: (newRefresh != null && newRefresh.isNotEmpty) ? newRefresh : session.refreshToken,
          ownerId: session.ownerId,
          restaurantId: session.restaurantId,
          restaurantName: session.restaurantName,
          approvalStatus: session.approvalStatus,
          services: session.services,
        );
        await store.write(updated);
        _currentToken = newAccess;
        await _syncNativeConfig(newAccess);
        return newAccess;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> pollOnce() async {
    if (_isPolling) return;
    _isPolling = true;

    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return;

      await _syncNativeConfig(token);
      if (!_requestedPermissionAfterAuth) {
        _requestedPermissionAfterAuth = true;
        await requestPermission();
      }
      await _pullNativeSeenIds();

      final dio = Dio();
      Response response;
      try {
        response = await dio.get(
          '${ApiConfig.baseUrl}/owner/notifications?page=0&size=20',
          options: Options(
            headers: {'Authorization': 'Bearer $token'},
            sendTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
          ),
        );
      } on DioException catch (dioErr) {
        if (dioErr.response?.statusCode == 401) {
          // Check if main interceptor already rotated & stored a fresh token.
          final latestStored = await _getToken(forceStore: true);
          String? retryToken = (latestStored != null && latestStored != token) ? latestStored : null;
          retryToken ??= await _tryRefreshToken();
          if (retryToken != null && retryToken.isNotEmpty) {
            await _syncNativeConfig(retryToken);
            response = await dio.get(
              '${ApiConfig.baseUrl}/owner/notifications?page=0&size=20',
              options: Options(
                headers: {'Authorization': 'Bearer $retryToken'},
                sendTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 10),
              ),
            );
          } else {
            return;
          }
        } else {
          rethrow;
        }
      }

      final content = response.data?['data']?['content'];
      if (content is! List) return;

      final list = content
          .whereType<Map>()
          .map((m) => OwnerNotificationRecord.fromJson(Map<String, dynamic>.from(m)))
          .toList();

      final unreadList = list.where((n) => !n.read).toList();
      unreadCount.value = unreadList.length;

      final newlySeen = <String>[];
      if (_initialLoad) {
        _initialLoad = false;
        for (final n in unreadList) {
          if (!_seenIds.contains(n.id)) {
            _seenIds.add(n.id);
            newlySeen.add(n.id);
            _dispatchNotification(n);
          }
        }
        await _saveSeenIds(newlySeen: newlySeen);
        return;
      }

      for (final n in unreadList) {
        if (!_seenIds.contains(n.id)) {
          _seenIds.add(n.id);
          newlySeen.add(n.id);
          _dispatchNotification(n);
        }
      }
      await _saveSeenIds(newlySeen: newlySeen);
    } catch (e) {
      if (e is! DioException || e.response?.statusCode != 401) {
        debugPrint('Owner notification polling error: $e');
      }
    } finally {
      _isPolling = false;
    }
  }

  void _dispatchNotification(OwnerNotificationRecord n) {
    // 1. Outside Notification (Native System Tray in Android notification bar / Web)
    _showNativeNotification(n);

    // 2. Inside Notification (Subtle haptic/sound)
    _showInAppNotification(n);
  }

  Future<void> _showNativeNotification(OwnerNotificationRecord n) async {
    if (kIsWeb) {
      await showWebBrowserNotification(n.title, n.message, tag: n.id);
      return;
    }
    try {
      final id = n.id.hashCode & 0x7fffffff;
      await _channel.invokeMethod('showNotification', {
        'id': id == 0 ? 10002 : id,
        'dedupKey': n.id,
        'title': n.title,
        'message': n.message,
        'payload': n.referenceId ?? '',
      });
    } catch (e) {
      debugPrint('Native owner notification dispatch error: $e');
    }
  }

  void _showInAppNotification(OwnerNotificationRecord n) {
    try {
      HapticFeedback.lightImpact();
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  Future<void> _saveSeenIds({List<String> newlySeen = const <String>[]}) async {
    await _pushNativeSeenIds(newlySeen);
    try {
      final toSave = _seenIds.toList();
      if (toSave.length > 200) {
        toSave.removeRange(0, toSave.length - 200);
      }
      await _storage.write(key: _seenStorageKey, value: toSave.join(','));
    } catch (_) {}
  }
}
