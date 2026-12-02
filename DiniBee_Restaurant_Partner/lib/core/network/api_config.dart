import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiConfig {
  ApiConfig._();

  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/api/v1',
  );

  static const String _storageKey = 'dinibee_api_base_url_override';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static String _currentBaseUrl = defaultBaseUrl;

  static String get baseUrl => _currentBaseUrl;

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  static const List<Map<String, String>> presets = [
    {
      'label': 'Localhost Web (localhost:8080)',
      'url': 'http://localhost:8080/api/v1',
    },
    {
      'label': 'Android Emulator (10.0.2.2:8080)',
      'url': 'http://10.0.2.2:8080/api/v1',
    },
    {
      'label': 'Local PC / WiFi (127.0.0.1:8080)',
      'url': 'http://127.0.0.1:8080/api/v1',
    },
  ];

  static Future<void> loadSavedBaseUrl() async {
    try {
      final saved = await _storage.read(key: _storageKey);
      if (saved != null && saved.trim().isNotEmpty) {
        _currentBaseUrl = saved.trim().replaceAll(RegExp(r'/+$'), '');
      }
    } catch (_) {}
  }

  static Future<void> saveBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    _currentBaseUrl = clean.isNotEmpty ? clean : defaultBaseUrl;
    try {
      if (clean.isNotEmpty && clean != defaultBaseUrl) {
        await _storage.write(key: _storageKey, value: _currentBaseUrl);
      } else {
        await _storage.delete(key: _storageKey);
      }
    } catch (_) {}
  }

  static void setBaseUrl(String url) {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    _currentBaseUrl = clean.isNotEmpty ? clean : defaultBaseUrl;
  }
}
