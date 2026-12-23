#!/bin/bash
# mobimap_module is an internal package at a path that only exists on one machine.
# Run this anywhere else (CI, a fresh clone): it puts an empty stand-in in its place, through
# pubspec_overrides.yaml (ignored by git). Everything but the MobiMap demo works.
set -euo pipefail
cd "$(dirname "$0")/.."
stub=.dart_tool_stub/mobimap_module
mkdir -p "$stub/lib/bridge"
cat >"$stub/pubspec.yaml" <<'YAML'
name: mobimap_module
version: 0.0.1
environment:
  sdk: ^3.6.2
dependencies:
  flutter:
    sdk: flutter
YAML
cat >"$stub/lib/bridge/mobimap_module.dart" <<'DART'
import 'package:flutter/material.dart';

class MobiMapModule {
  static void open(
    BuildContext context, {
    String? token,
    String? empCode,
    String? initialRoute,
    String? username,
    String? env,
    bool? isDarkMode,
    String? fontName,
    Color? primaryColor,
  }) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Bản build này không có MobiMap')));
}
DART
# This file replaces the dependency_overrides of pubspec.yaml, so it repeats them.
cat >pubspec_overrides.yaml <<YAML
dependency_overrides:
  flutter_3d_controller:
    path: third_party/flutter_3d_controller
  mobimap_module:
    path: $stub
YAML
echo "✅ mobimap_module → $stub"
