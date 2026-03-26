#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_DEST="$HOME/Applications/Wakeflow.app"
RESOURCES="$SCRIPT_DIR/Resources"
CONTENTS="$APP_DEST/Contents"

echo "▶ Building..."
cd "$SCRIPT_DIR"
swift package clean
swift build -c release

echo "▶ Packaging..."
rm -rf "$APP_DEST"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"

cp .build/release/Wakeflow "$CONTENTS/MacOS/"
cp "$RESOURCES/icon-inactive.png"    "$CONTENTS/Resources/"
cp "$RESOURCES/icon-inactive@2x.png" "$CONTENTS/Resources/"
cp "$RESOURCES/icon-active.png"      "$CONTENTS/Resources/"
cp "$RESOURCES/icon-active@2x.png"   "$CONTENTS/Resources/"
cp "$RESOURCES/AppIcon.icns"         "$CONTENTS/Resources/"

cat > "$CONTENTS/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Wakeflow</string>
    <key>CFBundleIdentifier</key>
    <string>com.sina.Wakeflow</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleExecutable</key>
    <string>Wakeflow</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
</dict>
</plist>
EOF

echo "▶ Signing..."
codesign --force --deep --sign - "$APP_DEST"

echo "▶ Launching..."
pkill -x Wakeflow 2>/dev/null || true
sleep 0.3
open "$APP_DEST"

echo "✓ Done — Wakeflow.app installed at $APP_DEST"
