#!/bin/bash
# Runs patch.sh, release_*.sh and the AppHub build_upload.sh against fake CLIs. Uploads nothing.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/app/fastlane" "$tmp/app/scripts" "$tmp/bin"
cp "$here"/*.sh "$tmp/app/fastlane/"
echo 'echo sync' >"$tmp/app/scripts/sync_flutter_plugins.sh"
printf '{\n  "flutter": "9.9.9"\n}' >"$tmp/app/.fvmrc"
cat >"$tmp/bin/shorebird" <<'FAKE'
#!/bin/bash
if [ "$1" = releases ]; then
  [ -z "${FAKE_LOGGED_OUT:-}" ] || { echo "Failed to refresh credentials."; exit 70; }
  echo "Starting Fetching releases..."
  echo "  43  1.0.2+1  android: active, ios: draft  3.35.7"
  echo "  42  1.0.1+1  android: active, ios: active  3.35.7"
  exit
fi
echo "CALL shorebird $*"
[ "$1 $2" != "patch ${FAKE_FAIL:-}" ]
FAKE
printf '#!/bin/bash\necho "CALL bundle $*"\n' >"$tmp/bin/bundle"
chmod +x "$tmp/bin/"*

failed=0
# check <name> <exit code> <expected text> <stdin> <command...>
check() {
  local name=$1 code=$2 text=$3 input=$4 output actual
  shift 4
  output=$(cd "$tmp" && echo "$input" | env PATH="$tmp/bin:/usr/bin:/bin" "$@" 2>&1)
  actual=$?
  if [ "$actual" = "$code" ] && [[ "$output" == *"$text"* ]] && [[ "$output" != *native-diffs* ]] &&
    { [[ "$*" != *--dry-run* ]] || [[ "$output" != *"CALL bundle exec"* ]]; }; then
    echo "ok   $name"
  else
    echo "FAIL $name (exit $actual, want $code and '$text')"
    echo "$output"
    failed=1
  fi
}

patch="$tmp/app/fastlane/patch.sh"
check "both: only offers releases with both" 0 \
  "CALL shorebird patch android --release-version=1.0.1+1" 1 bash "$patch"
check "android: offers the newer release" 0 \
  "patch android --release-version=1.0.2+1 --track=staging" 1 bash "$patch" android --track=staging
check "explicit version skips the picker" 0 \
  "patch ios --export-method=enterprise --no-codesign --release-version=1.0.0+1" "" \
  env FAKE_LOGGED_OUT=1 bash "$patch" ios --release-version=1.0.0+1
check "expired login is reported" 1 "Failed to refresh credentials" "" \
  env FAKE_LOGGED_OUT=1 bash "$patch"
check "bad choice" 1 "không hợp lệ" 9 bash "$patch"
check "bad platform" 1 "không hợp lệ" "" bash "$patch" windows
check "partial patch says what finished" 1 "Đã xong:  ios" 1 env FAKE_FAIL=android bash "$patch"
check "release uses .fvmrc" 0 "release ios --flutter-version=9.9.9" "" \
  bash "$tmp/app/fastlane/release_ios.sh"
check "release uploads to Firebase" 0 "CALL bundle exec fastlane android enterprise" "" \
  bash "$tmp/app/fastlane/release_android.sh"
check "dry run uploads nothing" 0 "release android --flutter-version=9.9.9 --dry-run" "" \
  bash "$tmp/app/fastlane/release_android.sh" --dry-run

# AppHub: always through Shorebird.
apphub="$tmp/app/build_ci_cd/app_hub/build_upload.sh"
mkdir -p "$(dirname "$apphub")" "$tmp/app/build/app/outputs/flutter-apk" "$tmp/app/build/ios/ipa"
cp "$here/../build_ci_cd/app_hub/build_upload.sh" "$apphub"
touch "$tmp/app/build/app/outputs/flutter-apk/app-release.apk" "$tmp/app/build/ios/ipa/a.ipa"
printf 'APPHUB_UPLOAD_API_KEY=k\nAPPHUB_PROJECT_ID=p\nGITHUB_STORAGE_REPO=o/r\nAPPHUB_GH_TOKEN=t\n' \
  >"$tmp/app/build_ci_cd/.env"
printf '#!/bin/bash\necho "CALL fvm $*"\n' >"$tmp/bin/fvm"
printf '#!/bin/bash\necho "CALL node $APP_PLATFORM $APP_VERSION+$BUILD_NUMBER $APPHUB_PUBLISH"\nexit ${FAKE_UPLOAD:-0}\n' \
  >"$tmp/bin/node"
chmod +x "$tmp/bin/fvm" "$tmp/bin/node"
echo "version: 1.0.2+1" >"$tmp/app/pubspec.yaml"
check "apphub: a released version is refused" 1 "đã có release 1.0.2+1 cho android" "" \
  env APPHUB_PUBLISH=true bash "$apphub" android
check "apphub ios: a draft release may be redone" 0 "CALL node ios 1.0.2+1 true" "" \
  env APPHUB_PUBLISH=true bash "$apphub" ios
echo "version: 1.0.2+2" >"$tmp/app/pubspec.yaml"
check "apphub android creates a release" 0 \
  "CALL shorebird release android --artifact=apk --flutter-version=9.9.9" "" \
  env APPHUB_PUBLISH=true bash "$apphub" android
check "apphub ios creates a release" 0 "CALL shorebird release ios --flutter-version=9.9.9" "" \
  env APPHUB_PUBLISH=true bash "$apphub" ios
check "apphub needs a Shorebird login" 1 "Không truy cập được Shorebird" "" \
  env FAKE_LOGGED_OUT=1 APPHUB_PUBLISH=true bash "$apphub" android
check "apphub failed upload says how to retry" 1 "--platform android --version 1.0.2 --build-number 2" "" \
  env FAKE_UPLOAD=1 APPHUB_PUBLISH=true bash "$apphub" android

rm "$tmp/app/.fvmrc"
check "release needs .fvmrc" 1 ".fvmrc" "" bash "$tmp/app/fastlane/release_android.sh"
exit $failed
