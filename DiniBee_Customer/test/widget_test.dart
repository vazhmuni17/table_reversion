import 'package:bookeat/app.dart';
import 'package:bookeat/core/theme_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('new user sees cuisine selection before home', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final controller = await ThemeController.load();

    await tester.pumpWidget(BookEatApp(themeController: controller));
    expect(find.text('GET STARTED'), findsOneWidget);

    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back!'), findsOneWidget);

    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your\nfavorite cuisine'), findsOneWidget);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Popular Restaurants', skipOffstage: false), findsOneWidget);
  });

  testWidgets('returning user opens home directly after login', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'bookeat_cuisine_onboarding_complete': true,
    });
    final controller = await ThemeController.load();

    await tester.pumpWidget(BookEatApp(themeController: controller));
    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();

    expect(find.text('Popular Restaurants', skipOffstage: false), findsOneWidget);
    expect(find.text('Choose your\nfavorite cuisine'), findsNothing);
  });
}
