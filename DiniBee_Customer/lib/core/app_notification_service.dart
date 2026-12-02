import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'web_notification_stub.dart'
    if (dart.library.js_interop) 'web_notification_web.dart';
import '../data/repositories/notification_repository.dart';

class CustomerNotificationService {
  CustomerNotificationService._();
  static final CustomerNotificationService instance = CustomerNotificationService._();

  static const MethodChannel _channel = MethodChannel('tech.dinibee/notifications');
  static const String _seenKey = 'dinibee_customer_seen_notif_ids';
  static const String _tokenKey = 'bookeat_customer_jwt';

  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  final Set<String> _seenIds = <String>{};
  Timer? _pollingTimer;
  bool _isPolling = false;
  bool _initialLoad = true;
  bool _requestedPermissionAfterAuth = false;
  String? _lastSyncedToken;
  DateTime? _checkoutActiveSince;

  static bool isCheckoutInProgress = false;
  static String? pendingCheckoutOrderId;
  static String? pendingCheckoutOrderNumber;
  final List<AppNotification> _deferredCheckoutNotifications = <AppNotification>[];

  static void onCheckoutSuccess(String? orderId) {
    isCheckoutInProgress = false;
    instance._checkoutActiveSince = null;
    instance._releaseDeferred(orderId, isSuccess: true);
  }

  static void onCheckoutCancelled(String? orderId, [String? orderNumber]) {
    isCheckoutInProgress = false;
    instance._checkoutActiveSince = null;
    instance._releaseDeferred(orderId, isSuccess: false, orderNumber: orderNumber);
  }

  void _releaseDeferred(String? orderId, {required bool isSuccess, String? orderNumber}) {
    final newlySeen = <String>[];
    if (isSuccess) {
      for (final n in _deferredCheckoutNotifications) {
        if (!_seenIds.contains(n.id)) {
          _seenIds.add(n.id);
          newlySeen.add(n.id);
          _dispatchNotification(n);
        }
      }
    } else {
      for (final n in _deferredCheckoutNotifications) {
        if (_seenIds.add(n.id)) {
          newlySeen.add(n.id);
        }
      }
    }
    _deferredCheckoutNotifications.clear();
    _saveSeenIds(newlySeen: newlySeen);
  }

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_seenKey) ?? <String>[];
      _seenIds.addAll(saved);
    } catch (_) {}

    await _pullNativeSeenIds();

    // Request native status bar permission on Android 13+
    await requestPermission();

    final token = await _getToken();
    if (token != null && token.isNotEmpty) {
      await _syncNativeConfig(token);
      _requestedPermissionAfterAuth = true;
    }

    // Start background sync
    startPolling();
  }

  Future<void> onAuthenticated() async {
    final token = await _getToken();
    if (token != null && token.isNotEmpty) {
      await _syncNativeConfig(token);
      if (!_requestedPermissionAfterAuth) {
        _requestedPermissionAfterAuth = true;
        await requestPermission();
      }
    }
    startPolling();
  }

  Future<void> onLogout() async {
    _lastSyncedToken = null;
    _requestedPermissionAfterAuth = false;
    _initialLoad = true;
    unreadCount.value = 0;
    isCheckoutInProgress = false;
    _checkoutActiveSince = null;
    _deferredCheckoutNotifications.clear();
    if (!kIsWeb) {
      try {
        await _channel.invokeMethod('stopNotificationSync');
      } catch (_) {}
    }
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

  Future<String?> _getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);
      if (token != null && token.trim().isNotEmpty) {
        return token.trim();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _syncNativeConfig(String? token) async {
    if (kIsWeb) return;
    final cleanToken = token?.trim() ?? '';
    if (cleanToken.isEmpty) {
      if (_lastSyncedToken != null) {
        _lastSyncedToken = null;
        try {
          await _channel.invokeMethod('stopNotificationSync');
        } catch (_) {}
      }
      return;
    }
    if (cleanToken == _lastSyncedToken) return;
    _lastSyncedToken = cleanToken;
    try {
      await _channel.invokeMethod('syncNotificationConfig', {
        'baseUrl': ApiClient().dio.options.baseUrl,
        'accessToken': cleanToken,
        'notificationsPath': '/customer/notifications',
      });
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

  void _enforceCheckoutTimeout() {
    if (!isCheckoutInProgress) {
      _checkoutActiveSince = null;
      return;
    }
    _checkoutActiveSince ??= DateTime.now();
    if (DateTime.now().difference(_checkoutActiveSince!) > const Duration(seconds: 90)) {
      isCheckoutInProgress = false;
      _checkoutActiveSince = null;
      if (_deferredCheckoutNotifications.isNotEmpty) {
        _releaseDeferred(pendingCheckoutOrderId, isSuccess: true);
      }
    }
  }

  Future<void> pollOnce() async {
    if (_isPolling) return;
    _isPolling = true;

    try {
      _enforceCheckoutTimeout();

      final token = await _getToken();
      await _syncNativeConfig(token);
      if (token == null) {
        // Not logged in; do not poll protected customer endpoints
        unreadCount.value = 0;
        return;
      }

      if (!_requestedPermissionAfterAuth) {
        _requestedPermissionAfterAuth = true;
        await requestPermission();
      }

      await _pullNativeSeenIds();

      final list = await NotificationRepository().getNotifications(page: 0, size: 20);
      final unreadList = list.where((n) => !n.read).toList();
      unreadCount.value = unreadList.length;

      final newlySeen = <String>[];

      if (_initialLoad) {
        _initialLoad = false;
        // Dispatch any unread notifications that arrived while app was closed or in background
        for (final n in unreadList) {
          if (!_seenIds.contains(n.id)) {
            final isPlacedNotif = n.type == 'FOOD_ORDER_PLACED' ||
                n.title.toLowerCase().contains('order placed') ||
                n.title.toLowerCase().contains('order confirmed');
            if (isCheckoutInProgress && isPlacedNotif) {
              if (!_deferredCheckoutNotifications.any((d) => d.id == n.id)) {
                _deferredCheckoutNotifications.add(n);
              }
              continue;
            }
            _seenIds.add(n.id);
            newlySeen.add(n.id);
            _dispatchNotification(n);
          }
        }
        await _saveSeenIds(newlySeen: newlySeen);
        return;
      }

      // Check for newly arrived unread notifications
      for (final n in unreadList) {
        if (!_seenIds.contains(n.id)) {
          final isPlacedNotif = n.type == 'FOOD_ORDER_PLACED' ||
              n.title.toLowerCase().contains('order placed') ||
              n.title.toLowerCase().contains('order confirmed');
          if (isCheckoutInProgress && isPlacedNotif) {
            // Defer notification until payment verification completes
            if (!_deferredCheckoutNotifications.any((d) => d.id == n.id)) {
              _deferredCheckoutNotifications.add(n);
            }
            continue;
          }
          _seenIds.add(n.id);
          newlySeen.add(n.id);
          _dispatchNotification(n);
        }
      }
      await _saveSeenIds(newlySeen: newlySeen);
    } catch (e) {
      debugPrint('Notification polling error: $e');
    } finally {
      _isPolling = false;
    }
  }

  void _dispatchNotification(AppNotification n) {
    // 1. Outside Notification (Native Android System Tray / Web Notification)
    _showNativeNotification(n);

    // 2. Subtle sound/haptic (popup banner removed to prevent screen blocking)
    _showInAppNotification(n);
  }

  Future<void> _showNativeNotification(AppNotification n) async {
    if (kIsWeb) {
      await showWebBrowserNotification(n.title, n.message, tag: n.id);
      return;
    }
    try {
      final id = n.id.hashCode & 0x7fffffff;
      await _channel.invokeMethod('showNotification', {
        'id': id == 0 ? 10001 : id,
        'dedupKey': n.id,
        'title': n.title,
        'message': n.message,
        'payload': n.referenceId ?? '',
      });
    } catch (e) {
      debugPrint('Native notification dispatch error: $e');
    }
  }

  void _showInAppNotification(AppNotification n) {
    try {
      HapticFeedback.lightImpact();
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  Future<void> _saveSeenIds({List<String> newlySeen = const <String>[]}) async {
    await _pushNativeSeenIds(newlySeen);
    try {
      final prefs = await SharedPreferences.getInstance();
      // Keep at most 200 IDs
      final toSave = _seenIds.toList();
      if (toSave.length > 200) {
        toSave.removeRange(0, toSave.length - 200);
      }
      await prefs.setStringList(_seenKey, toSave);
    } catch (_) {}
  }
}
