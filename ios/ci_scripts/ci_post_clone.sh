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

# flutter_soloud baut seinen Klangkern beim Archivieren mit cmake; auf den Rechnern von Xcode Cloud fehlt es.
step "2 cmake installieren"
if ! command -v cmake >/dev/null 2>&1; then
  export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1
  brew install cmake || { echo "Zweiter Versuch"; sleep 10; brew install cmake; }
fi
CMAKE=$(command -v cmake)
echo "cmake: $CMAKE"
cmake --version
# Die Bauphase sucht zuerst in diesen beiden Ordnern, sonst nur im geerbten PATH.
if [ ! -x /opt/homebrew/bin/cmake ] && [ ! -x /usr/local/bin/cmake ]; then
  ln -s "$CMAKE" /usr/local/bin/cmake || echo "Warnung: cmake liegt nicht in den Ordnern, in denen flutter_soloud sucht"
fi

step "3 flutter pub get"
flutter pub get

# Buildnummer aus Xcode Cloud, Version aus pubspec.yaml.
step "4 flutter build ios --config-only"
flutter build ios --config-only --release --no-codesign --build-number="${CI_BUILD_NUMBER:-1}"

step "5 pod install"
cd ios
pod install

step "fertig"
