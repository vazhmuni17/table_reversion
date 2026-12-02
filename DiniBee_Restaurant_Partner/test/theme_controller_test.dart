import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_owner_app/core/theme_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PartnerThemeController initializes with default and toggles dark mode', () async {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});

    final controller = PartnerThemeController();
    expect(controller.themeMode, ThemeMode.light);
    expect(controller.isDark, isFalse);

    await controller.setDarkMode(true);
    expect(controller.themeMode, ThemeMode.dark);
    expect(controller.isDark, isTrue);

    await controller.toggle();
    expect(controller.themeMode, ThemeMode.light);
    expect(controller.isDark, isFalse);
  });
}
