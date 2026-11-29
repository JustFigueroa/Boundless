#!/usr/bin/env bash
set -euo pipefail

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK is required. Install Flutter stable, then run this script again."
  exit 1
fi

flutter pub get
flutter analyze
flutter test
flutter run
