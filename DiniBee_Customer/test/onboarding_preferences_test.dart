import 'package:bookeat/core/onboarding_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cuisine onboarding is shown once for a new user', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    expect(await OnboardingPreferences.needsCuisineSelection(), isTrue);

    await OnboardingPreferences.completeCuisineSelection();
    expect(await OnboardingPreferences.needsCuisineSelection(), isFalse);

    await OnboardingPreferences.startNewUserOnboarding();
    expect(await OnboardingPreferences.needsCuisineSelection(), isTrue);
  });
}
