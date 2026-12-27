#!/usr/bin/env bash
# Shared settings for build and check scripts.
set -euo pipefail
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${SUFLER_BUILD_DIR:-$PROJECT_ROOT/.build}"
OUTPUT_DIR="${SUFLER_OUTPUT_DIR:-$PROJECT_ROOT/dist}"
case "$BUILD_DIR" in /*) ;; *) BUILD_DIR="$PROJECT_ROOT/$BUILD_DIR" ;; esac
case "$OUTPUT_DIR" in /*) ;; *) OUTPUT_DIR="$PROJECT_ROOT/$OUTPUT_DIR" ;; esac
VERSION="$(cat "$PROJECT_ROOT/VERSION")"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid VERSION" >&2; exit 1; }
mkdir -p "$BUILD_DIR/module-cache"
export CLANG_MODULE_CACHE_PATH="$BUILD_DIR/module-cache"
TARGET="arm64-apple-macosx15.0"
COMPILER=(xcrun swiftc -swift-version 5 -module-cache-path "$BUILD_DIR/module-cache" -target "$TARGET")
APP_SOURCES=("$PROJECT_ROOT"/app/*.swift)
# Everything except main.swift, for test and preview executables that bring their own entry point.
LIB_SOURCES=()
for f in "${APP_SOURCES[@]}"; do [[ "$(basename "$f")" == main.swift ]] || LIB_SOURCES+=("$f"); done
