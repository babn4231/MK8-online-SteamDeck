#!/usr/bin/env bash
# Apply a locally downloaded, compiled launcher to a separate extracted AppImage.
set -euo pipefail
if [[ $# != 2 ]]; then
  echo "Usage: bash apply-launcher-patch.sh ORIGINAL_APPIMAGE PATCHED_LAUNCHER" >&2
  exit 2
fi
image=$(realpath -- "$1")
binary=$(realpath -- "$2")
[[ -f "$image" && -x "$image" && -f "$binary" ]]
file "$binary" | grep -q 'ELF 64-bit.*x86-64'
dest="$(dirname "$image")/MK8-online-patched.AppDir"
[[ ! -e "$dest" ]] || { echo "Destination already exists: $dest" >&2; exit 1; }
tmp=$(mktemp -d "$(dirname "$image")/.mk8-patch.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
(cd "$tmp"; "$image" --appimage-extract >/dev/null)
root="$tmp/squashfs-root"
python3 - "$root/.mk8-package.json" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    marker = json.load(f)
assert marker["version"] == "0.7.1" and marker["arch"] == "x86_64"
PY
[[ -f "$root/usr/bin/Launcher" && -x "$root/AppRun" ]]
install -m 755 "$binary" "$root/usr/bin/Launcher"
mv -- "$root" "$dest"
printf 'Patched entry: %s/AppRun\nOriginal AppImage unchanged.\n' "$dest"
