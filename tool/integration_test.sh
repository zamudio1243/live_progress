#!/usr/bin/env bash
# Runs the example's integration test on a connected Android device.
# `flutter test` reinstalls the app without POST_NOTIFICATIONS, so Android
# drops every notification and the test fails. This installs the APK with
# `adb install -g`, which grants it, and drives that install.
set -euo pipefail
cd "$(dirname "$0")/../example"
target=integration_test/plugin_integration_test.dart
apk=build/app/outputs/flutter-apk/app-debug.apk
fvm flutter build apk --debug -t "$target"
adb install -r -g "$apk"
fvm flutter drive --driver=test_driver/integration_test.dart --target="$target" --use-application-binary="$apk" "$@"
