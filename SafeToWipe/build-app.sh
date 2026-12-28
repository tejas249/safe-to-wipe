#!/bin/bash
# Builds "dist/Safe to Wipe.app" for use on this Mac.
# With --release, builds for Intel and Apple silicon and also makes the zip for the website.
set -euo pipefail
cd "$(dirname "$0")"
if [ "${1:-}" = --release ]; then
  build() { swift build -c release --product SafeToWipe --triple "$1-apple-macosx14.0" --scratch-path ".build/$1"; }
  build arm64 & arm=$!
  build x86_64 & intel=$!
  wait $arm; wait $intel
  binary=.build/SafeToWipe-universal
  lipo -create -output "$binary" .build/{arm64,x86_64}/release/SafeToWipe
  strip -S -x "$binary"
else
  swift build -c release --product SafeToWipe
  binary="$(swift build -c release --show-bin-path)/SafeToWipe"
fi
app="dist/Safe to Wipe.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
[ -f AppIcon.icns ] || swift make-icon.swift
cp AppIcon.icns "$app/Contents/Resources/"
cp "$binary" "$app/Contents/MacOS/SafeToWipe"
why="Checks which of your files are not backed up. Nothing is changed or sent anywhere."
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>SafeToWipe</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>local.safetowipe</string>
<key>CFBundleName</key><string>Safe to Wipe</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.9</string>
<key>CFBundleVersion</key><string>9</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSDesktopFolderUsageDescription</key><string>$why</string>
<key>NSDocumentsFolderUsageDescription</key><string>$why</string>
<key>NSDownloadsFolderUsageDescription</key><string>$why</string>
<key>NSRemovableVolumesUsageDescription</key><string>$why</string>
</dict></plist>
P
plutil -lint -s "$app/Contents/Info.plist"
codesign --force --sign - "$app"
echo "Built $app"
if [ "${1:-}" = --release ]; then
  zip="dist/Safe-to-Wipe-$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist").zip"
  rm -f "$zip"
  ditto -c -k --keepParent "$app" "$zip"
  echo "Built $zip"
fi
