#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="build/Brightness Sync.app"
contents="$app/Contents"
mkdir -p build

clang -Wall -fobjc-arc -framework Foundation -Isrc tests/SyncTests.m src/Sync.m -o build/tests
build/tests

rm -rf "$app" build/AppIcon.iconset
mkdir -p "$contents/MacOS" "$contents/Resources/es.lproj" build/AppIcon.iconset
plutil -lint assets/Info.plist assets/es.strings
cp assets/Info.plist "$contents/Info.plist"
cp assets/es.strings "$contents/Resources/es.lproj/Localizable.strings"

clang -Wall -fobjc-arc -framework Cocoa assets/Icon.m -o build/icon
build/icon
iconutil -c icns build/AppIcon.iconset -o "$contents/Resources/AppIcon.icns"

clang -Wall -O2 -fobjc-arc -mmacosx-version-min=13.0 -arch arm64 -arch x86_64 \
    -framework Cocoa -framework CoreGraphics -framework ServiceManagement \
    src/Sync.m src/App.m -o "$contents/MacOS/BrightnessSync"
codesign --force --sign - "$app"
codesign --verify --strict --all-architectures "$app"
ditto -c -k --norsrc --keepParent "$app" build/Brightness-Sync.zip
