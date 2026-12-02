import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PartnerThemeController extends ChangeNotifier {
  PartnerThemeController({
    FlutterSecureStorage? storage,
    ThemeMode initialMode = ThemeMode.light,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _themeMode = initialMode {
    _loadTheme();
  }

  static const _themeKey = 'dinibee_partner_dark_mode';
  final FlutterSecureStorage _storage;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  Future<void> _loadTheme() async {
    try {
      final value = await _storage.read(key: _themeKey);
      if (value != null) {
        final shouldBeDark = value == 'true';
        final loadedMode = shouldBeDark ? ThemeMode.dark : ThemeMode.light;
        if (_themeMode != loadedMode) {
          _themeMode = loadedMode;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> setDarkMode(bool value) async {
    final nextMode = value ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == nextMode) return;
    _themeMode = nextMode;
    notifyListeners();
    try {
      await _storage.write(key: _themeKey, value: value.toString());
    } catch (_) {}
  }

  Future<void> toggle() => setDarkMode(!isDark);
}
