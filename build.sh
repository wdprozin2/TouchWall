#!/bin/sh
set -eu
cd "$(dirname "$0")/android"
sh gradlew :app:testDebugUnitTest :app:lintDebug :app:assembleDebug
mkdir -p ../releases
cp app/build/outputs/apk/debug/app-debug.apk ../releases/TouchWall-debug.apk
