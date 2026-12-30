#!/usr/bin/env bash
# The one check command: flutter analyze, then flutter test.
# Extra arguments are passed to `flutter test` (e.g. specific test files).
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v flutter >/dev/null 2>&1; then
  export PATH="$HOME/flutter/bin:$PATH"
fi

flutter analyze
flutter test "$@"
