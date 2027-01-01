#!/bin/sh
# Builds "Vault Viewer.app" next to this script; with `dmg`, its installer in dist as well.
set -eu
cd "$(dirname "$0")"
PATH="$HOME/.blood/bin:$PATH"
app="Vault Viewer.app/Contents"
mkdir -p "$app/MacOS"
blood build -o "$app/MacOS/vault_viewer"
for helper in voice picture; do
    if [ $helper.swift -nt "$app/MacOS/$helper" ]; then
        swiftc -O -swift-version 5 -suppress-warnings $helper.swift -o "$app/MacOS/$helper"
    fi
done
rm -rf "$app/Resources"
cp -R resources "$app/Resources"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Vault Viewer</string>
<key>CFBundleIdentifier</key><string>local.vault-viewer</string>
<key>CFBundleExecutable</key><string>vault_viewer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.3.0</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSMicrophoneUsageDescription</key><string>말한 내용을 글로 바꿔 입력하는 데 마이크를 씁니다.</string>
<key>NSSpeechRecognitionUsageDescription</key><string>말한 내용을 글로 바꿔 입력합니다.</string>
</dict></plist>
PLIST
codesign --force --sign - "$app/MacOS/voice" "$app/MacOS/picture"
codesign --force --sign - "Vault Viewer.app"
# The installer: a disk image to drag the app out of.
if [ "${1:-}" = dmg ]; then
    box=$(mktemp -d)
    trap 'rm -rf "$box"' EXIT
    cp -R "Vault Viewer.app" "$box/"
    ln -s /Applications "$box/Applications"
    mkdir -p dist
    hdiutil create -quiet -ov -volname "Vault Viewer" -srcfolder "$box" -format UDZO dist/VaultViewer-mac-arm64.dmg
fi
