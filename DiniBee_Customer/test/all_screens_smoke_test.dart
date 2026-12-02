import 'package:bookeat/app.dart';
import 'package:bookeat/core/app_routes.dart';
import 'package:bookeat/core/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final sans = FontLoader('BookEatSans')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    final serif = FontLoader('BookEatSerif')
      ..addFont(rootBundle.load('assets/fonts/RobotoSlab-Variable.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait(<Future<void>>[
      sans.load(),
      serif.load(),
      icons.load(),
    ]);
  });

  testWidgets('all screens render at a compact phone size', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final controller = await ThemeController.load();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(BookEatApp(themeController: controller));
    await tester.pumpAndSettle();

    final imagePaths = <String>{
      'assets/images/register_natural_background.jpg',
    };
    final imageContext = tester.element(find.byType(Scaffold));
    await tester.runAsync(() async {
      for (final path in imagePaths) {
        await precacheImage(AssetImage(path), imageContext);
      }
    });

    const routes = <String>[
      AppRoutes.login,
      AppRoutes.signUp,
      AppRoutes.cuisines,
      AppRoutes.home,
      AppRoutes.restaurants,
      AppRoutes.favorites,
      AppRoutes.bookingDateTime,
      AppRoutes.bookingGuests,
      AppRoutes.bookingTable,
      AppRoutes.preOrder,
      AppRoutes.confirmBooking,
      AppRoutes.bookingConfirmed,
      AppRoutes.myBookings,
      AppRoutes.bookingDetails,
      AppRoutes.reservationStatus,
      AppRoutes.checkIn,
      AppRoutes.profile,
    ];

    for (final route in routes) {
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pushReplacementNamed(route);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'The $route route should render without framework errors.',
      );
    }
  });
}
