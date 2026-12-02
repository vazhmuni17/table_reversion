# BookEat Flutter UI

BookEat is a responsive restaurant-reservation UI recreated from the supplied
PDF. It includes the complete customer journey in light and dark themes.

## Included screens

- Welcome, login, registration, and cuisine onboarding
- First-login cuisine selection for new users; returning users go to Home
- Natural photographic backgrounds on Login, Registration, and Home
- Home discovery, search, restaurant list, favorites, and offers drawer
- Date/time, guest count, table selection, food pre-order, and confirmation
- Booking success, booking history, details, reservation timeline, and QR check-in
- Profile, preferences, security settings, and a persistent theme switch

## Run the app

Flutter 3.44 or newer is recommended. Android, iOS, and web platform folders
are included.

```bash
flutter pub get
flutter run
```

## Build Android

```bash
flutter build apk --release
flutter build appbundle --release
```

## Theme switch

Open **Profile > Preferences > Dark mode**. The choice is saved locally with
`shared_preferences` and restored when the app starts. A quick theme button is
also available in the home header.

## Project structure

```text
lib/
  core/       app routes, themes, and persistent theme controller
  data/       UI models and sample restaurant/booking data
  screens/    authentication, discovery, booking flow, history, and profile
  widgets/    reusable BookEat components
assets/
  images/     local restaurant, cuisine, dish, and profile imagery
test/         navigation, theme, and visual-regression coverage
```

This deliverable is UI-first and uses sample data. Replace `lib/data/sample_data.dart`
with API-backed repositories when connecting a backend.
