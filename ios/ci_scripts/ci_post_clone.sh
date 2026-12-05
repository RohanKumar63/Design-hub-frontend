#!/bin/sh

# Fail this script if any subcommand fails.
set -e

# The default execution directory of this script is the ci_scripts directory.
cd "$CI_PRIMARY_REPOSITORY_PATH"

# Allow Xcode Cloud to resolve new SwiftPM dependencies (e.g. firebase-ios-sdk)
# when no committed Package.resolved exists yet.
defaults delete com.apple.dt.Xcode IDEPackageOnlyUseVersionsFromResolvedFile 2>/dev/null || true
defaults delete com.apple.dt.Xcode IDEDisableAutomaticPackageResolution 2>/dev/null || true
defaults delete com.apple.dt.Xcode IDEPackageSupportDisableAutomaticPackageResolution 2>/dev/null || true

# Install Flutter using git (stable channel).
if [ ! -d "$HOME/flutter" ]; then
  git clone https://github.com/flutter/flutter.git --depth 1 -b stable "$HOME/flutter"
fi
export PATH="$PATH:$HOME/flutter/bin"

# Precache iOS artifacts and install Dart/Flutter dependencies.
flutter precache --ios
flutter pub get

# Generate iOS build configuration and FlutterGeneratedPluginSwiftPackage
# so Xcode Cloud can resolve Swift Package dependencies and archive.
# Always build against the live server (never mock data).
flutter build ios --config-only --release --no-codesign \
  --dart-define=USE_MOCK=false \
  --dart-define=API_BASE_URL=https://xrvchha4brib1ubwhpdr54me.200.234.46.28.sslip.io

# Explicitly resolve SwiftPM packages (writes ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved)
# before Xcode Cloud runs its archive step.
xcodebuild -resolvePackageDependencies \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release \
  -disableAutomaticPackageResolution NO

exit 0
