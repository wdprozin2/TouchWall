#!/bin/sh
set -eu
cd "$(dirname "$0")/../ios/TouchWallCamera"
swiftc Sources/Geometry/*.swift Sources/ContactDetection/*.swift Sources/Gestures/*.swift Tests/main.swift -o .checks && ./.checks
