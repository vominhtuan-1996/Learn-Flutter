#!/bin/bash
# Usage: fastlane/release_android.sh [shorebird flags...]
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

release_preflight
version=$(flutter_version)
echo "🚀 Android release, Flutter $version"

shorebird release android --flutter-version="$version" "$@"
stop_if_dry_run "$@"
bundle exec fastlane android enterprise
echo "✅ Android release xong."
