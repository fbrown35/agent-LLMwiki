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
cp icon/app.icns "$app/Resources/"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Vault Viewer</string>
<key>CFBundleIdentifier</key><string>local.vault-viewer</string>
<key>CFBundleExecutable</key><string>vault_viewer</string>
<key>CFBundleIconFile</key><string>app</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.6.0</string>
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
    mkdir "$box/in" "$box/disk"
    cp -R "Vault Viewer.app" "$box/in/"
    ln -s /Applications "$box/in/Applications"
    cp icon/app.icns "$box/in/.VolumeIcon.icns"
    hdiutil create -quiet -volname "Vault Viewer" -srcfolder "$box/in" -format UDRW "$box/open.dmg"
    # The disk shows its icon only when marked to, which can be done only while it is open.
    hdiutil attach -quiet -nobrowse -mountpoint "$box/disk" "$box/open.dmg"
    xattr -wx com.apple.FinderInfo 0000000000000000040000000000000000000000000000000000000000000000 "$box/disk" || { hdiutil detach -quiet "$box/disk"; exit 1; }
    hdiutil detach -quiet "$box/disk"
    mkdir -p dist
    hdiutil convert -quiet -ov "$box/open.dmg" -format UDZO -o dist/VaultViewer-mac-arm64.dmg
fi
