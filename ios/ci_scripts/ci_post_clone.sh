#!/bin/sh
# Xcode Cloud: Flutter-Vorbereitung nach dem Klonen (läuft in der Apple-Cloud).
# Signieren und Upload nach TestFlight übernimmt Xcode Cloud, deshalb --no-codesign.
set -e

STEP="Start"
step() { STEP="$1"; echo ""; echo "=== Schritt: $STEP ==="; }
trap 'rc=$?; if [ "$rc" -ne 0 ]; then echo ""; echo "!!! ci_post_clone.sh: Schritt \"$STEP\" fehlgeschlagen (Code $rc)"; fi' EXIT

step "Umgebung"
xcodebuild -version || true
pod --version || echo "pod fehlt"
cd "$CI_PRIMARY_REPOSITORY_PATH"
FLUTTER_VERSION=$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)
[ -n "$FLUTTER_VERSION" ]
case "$(uname -m)" in
  arm64) ZIP="flutter_macos_arm64_${FLUTTER_VERSION}-stable.zip" ;;
  *) ZIP="flutter_macos_${FLUTTER_VERSION}-stable.zip" ;;
esac

step "1 Flutter $FLUTTER_VERSION laden"
curl -fL "https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/$ZIP" -o /tmp/flutter.zip
unzip -q /tmp/flutter.zip -d "$HOME"
rm /tmp/flutter.zip
export PATH="$HOME/flutter/bin:$PATH"
flutter config --no-analytics
flutter precache --ios

step "2 flutter pub get"
flutter pub get

# Buildnummer aus Xcode Cloud, Version aus pubspec.yaml.
step "3 flutter build ios --config-only"
flutter build ios --config-only --release --no-codesign --build-number="${CI_BUILD_NUMBER:-1}"

step "4 pod install"
cd ios
pod install

step "fertig"
