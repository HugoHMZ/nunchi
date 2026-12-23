#!/usr/bin/env bash
# Build the web client and Nunchi.app from this checkout, then install it in /Applications.
# The official T3 Code app and its data (~/.t3) are never touched. The previous Nunchi.app goes
# to ~/Library/Caches/nunchi/backups (last three kept, older ones to the Trash).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/.." && pwd)"
app="${NUNCHI_APP:-/Applications/Nunchi.app}"
cache="$HOME/Library/Caches/nunchi"
backups="$cache/backups"
base="$(cat "$here/BASE")"

[[ "$(uname -s)" == Darwin ]] || { echo "macOS only" >&2; exit 1; }
[[ -f "$HOME/.config/vite-plus/env" ]] && . "$HOME/.config/vite-plus/env"
command -v vp >/dev/null || { echo "Vite+ (vp) is required: https://viteplus.dev/guide/" >&2; exit 1; }
if pgrep -f "$app/Contents/MacOS/" >/dev/null; then
  echo "Nunchi is running, quit it first" >&2
  exit 1
fi

cd "$repo"
echo "1/3 install and build the web client"
vp i --frozen-lockfile
(cd apps/web && vp build)

echo "2/3 build Nunchi.app on $base"
staged="$cache/staged"
"$here/build-app.sh" "$base" "$staged"

echo "3/3 install $app"
mkdir -p "$backups"
if [[ -d "$app" ]]; then
  installed="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist" 2>/dev/null || echo unknown)"
  mv "$app" "$backups/Nunchi $installed $(date +%Y%m%d-%H%M).app"
fi
ditto "$staged/Nunchi.app" "$app"
{ ls -dt "$backups"/*.app 2>/dev/null || true; } | tail -n +4 | while read -r old; do trash "$old"; done
echo "installed $app ($base). Data lives in ~/.nunchi."
