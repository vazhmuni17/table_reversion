import 'package:shared_preferences/shared_preferences.dart';

abstract final class OnboardingPreferences {
  static const _cuisineOnboardingKey = 'bookeat_cuisine_onboarding_complete';

  static Future<bool> needsCuisineSelection() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return !(preferences.getBool(_cuisineOnboardingKey) ?? false);
    } catch (_) {
      return true;
    }
  }

  static Future<void> startNewUserOnboarding() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_cuisineOnboardingKey, false);
    } catch (_) {}
  }

  static Future<void> completeCuisineSelection() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_cuisineOnboardingKey, true);
    } catch (_) {}
  }
}
