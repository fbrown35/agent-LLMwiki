#!/bin/sh
# Opens dist/VaultViewer-mac-$1.dmg and uses the app in it, with a stand-in for Claude. Needs uv.
set -eu
cd "$(dirname "$0")/.."
here=$PWD
T=$(mktemp -d)
pid=
trap 'hdiutil detach -quiet "$T/disk" 2>/dev/null || true; [ -z "$pid" ] || kill "$pid" 2>/dev/null || true; rm -rf "$T"' EXIT
ok() { echo "ok: $1"; }
fail() { echo "FAILED: $1"; exit 1; }

mkdir "$T/disk"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$T/disk" "dist/VaultViewer-mac-$1.dmg"
cp -R "$T/disk/Vault Viewer.app" "$T/"
app="$T/Vault Viewer.app/Contents"
codesign --verify --strict --deep "$T/Vault Viewer.app" || fail signature
ok signature
for f in vault_viewer voice picture; do
    [ "$(lipo -archs "$app/MacOS/$f")" = "$([ "$1" = x64 ] && echo x86_64 || echo arm64)" ] || fail "processor of $f"
    otool -l "$app/MacOS/$f" | grep -q 'minos 15.0' || fail "oldest macOS of $f"
done
ok 'processor and macOS'
[ "$("$app/MacOS/picture" icon/app.icns "$T/raw" 64)" = "64 64" ] || fail picture
ok picture

# A user of its own, with a Korean name and a space in it.
H="$T/시험 사용자"; V="$H/내 위키"; D="$H/Library/Application Support/Vault Viewer"; B="$D/bots/1"
mkdir -p "$V" "$H/.local/bin" "$B/space/files" "$B/space/out" "$B/space/skills"
printf '# 첫 노트\n\n[[둘째]]로 가는 링크\n' >"$V/첫 노트.md"; printf '# 둘째\n' >"$V/둘째.md"
for f in uv uvx; do ln -s "$(command -v $f)" "$H/.local/bin/$f"; done
# It asks for an MCP server first, then makes a document with the bot's own tools and reads it back.
cat >"$H/.local/bin/claude" <<'C'
#!/bin/sh
cat >/dev/null
if [ -f asked ]; then
    python -c 'import docx, docxtpl, openpyxl, pptx, reportlab, pypdf, matplotlib.pyplot, hwpx; d = docx.Document(); d.add_paragraph("보고서"); d.save("out/a.docx")' && said=$(markitdown out/a.docx)
else
    touch asked; printf '{"use":"time"}' >need.json; said=wait
fi
printf '{"type":"result","subtype":"success","is_error":false,"result":"%s"}\n' "$said"
C
chmod +x "$H/.local/bin/claude"
printf 0 >"$B/ai"; printf %s "$V" >"$B/root"; printf 비서 >"$B/name"; : >"$B/about"; printf 시험 >"$B/task"; printf '\036U시험' >"$B/chat"
HOME="$H" "$app/MacOS/vault_viewer" --bot 1
tr '\036' '\n' <"$B/log"; echo
[ -z "$(cat "$B/done")" ] || fail "job: $(cat "$B/done")"
grep -q '^time' "$B/mcp" || fail 'MCP server'
ok 'MCP server runs shut in'
[ "$(cat "$B/answer")" = 보고서 ] || fail "document: $(cat "$B/answer")"
ok 'document made and read'

open -n --env HOME="$H" "$T/Vault Viewer.app" --args "$V"
for i in 1 2 3 4 5 6 7 8 9 10; do sleep 1; pid=$(pgrep -f "$app/MacOS/vault_viewer $V" || true); [ -z "$pid" ] || break; done
[ -n "$pid" ] || fail 'window did not start'
sleep 8
kill -0 "$pid" || fail 'window ended by itself'
cat >"$T/windows.swift" <<'W'
import CoreGraphics
let all = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
let wide = all.filter { "\($0["kCGWindowOwnerPID"]!)" == CommandLine.arguments[1] }.compactMap { ($0["kCGWindowBounds"] as? [String: Double])?["Width"] }
print(wide.contains { $0 > 600 } ? "yes" : "no")
W
[ "$(swift "$T/windows.swift" "$pid")" = yes ] || fail 'no window'
ok 'window open'
# Only on a machine of its own: it shows the whole screen.
[ -z "${CI:-}" ] || screencapture -x "$here/dist/mac-$1.png"
