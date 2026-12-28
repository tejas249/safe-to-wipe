#!/bin/bash
# Builds "dist/Safe to Wipe.app" for use on this Mac.
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release --product SafeToWipe
app="dist/Safe to Wipe.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
[ -f AppIcon.icns ] || swift make-icon.swift
cp AppIcon.icns "$app/Contents/Resources/"
cp "$(swift build -c release --show-bin-path)/SafeToWipe" "$app/Contents/MacOS/"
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
