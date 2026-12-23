#!/usr/bin/env bash
# Build the web client and Nunchi.app from this checkout, then install it in /Applications.
# The official T3 Code app and its data (~/.t3) are never touched. The previous Nunchi.app goes
# to ~/Library/Caches/nunchi/backups (last three kept, older ones to the Trash).
#
#   nunchi/install.sh            refuse to run while Nunchi is open
#   nunchi/install.sh --restart  build first, then quit Nunchi, install and reopen it
#   nunchi/install.sh --detach   same as --restart, in the background (safe to run from a Nunchi
#                                session, which ends when the app quits); log in the cache folder
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/.." && pwd)"
app="${NUNCHI_APP:-/Applications/Nunchi.app}"
bundle_id="dev.hugohmz.nunchi"
cache="$HOME/Library/Caches/nunchi"
backups="$cache/backups"
base="$(cat "$here/BASE")"
mode="${1:-}"

[[ "$(uname -s)" == Darwin ]] || { echo "macOS only" >&2; exit 1; }

if [[ "$mode" == --detach ]]; then
  mkdir -p "$cache"
  log="$cache/install.log"
  # Double fork into a new session so quitting Nunchi does not take this run with it.
  perl -MPOSIX -e 'fork and exit; POSIX::setsid(); fork and exit; exec @ARGV' -- \
    "$here/install.sh" --restart >"$log" 2>&1 </dev/null
  echo "running in the background, log: $log"
  exit 0
fi

notify() {
  [[ "$mode" == --restart ]] || return 0
  osascript -e "display notification \"$1\" with title \"Nunchi\"" >/dev/null 2>&1 || true
}
trap 'notify "Install failed, see ~/Library/Caches/nunchi/install.log"' ERR

nunchi_pid() {
  lsappinfo info -only pid -app "$bundle_id" 2>/dev/null | sed -n 's/^"pid"=\([0-9][0-9]*\)$/\1/p'
}

[[ -f "$HOME/.config/vite-plus/env" ]] && . "$HOME/.config/vite-plus/env"
command -v vp >/dev/null || { echo "Vite+ (vp) is required: https://viteplus.dev/guide/" >&2; exit 1; }
if [[ "$mode" != --restart && -n "$(nunchi_pid)" ]]; then
  echo "Nunchi is running, quit it first (or use --restart)" >&2
  exit 1
fi

cd "$repo"
echo "1/3 install and build the web client"
vp i --frozen-lockfile
(cd apps/web && vp build)

echo "2/3 build Nunchi.app on $base"
staged="$cache/staged"
"$here/build-app.sh" "$base" "$staged"

pid="$(nunchi_pid)"
if [[ -n "$pid" ]]; then
  echo "quit Nunchi (pid $pid)"
  # SIGTERM runs the app's own shutdown (it stops its server); never SIGKILL.
  kill -TERM "$pid"
  for _ in $(seq 60); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.5
  done
  if kill -0 "$pid" 2>/dev/null; then
    echo "Nunchi did not quit within 30 s, nothing installed" >&2
    exit 1
  fi
fi

echo "3/3 install $app"
mkdir -p "$backups"
if [[ -d "$app" ]]; then
  installed="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist" 2>/dev/null || echo unknown)"
  mv "$app" "$backups/Nunchi $installed $(date +%Y%m%d-%H%M%S).app"
fi
ditto "$staged/Nunchi.app" "$app"
{ ls -dt "$backups"/*.app 2>/dev/null || true; } | tail -n +4 | while read -r old; do trash "$old"; done
echo "installed $app ($base). Data lives in ~/.nunchi."

if [[ "$mode" == --restart ]]; then
  open "$app"
  notify "Updated and reopened"
fi
