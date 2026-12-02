import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  ThemeController._(this._preferences, this._themeMode);

  static const _themeKey = 'bookeat_dark_mode';

  final SharedPreferences? _preferences;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  static Future<ThemeController> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final isDark = preferences.getBool(_themeKey) ?? false;
      return ThemeController._(
        preferences,
        isDark ? ThemeMode.dark : ThemeMode.light,
      );
    } catch (_) {
      return ThemeController._(
        null,
        ThemeMode.light,
      );
    }
  }

  Future<void> setDarkMode(bool value) async {
    final nextMode = value ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == nextMode) return;
    _themeMode = nextMode;
    notifyListeners();
    try {
      await _preferences?.setBool(_themeKey, value);
    } catch (_) {}
  }

  Future<void> toggle() => setDarkMode(!isDark);
}

class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    required ThemeController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope is missing above this context.');
    return scope!.notifier!;
  }
}
