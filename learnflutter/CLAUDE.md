# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# LearnFlutter — Learning & Feature Exploration App

70+ feature modules demonstrating Flutter patterns: BLoC/Cubit, Riverpod, networking, maps, camera, OTA updates, etc.

## Commands

**Always use `fvm flutter`, never bare `flutter`** (pinned to 3.35.7 via `.fvmrc` — 3.32 debug builds crash in `Dart::DartInit` on iOS 26+ devices).

```bash
# Run
fvm flutter run -t lib/main.dart              # default
fvm flutter run -t lib/main_story.dart        # animations
fvm flutter run -t lib/main_qr_code.dart      # QR scanning
fvm flutter run -t lib/main_balance.dart      # balance bar
fvm flutter run -t lib/main_riverpod.dart     # Riverpod demo
fvm flutter run -t lib/main_permission.dart   # permissions
# also: main_isolate, main_tap_builder, main_demo_pinput, main_custom_dissmiss, main_test

# Test
fvm flutter test                                        # all
fvm flutter test test/core/network/api_client_test.dart  # single file
fvm flutter test --name "description substring"        # single test
# Tests live in test/{core,data,modules}/ mirroring lib/core, repositories, features. No bloc_test/mocktail in pubspec — add before using.

# On a device. Not `flutter test integration_test`: that uninstalls the app and its data
fvm flutter run -t integration_test/app_test.dart -d <device>

# Quality
fvm dart format lib/
fvm flutter analyze   # lenient: analysis_options.yaml ignores avoid_print, deprecated_member_use, empty_catches, etc.

# Build
fvm flutter build apk -t lib/main.dart
fvm flutter build appbundle -t lib/main.dart
fvm flutter build ipa -t lib/main.dart
```

## Architecture

**Pattern:** Feature-module (Clean Architecture inspired). Two coexisting state management approaches.

```
lib/
├── main.dart / main_*.dart     # Multiple entry points per feature demo
├── app/                        # Root widget, splash, theme, localization
├── core/                       # Cross-cutting: network, storage, services, utils
│   ├── network/api_client/     # Dio singleton + request queue
│   ├── network/repositories/   # UserRepository (API abstraction)
│   ├── services/               # KeyboardService, ShorebirdService, AppTalker, logging
│   ├── storage/                # Hive + SQLite demos
│   └── engines/                # Platform engines (GoogleMaps, BottomSheet)
├── features/                   # 70+ feature modules, each: cubit/ state/ screens/
├── shared/widgets/             # Reusable UI by group: buttons, inputs, display, feedback, navigation, lists, gestures, media + routes
└── l10n/                       # vi + en localizations
```

**State management split:**
- `flutter_bloc` Cubits — global state (`SettingCubit`, `BaseLoadingCubit`) and per-feature state
- `hooks_riverpod` — functional/hook patterns, locale provider

**Key singletons (do not recreate):**
- `ApiClient` — `lib/core/network/api_client/api_client.dart`
- `AppTalker` — `lib/core/services/talker/app_talker.dart`
- `ShorebirdService` — OTA checks, debounced 15 min
- `KeyboardService` — keyboard height from `window.viewInsets`

**Keyboard handling:** `GlobalNoKeyboardRebuild` prevents widget rebuilds on keyboard show/hide. `KeyboardService` tracks height in logical pixels.

**Logging:** Multi-tier — console via AppTalker, file via `LogFileService`, Google Chat webhook via `LogGoogleChat`, daily rotation via `DailyLogScheduler`.

**OTA:** `OtaSplashScreen` (first route) checks and downloads patches, with time limits; Android restarts by itself, iOS asks. Later checks run on resume; `showOtaUpdateCard` shows progress (estimated: Shorebird reports none), then `OtaReloadScreen` animates the restart. iOS cannot relaunch itself: the app exits and posts a notification. App ID: see `shorebird.yaml`.

**Localization:** `flutter_localization` (Riverpod). Languages: vi, en. Switch via `lib/l10n/helper.dart`. Access: `AppLocalizations.of(context)?.key`.

## Native extensions & release

- Git root is `learn_flutter/` (parent of this dir); Flutter project is `learnflutter/`.
- iOS has extra targets beyond Runner: `ShareExtension`, `LiveActivityExtension`, `NotificationContent`, `HomeWidget`. Extensions use manual signing matching Runner — keep in sync when touching `project.pbxproj`.
- Dart side of native pipelines: `lib/core/services/{live_activity,home_widget,firebase_message,local_notification}` and `lib/features/share_extension`.
- AppHub (staging sideload): `build_ci_cd/app_hub/build_upload.sh android|ios` always creates a Shorebird release (mandatory, so every AppHub build can be patched) from `lib/main.dart` and uploads via `scripts/upload-app-package.mjs`; keys in gitignored `build_ci_cd/.env` (see `build_ci_cd/API_UPLOAD_GUIDE.md`). iOS export uses `build_ci_cd/ExportOptions_enterprise.plist` (manual In-House profiles per target). Bump `pubspec.yaml` build number per upload.
- App icon: `fvm dart run flutter_launcher_icons` (config `flutter_launcher_icons.yaml`) — it corrupts `ASSETCATALOG_COMPILER_*` in `project.pbxproj`; revert that file after running.
- Release/OTA: `fastlane/` (`release_ios.sh`, `release_android.sh`, `patch.sh`; see `fastlane/SHOREBIRD_PIPELINE.md`) and `shore_bird_ci_cd/`.
- Root `*.py` / `*.xlsx` / `*.csv` files are one-off geocoding/data scripts, not app code.

- Android release signing reads gitignored `android/key.properties` (debug key without it). `MAPS_API_KEY` goes in `android/local.properties`; without it maps are blank.
- Logs go to Google Chat only when built with `--dart-define=GCHAT_WEBHOOK_URL=...`. Never put the URL in source: the repo is public.
- Deep link `learnflutter://open/router/...` opens the go_router demo (`Routes.generateRoute`).
- `mobimap_module` exists on one machine only; elsewhere (CI: `.github/workflows/flutter.yml`) run `scripts/stub_mobimap_module.sh`, then `pub get`.

## 3D viewer

- `flutter_3d_controller` is a **vendored path dependency** (`third_party/flutter_3d_controller`), not pub.dev — edit there, not in pub cache.
- Features: `lib/features/house_viewer`, `lib/features/scene_3d_test` (cubit + screens).
- `.glb` models in `assets/3d/` are generated by `scripts/gen_house_*.py` (modules in `assets/3d/modules/`). Re-run script, don't hand-edit.

## Claude tooling

- `.claude/hooks/isc_commit_gate.py` runs on every Bash call (PreToolUse) and gates commits — follow `isc-merge-request-rules` skill when committing.
- Project skills in `.claude/skills/` cover QC/PRD/Maestro flows; agents in `.claude/agents/`.

## Rules & Docs

Detailed rules live in `docs/claude/`:
- `rules-architecture.md` — layer boundaries, Cubit lifecycle, feature module structure
- `rules-api.md` — ApiClient setup, repository pattern, error handling
- `rules-coding.md` — Dart style, widget conventions, state patterns
- `rules-testing.md` — test patterns
- `rules-security.md`, `rules-database.md`
- `context-codebase.md`, `context-domain.md`, `guardrails.md`

## Quirks

- **Tracked build artifacts:** `android/app/.cxx/**` is committed and churns on every native build — don't stage those diffs.
- **No code generation:** Uses `equatable` not `freezed` for value equality (`freezed_annotation` present but optional).
- **Features are demos:** Not all production-grade. Each module explores a specific library/pattern.
- **Dual state management:** Cubits and Riverpod coexist — don't consolidate unless asked.
- **Shorebird Flutter version:** `fastlane/release_*.sh` read it from `.fvmrc`; patches use the version of their release. Run `fastlane/scripts_test.sh` after editing these scripts (fake CLIs, no upload).
- **ONNX on iOS:** official onnxruntime pod CDN (`download.onnxruntime.ai`) is broken, so `ios/Podfile` overrides `onnxruntime-c` / `onnxruntime-objc` 1.23.0 with podspecs in `ios/LocalPods/` that pull the same binaries and sources from GitHub. The Dart package is `onnxruntime_v2` (sync FFI API, supports int8 tensors). Keep the pod version matched to the one `onnxruntime_v2` pins.
- **Commit convention:** Conventional Commits — `feat`, `fix`, `refactor`, `test`, `docs`, `style`.
