#!/usr/bin/env bash
# preview.sh FOLDER [en|ru]: snapshots of every window state in both themes (FOLDER/<lang>-<theme>-<scene>.png).
# Uses only the example cards: SUFLER_HOME points to a throwaway folder inside .build/.
# Needs Screen Recording permission for the terminal (screencapture of one window).
set -euo pipefail
source "$(dirname "$0")/../scripts/common.sh"
OUT="${1:?folder}"; LANG_CODE="${2:-en}"; mkdir -p "$OUT"
export SUFLER_HOME="$BUILD_DIR/preview-home" SUFLER_LANG="$LANG_CODE" SUFLER_FONTS="$PROJECT_ROOT/fonts"
rm -rf "$SUFLER_HOME"; mkdir -p "$SUFLER_HOME/sessions"
CARDS="$PROJECT_ROOT/examples/cards.example.json"; [[ "$LANG_CODE" == ru ]] && CARDS="$PROJECT_ROOT/examples/cards.example.ru.json"
cp "$CARDS" "$SUFLER_HOME/cards.json"
"${COMPILER[@]}" "${LIB_SOURCES[@]}" "$PROJECT_ROOT/tests/preview/main.swift" -o "$BUILD_DIR/pv"
SCENES="start picked listening cue compact mic-changed no-audio agent-off"
for t in night paper; do
  for s in $SCENES; do
    [[ $s == agent-off ]] && rm -f "$SUFLER_HOME/sessions/agent.alive" || touch "$SUFLER_HOME/sessions/agent.alive"
    name="$OUT/$LANG_CODE-$t-$s"
    "$BUILD_DIR/pv" "$s" --theme "$t" > "$name.id" 2>> "$BUILD_DIR/preview-fonts.log" & pid=$!
    sleep 2; screencapture -x -o -l"$(head -1 "$name.id")" "$name.png"; kill $pid 2>/dev/null || true; wait $pid 2>/dev/null || true
    rm -f "$name.id"
    # convert from the display profile to sRGB so colours match the design tokens
    sips --matchTo "/System/Library/ColorSync/Profiles/sRGB Profile.icc" "$name.png" >/dev/null
  done
done
rm -rf "$SUFLER_HOME"
echo "snapshots: $OUT"
