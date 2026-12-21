#!/bin/bash
# Usage: fastlane/patch.sh [ios|android|both] [shorebird flags...]
#
#   fastlane/patch.sh                                  # both, pick a release
#   fastlane/patch.sh ios --release-version=1.0.10+3   # no picker
#   fastlane/patch.sh both --track=staging             # not to all users yet
#   fastlane/patch.sh both --dry-run                   # build only, no upload
#
# Shorebird builds a patch with the Flutter version of its release, so .fvmrc is
# not used. --allow-native-diffs is not passed on purpose: native changes cannot
# ship in a patch and can crash the app. They need a new release.
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

platform=${PLATFORM:-both}
case "${1:-}" in
  ios | android | both) platform=$1; shift ;;
  "" | -*) ;;
  *) die "Platform không hợp lệ: $1 (ios, android hoặc both)" ;;
esac
case "$platform" in
  ios | android) platforms=("$platform") ;;
  both) platforms=(ios android) ;;
  *) die "PLATFORM không hợp lệ: $platform" ;;
esac
need shorebird

# Prints the chosen version. Only offers releases that have every platform.
pick_release() {
  local output releases line i choice
  # Not hiding the error: an expired login must not look like "no releases".
  output=$(shorebird releases list 2>&1) || {
    echo "$output" >&2
    die "Không lấy được danh sách release. Nếu do đăng nhập: shorebird login"
  }
  # Lines look like: 42  1.0.0+1  android: active, ios: draft  3.27.0
  releases=$(echo "$output" | grep -E '^ *[0-9]+ +[0-9]+\.[0-9]+\.[0-9]+' || true)
  for i in "${platforms[@]}"; do
    releases=$(echo "$releases" | grep -E "[ ,]$i: *active" || true)
  done
  [ -n "$releases" ] || die "Không có release nào đang active cho: ${platforms[*]}"

  if command -v fzf >/dev/null 2>&1 && [ -t 0 ]; then
    line=$(echo "$releases" | fzf --height=60% --reverse --border \
      --prompt="Release > ") || die "Đã huỷ."
  else
    echo "$releases" | nl -w3 -s'  ' >&2
    read -r -p "Nhập số thứ tự: " choice || die "Đã huỷ."
    [[ "$choice" =~ ^[1-9][0-9]*$ ]] || die "Lựa chọn không hợp lệ."
    line=$(echo "$releases" | sed -n "${choice}p")
    [ -n "$line" ] || die "Lựa chọn không hợp lệ."
  fi
  echo "$line" | awk '{print $2}'
}

has_version=false
for arg in "$@"; do
  case "$arg" in --release-version | --release-version=*) has_version=true ;; esac
done
if ! $has_version; then
  version=$(pick_release)
  set -- "--release-version=$version" "$@"
fi

finished=""
trap '[ $? -eq 0 ] || echo "❌ Patch dừng giữa chừng. Đã xong: ${finished:-chưa có}" >&2' EXIT
for target in "${platforms[@]}"; do
  echo "📦 Patch $target: $*"
  if [ "$target" = ios ]; then
    shorebird patch ios --export-method=enterprise --no-codesign "$@"
  else
    shorebird patch android "$@"
  fi
  finished="$finished $target"
done
echo "✅ Patch xong:$finished"
