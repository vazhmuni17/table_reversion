import 'package:bookeat/app.dart';
import 'package:bookeat/core/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final roboto = FontLoader('BookEatSans')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    final robotoSlab = FontLoader('BookEatSerif')
      ..addFont(rootBundle.load('assets/fonts/RobotoSlab-Variable.ttf'));
    final materialIcons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait(<Future<void>>[
      roboto.load(),
      robotoSlab.load(),
      materialIcons.load(),
    ]);
  });

  Future<ThemeController> pumpBookEat(WidgetTester tester) async {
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
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> openHome(WidgetTester tester) async {
    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
  }

  testWidgets('welcome screen light theme golden', (tester) async {
    await pumpBookEat(tester);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/welcome_light.png'),
    );
  });

  testWidgets('login screen natural background golden', (tester) async {
    await pumpBookEat(tester);
    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/login_natural.png'),
    );
  });

  testWidgets('register screen natural background golden', (tester) async {
    await pumpBookEat(tester);
    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/register_natural.png'),
    );
  });

  testWidgets('new user cuisine selection golden', (tester) async {
    await pumpBookEat(tester);
    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/cuisine_selection.png'),
    );
  });

  testWidgets('home screen light theme golden', (tester) async {
    await pumpBookEat(tester);
    await openHome(tester);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/home_light.png'),
    );
  });

  testWidgets('home screen dark theme golden', (tester) async {
    final controller = await pumpBookEat(tester);
    await openHome(tester);
    await controller.setDarkMode(true);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/home_dark.png'),
    );
  });
}
