#!/bin/bash
# Build a Universal 2 macOS app, ZIP and drag-to-Applications disk image.
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$PROJECT_DIR/builds/macos"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
APP="$BUILD_DIR/Starfighter Defense.app"

if [[ "$(uname -s)" != Darwin ]]; then
    echo "This script requires macOS (codesign, ditto and hdiutil)." >&2
    exit 1
fi
if [[ ! -x "$GODOT_BIN" ]]; then
    echo "Godot not found. Set GODOT_BIN to the Godot executable." >&2
    exit 1
fi
VERSION="$("$GODOT_BIN" --version)"
if [[ "$VERSION" != 4.7.*.stable.* ]]; then
    echo "Expected Godot 4.7 stable; found $VERSION." >&2
    exit 1
fi
TEMPLATE_VERSION="$(echo "$VERSION" | cut -d. -f1-4)"
TEMPLATE="$HOME/Library/Application Support/Godot/export_templates/$TEMPLATE_VERSION/macos.zip"
if [[ ! -f "$TEMPLATE" ]]; then
    echo "Install the $TEMPLATE_VERSION export templates in Godot: Editor > Manage Export Templates." >&2
    echo "Required file: $TEMPLATE" >&2
    exit 1
fi

mkdir -p "$BUILD_DIR"
touch "$PROJECT_DIR/builds/.gdignore"
run_godot() {
    local log="$1"
    shift
    if ! "$GODOT_BIN" "$@" > "$log" 2>&1; then
        cat "$log" >&2
        return 1
    fi
    if grep -Eq '(^|[[:space:]])(SCRIPT ERROR:|ERROR:)' "$log"; then
        cat "$log" >&2
        return 1
    fi
}

echo "Importing with Godot $VERSION …"
# Single-threaded scene notifications avoid an intermittent macOS font-import crash.
run_godot "$BUILD_DIR/import.log" --headless --single-threaded-scene --path "$PROJECT_DIR" --editor --import
echo "Exporting Universal 2 app …"
run_godot "$BUILD_DIR/export.log" --headless --single-threaded-scene --path "$PROJECT_DIR" --export-release macOS "$APP"

EXECUTABLE="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$APP/Contents/Info.plist")"
for architecture in arm64 x86_64; do
    /usr/bin/lipo "$APP/Contents/MacOS/$EXECUTABLE" -verify_arch "$architecture"
done
/usr/bin/plutil -lint "$APP/Contents/Info.plist"
/usr/bin/codesign --verify --deep --strict "$APP"

echo "Packaging ZIP and DMG …"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP" "$BUILD_DIR/StarfighterDefense-macOS-universal.zip"
STAGING="$(mktemp -d "$BUILD_DIR/package.XXXXXX")"
trap 'rm -rf "$STAGING"' EXIT
/usr/bin/ditto "$APP" "$STAGING/Starfighter Defense.app"
cp "$PROJECT_DIR/MACOS.md" "$STAGING/MACOS.md"
cp "$PROJECT_DIR/LIESMICH.md" "$STAGING/LIESMICH.md"
ln -s /Applications "$STAGING/Applications"
/usr/bin/hdiutil create -volname "Starfighter Defense" -srcfolder "$STAGING" -format UDZO -ov "$BUILD_DIR/StarfighterDefense-macOS-universal.dmg"
(cd "$BUILD_DIR" && shasum -a 256 StarfighterDefense-macOS-universal.zip StarfighterDefense-macOS-universal.dmg > SHA256SUMS.txt)
echo "Ready: $APP"
echo "Installer: $BUILD_DIR/StarfighterDefense-macOS-universal.dmg"
