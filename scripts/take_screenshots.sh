#!/bin/bash
# Takes the store screenshots for all languages on a running Android
# emulator/device and writes them to
# fastlane/metadata/android/<locale>/images/phoneScreenshots/.
#
# Usage: ./scripts/take_screenshots.sh [device id]
#
# For the run the screen is switched to a smartphone resolution (default
# 1080x1920 at 420 dpi, i.e. 411x731 dp) and reset afterwards. Override with
# SCREENSHOT_SIZE=WIDTHxHEIGHT and SCREENSHOT_DENSITY=DPI. Google Play only
# accepts screenshots whose long side is at most twice the short side.
set -e

cd "$(dirname "$0")/.."

if [ -f "$PWD/flutter/bin/flutter" ]; then
    FLUTTER_CMD="$PWD/flutter/bin/flutter"
else
    FLUTTER_CMD="flutter"
fi

if command -v adb > /dev/null; then
    ADB=adb
elif [ -n "$ANDROID_HOME" ] && [ -x "$ANDROID_HOME/platform-tools/adb" ]; then
    ADB="$ANDROID_HOME/platform-tools/adb"
else
    echo "adb not found, add it to PATH or set ANDROID_HOME"
    exit 1
fi

if [ -n "$1" ]; then
    export ANDROID_SERIAL="$1"
elif [ -z "$ANDROID_SERIAL" ]; then
    DEVICES=$("$ADB" devices | awk 'NR > 1 && $2 == "device" { print $1 }')
    if [ "$(echo "$DEVICES" | grep -c .)" -ne 1 ]; then
        echo "Connect exactly one Android device/emulator or pass its id:"
        echo "$DEVICES"
        exit 1
    fi
    export ANDROID_SERIAL="$DEVICES"
fi

SIZE="${SCREENSHOT_SIZE:-1080x1920}"
DENSITY="${SCREENSHOT_DENSITY:-420}"

reset_screen() {
    "$ADB" shell wm size reset || true
    "$ADB" shell wm density reset || true
}
trap reset_screen EXIT

echo "Using $ANDROID_SERIAL with $SIZE at $DENSITY dpi"
"$ADB" shell wm size "$SIZE"
"$ADB" shell wm density "$DENSITY"

# Profile mode: no debug banner and no debug-only UI. Debug runs do not
# capture screenshots at all (see integration_test/screenshot_test.dart).
"$FLUTTER_CMD" drive \
    --profile \
    --flavor fdroid \
    --driver=test_driver/integration_test.dart \
    --target=integration_test/screenshot_test.dart \
    -d "$ANDROID_SERIAL"
