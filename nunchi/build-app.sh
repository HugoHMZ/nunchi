#!/usr/bin/env bash
# Build Nunchi.app from an official T3 Code release and this checkout's web client.
# Usage: nunchi/build-app.sh <tag, e.g. v0.1.17> <output dir>
# The official app keeps its Electron shell, server and permissions. On top of it:
#   - app.asar is unpacked so patch-desktop.mjs can apply (data in ~/.nunchi, no auto-update);
#   - the web client is replaced by apps/web/dist from this checkout (build it first);
#   - own name, bundle id and icon; the t3code:// URL scheme stays with the official app;
#   - ad-hoc signature.
set -euo pipefail

tag="${1:?tag required}"
out="${2:?output dir required}"
version="${tag#v}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/.." && pwd)"
client="$repo/apps/web/dist"

[[ -f "$client/index.html" ]] || { echo "missing $client, build the web app first" >&2; exit 1; }

work="$(mktemp -d "${TMPDIR:-/tmp}/nunchi-build.XXXXXX")"
trap 'rm -rf "$work"' EXIT

arch="$(uname -m)"
[[ "$arch" == arm64 ]] || arch=x64
echo "download $tag ($arch)"
curl -fL --retry 3 --progress-bar -o "$work/app.zip" \
  "https://github.com/pingdotgg/t3code/releases/download/$tag/T3-Code-${version}-${arch}.zip"
ditto -x -k "$work/app.zip" "$work/unzipped"
src="$(find "$work/unzipped" -maxdepth 1 -name '*.app' | head -1)"
[[ -n "$src" ]] || { echo "no .app in the release zip" >&2; exit 1; }

app="$work/Nunchi.app"
mv "$src" "$app"
res="$app/Contents/Resources"

echo "unpack app.asar"
npx -y @electron/asar extract "$res/app.asar" "$res/app"
rm -rf "$res/app.asar" "$res/app.asar.unpacked" "$res/app-update.yml"

echo "patch desktop"
node "$here/patch-desktop.mjs" "$res/app/apps/desktop/dist-electron"

echo "replace web client"
rm -rf "$res/app/apps/server/dist/client"
cp -R "$client" "$res/app/apps/server/dist/client"

echo "icon"
iconset="$work/icon.iconset"
mkdir -p "$iconset"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$here/icon.png" --out "$iconset/icon_${size}x${size}.png" >/dev/null
  sips -z $((size * 2)) $((size * 2)) "$here/icon.png" --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$iconset" -o "$res/icon.icns"

plist="$app/Contents/Info.plist"
pb() { /usr/libexec/PlistBuddy -c "$1" "$plist"; }
pb "Set :CFBundleIdentifier dev.hugohmz.nunchi"
# CFBundleName stays: Electron finds its helper apps by that name.
pb "Add :CFBundleDisplayName string Nunchi" 2>/dev/null || pb "Set :CFBundleDisplayName Nunchi"
pb "Delete :ElectronAsarIntegrity" 2>/dev/null || true
# Leave t3code:// (sign-in and pairing links) to the official app.
i=0
while name="$(pb "Print :CFBundleURLTypes:$i:CFBundleURLName" 2>/dev/null)"; do
  if [[ "$name" == "T3 Code" ]]; then pb "Delete :CFBundleURLTypes:$i"; else i=$((i + 1)); fi
done

echo "sign"
xattr -cr "$app"
codesign --force --deep --sign - "$app" >/dev/null

got="$(pb 'Print CFBundleShortVersionString')"
[[ "$got" == "$version" ]] || { echo "built version $got, expected $version" >&2; exit 1; }

mkdir -p "$out"
rm -rf "$out/Nunchi.app"
ditto "$app" "$out/Nunchi.app"
echo "built $out/Nunchi.app ($version)"
