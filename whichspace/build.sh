#!/bin/zsh -e
cd "$(dirname "$0")"

APP=WhichSpace.app

swiftc Sources/*.swift \
  -import-objc-header Sources/bridge.h \
  -framework AppKit -framework CoreGraphics \
  -O -o WhichSpace

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
mv WhichSpace "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
codesign --force -s - "$APP"

echo "Built $APP"
