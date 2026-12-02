# DiniBee Restaurant Partner v74 — Settings White Background Fix

## Root cause
The Settings screen was pushed from the main owner dashboard as a bare `SettingsScreen` widget. Unlike the named `/settings` route, that navigation path did not provide a `Scaffold` with the app's normal light background. As a result, the previous route's dark background could show through behind the Settings content.

## Fix
In `lib/app.dart`, the dashboard's `onOpenSettings` callback now pushes:
- `Scaffold(backgroundColor: AppColors.canvas, ...)`
- `SafeArea(...)`
- the existing `SettingsScreen`

This keeps the Settings page background consistent with the other Restaurant Partner screens. It does not change API/backend logic, data, or the settings cards.

## Test locally
From this project directory:

```bash
flutter pub get
flutter analyze
flutter run
```

Open the Restaurant Partner app, open **Settings** from the dashboard, and confirm the page background is light/white from the header down through the spaces between the cards.

This source patch has not been compiled or tested on a physical Android device in this environment.
