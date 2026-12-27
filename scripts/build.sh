#!/usr/bin/env bash
# Builds dist/Sufler.app (Apple Silicon, macOS 15+). Does not launch it.
set -euo pipefail
source "$(dirname "$0")/common.sh"
APP="$OUTPUT_DIR/Sufler.app"
C="$APP/Contents"
PYTHON="${SUFLER_PYTHON:-$PROJECT_ROOT/.venv/bin/python}"
rm -rf "$APP"
mkdir -p "$C/MacOS" "$C/Resources/Fonts" "$C/Resources/asr" "$C/Resources/ru.lproj" "$C/Resources/en.lproj"
"${COMPILER[@]}" -O "${APP_SOURCES[@]}" -o "$C/MacOS/Sufler"
cat > "$C/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.sufler</string>
<key>CFBundleName</key><string>Sufler</string>
<key>CFBundleDisplayName</key><string>Sufler</string>
<key>CFBundleExecutable</key><string>Sufler</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>ru</string></array>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSArchitecturePriority</key><array><string>arm64</string></array>
<key>NSHighResolutionCapable</key><true/>
<key>ATSApplicationFontsPath</key><string>Fonts</string>
<key>SuflerPython</key><string>$PYTHON</string>
<key>NSMicrophoneUsageDescription</key><string>Sufler transcribes the meeting on this Mac. Audio is not sent anywhere.</string>
<key>NSScreenCaptureUsageDescription</key><string>Needed to hear the other side of the call through system audio. The screen image is not saved.</string>
</dict></plist>
PLIST
cat > "$C/Resources/ru.lproj/InfoPlist.strings" <<'STRINGS'
CFBundleDisplayName = "Суфлер";
NSMicrophoneUsageDescription = "Суфлер расшифровывает встречу на этом Маке. Звук никуда не отправляется.";
NSScreenCaptureUsageDescription = "Нужен, чтобы слышать собеседников через системный звук. Картинка экрана не сохраняется.";
STRINGS
printf 'CFBundleDisplayName = "Sufler";\n' > "$C/Resources/en.lproj/InfoPlist.strings"
cp "$PROJECT_ROOT"/asr/{worker,segment,cards,home}.py "$C/Resources/asr/"
cp "$PROJECT_ROOT"/fonts/*.ttf "$PROJECT_ROOT/fonts/OFL.txt" "$C/Resources/Fonts/"
cp "$PROJECT_ROOT/icon.icns" "$C/Resources/"
codesign --force --sign - --identifier local.sufler "$APP"
codesign --verify --deep --strict "$APP"
[[ -x "$PYTHON" ]] || echo "Note: $PYTHON not found yet. Run scripts/setup.sh before recording." >&2
echo "Built: $APP"
