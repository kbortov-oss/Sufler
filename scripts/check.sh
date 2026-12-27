#!/usr/bin/env bash
# Offline checks: Swift logic tests and Python tests. Never records audio or launches the app.
set -euo pipefail
source "$(dirname "$0")/common.sh"
export SUFLER_HOME="$BUILD_DIR/check-home"      # isolated: never reads the real data folder
rm -rf "$SUFLER_HOME"; mkdir -p "$SUFLER_HOME"
"${COMPILER[@]}" "${LIB_SOURCES[@]}" "$PROJECT_ROOT/tests/swift/main.swift" -o "$BUILD_DIR/swift-tests"
"$BUILD_DIR/swift-tests"
PY="${PYTHON:-$PROJECT_ROOT/.venv/bin/python}"
[[ -x "$PY" ]] || PY=python3
"$PY" -m pytest -q "$PROJECT_ROOT/tests"
