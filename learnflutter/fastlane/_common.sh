# Shared by release_*.sh and patch.sh. Source it, do not run it.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

die() {
  echo "❌ $*" >&2
  exit 1
}

need() {
  command -v "$1" >/dev/null 2>&1 || die "Thiếu lệnh '$1'."
}

# .fvmrc is the only place that sets the Flutter version. No fallback: a release
# built with the wrong version cannot be fixed by a patch.
flutter_version() {
  local version
  version=$(sed -nE 's/.*"flutter"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' .fvmrc 2>/dev/null) || true
  [ -n "$version" ] || die "Không đọc được phiên bản Flutter từ .fvmrc."
  echo "$version"
}

# Fails before the long build, not after the release is already on Shorebird.
release_preflight() {
  need shorebird
  need bundle
  bundle check >/dev/null 2>&1 || die "Thiếu gem. Chạy: bundle install"
}

# Call after the Shorebird step: a dry run must not upload to Firebase either.
stop_if_dry_run() {
  local arg
  for arg in "$@"; do
    case "$arg" in
      -n | --dry-run)
        echo "✅ Dry run xong, không upload."
        exit 0
        ;;
    esac
  done
}
