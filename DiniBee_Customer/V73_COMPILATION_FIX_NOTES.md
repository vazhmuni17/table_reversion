# DiniBee Customer v73 — targeted compilation fixes

Updated files:
- `lib/core/payment/razorpay_checkout_web.dart`: moved JavaScript callback wrappers to `js.allowInterop` from the imported `dart:js` namespace, avoiding the unresolved unqualified `allowInterop` references. Removed unused `package:js/js.dart` import.
- `test/all_screens_smoke_test.dart`: removed stale import and `SampleData` references; removed precaching of missing images.
- `test/visual_regression_test.dart`: same cleanup.

All production booking, Pay Bill, Razorpay backend verification, and UI flows left unchanged.

Validation limitation: Flutter and Dart SDK are not installed in the packaging environment, so `flutter analyze` and device builds could not be run here. Please run:

````
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
````

Known nonblocking analyzer warnings (deprecated controls, unused members, async context handling) are not addressed in this targeted patch. Existing golden/widget tests may require runtime fixtures, current golden baselines, and/or backend test doubles to run reliably.
