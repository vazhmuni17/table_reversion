#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter was not found in PATH. Install Flutter and reopen this terminal."
  exit 1
fi

flutter pub get
flutter analyze
flutter test

echo "BookEat is ready. Run: flutter run"
