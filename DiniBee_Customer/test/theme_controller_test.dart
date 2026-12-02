import 'package:bookeat/core/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('theme preference is persisted and restored', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    final controller = await ThemeController.load();
    expect(controller.themeMode, ThemeMode.light);

    await controller.setDarkMode(true);
    expect(controller.themeMode, ThemeMode.dark);

    final restoredController = await ThemeController.load();
    expect(restoredController.themeMode, ThemeMode.dark);
  });
}
