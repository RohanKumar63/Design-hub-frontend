#!/bin/sh

# Fail this script if any subcommand fails.
set -e

# The default execution directory of this script is the ci_scripts directory.
cd "$CI_PRIMARY_REPOSITORY_PATH"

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
flutter build ios --config-only --release --no-codesign

exit 0
