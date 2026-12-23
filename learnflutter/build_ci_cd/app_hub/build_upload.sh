#!/bin/bash
# Tạo release Shorebird (lib/main.dart) + upload APK/IPA lên Nexus AppHub.
# Usage: build_ci_cd/app_hub/build_upload.sh android|ios
# Bắt buộc qua Shorebird: bản build thường không bao giờ nhận được OTA patch.
# Yêu cầu: build_ci_cd/.env (copy từ .env.example) — xem build_ci_cd/API_UPLOAD_GUIDE.md.
# Chạy không tương tác: RELEASE_NOTES="..." APPHUB_PUBLISH=true build_ci_cd/app_hub/build_upload.sh android

set -euo pipefail

PLATFORM="${1:-}"
case "$PLATFORM" in
  android|ios) ;;
  *) echo "Usage: $0 android|ios" >&2; exit 2 ;;
esac

PROJECT_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$PROJECT_ROOT"

echo "🚀 LearnFlutter $PLATFORM → Nexus AppHub"

# Giá trị truyền từ môi trường ưu tiên hơn .env (và bỏ qua dialog).
CALLER_PUBLISH="${APPHUB_PUBLISH-}"
ENV_FILE="$PROJECT_ROOT/build_ci_cd/.env"
if [ -f "$ENV_FILE" ]; then
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
fi

if [ -z "${APPHUB_UPLOAD_API_KEY:-}" ] || [ -z "${APPHUB_PROJECT_ID:-}" ] || [ -z "${GITHUB_STORAGE_REPO:-}" ]; then
  echo "❌ Thiếu APPHUB_UPLOAD_API_KEY, APPHUB_PROJECT_ID hoặc GITHUB_STORAGE_REPO. Điền vào build_ci_cd/.env trước." >&2
  exit 1
fi

if [ -z "${APPHUB_GH_TOKEN:-}" ] && [ -z "${GH_TOKEN:-}" ] && ! gh auth status >/dev/null 2>&1; then
  echo "❌ Chưa có quyền GitHub. Đặt APPHUB_GH_TOKEN trong build_ci_cd/.env hoặc chạy 'gh auth login'." >&2
  exit 1
fi

VERSION_LINE=$(grep '^version:' pubspec.yaml)
APP_VERSION=$(echo "$VERSION_LINE" | sed -E 's/version: *([0-9.]+)\+([0-9]+).*/\1/')
BUILD_NUMBER=$(echo "$VERSION_LINE" | sed -E 's/version: *([0-9.]+)\+([0-9]+).*/\2/')

FLUTTER_VERSION=$(sed -nE 's/.*"flutter": *"([^"]+)".*/\1/p' .fvmrc)
[ -n "$FLUTTER_VERSION" ] || { echo "❌ Không đọc được phiên bản Flutter từ .fvmrc." >&2; exit 1; }
# Kiểm tra trước khi xoá build cũ và build lâu.
if ! SHOREBIRD_RELEASES=$(shorebird releases list 2>&1); then
  echo "$SHOREBIRD_RELEASES" | head -3 >&2
  echo "❌ Không truy cập được Shorebird. Chạy: shorebird logout && shorebird login" >&2
  exit 1
fi
# Dòng có dạng: 42  1.0.0+1  android: active, ios: draft  3.27.0
if echo "$SHOREBIRD_RELEASES" | awk -v v="$APP_VERSION+$BUILD_NUMBER" '$2 == v' | grep -q "$PLATFORM: *active"; then
  echo "❌ Shorebird đã có release $APP_VERSION+$BUILD_NUMBER cho $PLATFORM. Tăng build number trong pubspec.yaml." >&2
  exit 1
fi

RELEASE_NOTES="${RELEASE_NOTES:-}"
APPHUB_PUBLISH="${CALLER_PUBLISH:-${APPHUB_PUBLISH:-false}}"
if [ -z "$RELEASE_NOTES" ] && [ -z "$CALLER_PUBLISH" ] && command -v osascript >/dev/null 2>&1; then
  RELEASE_NOTES=$(osascript -e 'text returned of (display dialog "Release notes (để trống nếu không có):" default answer "" with title "Nexus AppHub")' 2>/dev/null) || RELEASE_NOTES=""
  if osascript -e 'button returned of (display dialog "Publish build này ngay sau khi upload?" with title "Nexus AppHub" buttons {"Không", "Publish"} default button "Publish")' 2>/dev/null | grep -q "Publish"; then
    APPHUB_PUBLISH=true
  else
    APPHUB_PUBLISH=false
  fi
fi
RELEASE_NOTES="${RELEASE_NOTES:0:500}"

echo "🧹 Cleaning build cũ..."
fvm flutter clean
fvm flutter pub get

OUTPUT_DIR="$PROJECT_ROOT/output/app_hub"
mkdir -p "$OUTPUT_DIR"
TIMESTAMP=$(date +%Y%m%d%H%M%S)

if [ "$PLATFORM" = android ]; then
  shorebird release android --artifact=apk --flutter-version="$FLUTTER_VERSION" -t lib/main.dart
  PACKAGE="$OUTPUT_DIR/learnflutter-$TIMESTAMP.apk"
  cp build/app/outputs/flutter-apk/app-release.apk "$PACKAGE"
else
  EXPORT_OPTIONS="$PROJECT_ROOT/build_ci_cd/ExportOptions_enterprise.plist"
  shorebird release ios --flutter-version="$FLUTTER_VERSION" -t lib/main.dart \
    --export-options-plist="$EXPORT_OPTIONS"
  FLUTTER_IPA=$(find build/ios/ipa -maxdepth 1 -type f -name "*.ipa" -print -quit)
  [ -n "$FLUTTER_IPA" ] || { echo "❌ IPA not found in build/ios/ipa/" >&2; exit 1; }
  PACKAGE="$OUTPUT_DIR/learnflutter-$TIMESTAMP.ipa"
  cp "$FLUTTER_IPA" "$PACKAGE"
fi
echo "✅ Package: $PACKAGE"

echo "📤 Uploading to Nexus AppHub (v$APP_VERSION+$BUILD_NUMBER, publish=$APPHUB_PUBLISH)..."
APP_PACKAGE_PATH="$PACKAGE" \
APP_PLATFORM="$PLATFORM" \
APP_VERSION="$APP_VERSION" \
BUILD_NUMBER="$BUILD_NUMBER" \
APP_STATUS=staging \
RELEASE_NOTES="$RELEASE_NOTES" \
APPHUB_PUBLISH="$APPHUB_PUBLISH" \
  node "$PROJECT_ROOT/scripts/upload-app-package.mjs" || {
    # Release đã nằm trên Shorebird: build lại cùng version sẽ bị từ chối, và cũng không cần.
    cat >&2 <<RETRY
❌ Upload lỗi. Upload lại đúng file này, không build lại:
  (set -a; . build_ci_cd/.env; APPHUB_PUBLISH=$APPHUB_PUBLISH; set +a; node scripts/upload-app-package.mjs \\
    --file "$PACKAGE" --platform $PLATFORM --version $APP_VERSION --build-number $BUILD_NUMBER)
RETRY
    exit 1
  }

echo "✅ $PLATFORM → Nexus AppHub done!"
