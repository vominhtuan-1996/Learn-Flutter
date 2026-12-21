#!/bin/bash
# Usage: fastlane/release_ios.sh [shorebird flags...]
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

release_preflight
version=$(flutter_version)
echo "🚀 iOS release, Flutter $version"

bash scripts/sync_flutter_plugins.sh
shorebird release ios --flutter-version="$version" \
  --export-method=enterprise --no-codesign "$@"
stop_if_dry_run "$@"
bundle exec fastlane ios enterprise
echo "✅ iOS release xong."
