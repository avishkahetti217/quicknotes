#!/bin/zsh
# Builds QuickNotes.app into ./build. Run with "install" to also copy it to Applications.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP=build/QuickNotes.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/QuickNotes "$APP/Contents/MacOS/QuickNotes"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>QuickNotes</string>
    <key>CFBundleDisplayName</key><string>QuickNotes</string>
    <key>CFBundleIdentifier</key><string>local.quicknotes.app</string>
    <key>CFBundleExecutable</key><string>QuickNotes</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "install" ]]; then
    DEST=/Applications
    [[ -w "$DEST" ]] || DEST="$HOME/Applications"
    mkdir -p "$DEST"
    pkill -x QuickNotes 2>/dev/null || true
    rm -rf "$DEST/QuickNotes.app"
    cp -R "$APP" "$DEST/"
    open "$DEST/QuickNotes.app"
    echo "Installed to $DEST/QuickNotes.app and launched"
fi
