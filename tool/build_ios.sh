#!/bin/bash
set -e

# Default backend server address
SERVER="${1:-https://xrvchha4brib1ubwhpdr54me.200.234.46.28.sslip.io}"

echo "================================================="
echo "Building iOS App Store IPA with REAL SERVER:"
echo "$SERVER"
echo "================================================="

flutter build ipa --release \
  --dart-define=USE_MOCK=false \
  --dart-define=API_BASE_URL="$SERVER"

echo ""
echo "Build complete! Archive generated in build/ios/archive/Runner.xcarchive"
echo "IPA generated in build/ios/ipa/"
