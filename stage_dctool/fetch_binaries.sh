#!/usr/bin/env bash
# Fetch the dctool 1.0.0 release binaries and the xdelta3 helper this bundle
# ships. They are not committed, matching the other staged plugins.
#
# Every download is checked against the digest pinned in plugin.json (dctool)
# or xdelta3-sha256.json (the helper) before it is moved into place. Core
# verifies the dctool digest again before every run.
set -euo pipefail

VERSION="1.0.0"
DCTOOL_BASE="https://github.com/OpenROMs/dctool/releases/download/v${VERSION}"
XDELTA_BASE="https://downloads.sourceforge.net/project/openrom-binaries"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sha_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

expected_dctool() {
  python3 - "$HERE/plugin.json" "$1" <<'PY'
import json, sys
manifest = json.load(open(sys.argv[1]))
rel = sys.argv[2]
for entry in manifest["actions"][0]["execution"]["environments"].values():
    if entry["executable"] == rel:
        print(entry["sha256"])
        raise SystemExit(0)
raise SystemExit(f"{rel} is not declared in plugin.json")
PY
}

expected_xdelta() {
  python3 - "$HERE/xdelta3-sha256.json" "$1" <<'PY'
import json, sys
print(json.load(open(sys.argv[1]))[sys.argv[2]])
PY
}

fetch_verified() {
  local url="$1" dest="$2" want="$3"
  mkdir -p "$(dirname "$dest")"
  printf 'fetching %s\n' "$url"
  curl -fsSL --retry 3 -o "$tmp/$(basename "$dest")" "$url"
  local got
  got="$(sha_of "$tmp/$(basename "$dest")")"
  if [ "$want" != "$got" ]; then
    echo "checksum mismatch for $url" >&2
    echo "  expected $want" >&2
    echo "  got      $got" >&2
    exit 1
  fi
  mv "$tmp/$(basename "$dest")" "$dest"
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# dctool archives -> staged binary
while IFS='|' read -r asset archive_member rel; do
  url="${DCTOOL_BASE}/${asset}"
  mkdir -p "$tmp/extract"
  rm -rf "$tmp/extract"/*
  printf 'fetching %s\n' "$url"
  curl -fsSL --retry 3 -o "$tmp/$asset" "$url"
  case "$asset" in
    *.zip) python3 -m zipfile -e "$tmp/$asset" "$tmp/extract" ;;
    *.tar.gz) tar -xzf "$tmp/$asset" -C "$tmp/extract" ;;
  esac
  src="$(find "$tmp/extract" -type f -name "$archive_member" | head -n 1)"
  [ -n "$src" ] || { echo "missing $archive_member in $asset" >&2; exit 1; }
  dest="$HERE/$rel"
  want="$(expected_dctool "$rel")"
  got="$(sha_of "$src")"
  if [ "$want" != "$got" ]; then
    echo "checksum mismatch for $rel" >&2
    echo "  expected $want" >&2
    echo "  got      $got" >&2
    exit 1
  fi
  mkdir -p "$(dirname "$dest")"
  cp "$src" "$dest"
done <<'EOF'
dctool-1.0.0-windows-x86_64.zip|dctool.exe|bin/windows/x86_64/dctool.exe
dctool-1.0.0-linux-x86_64.tar.gz|dctool|bin/linux/x86_64/dctool
dctool-1.0.0-linux-arm64.tar.gz|dctool|bin/linux/arm64/dctool
dctool-1.0.0-macos-x86_64.tar.gz|dctool|bin/macos/x86_64/dctool
dctool-1.0.0-macos-arm64.tar.gz|dctool|bin/macos/arm64/dctool
EOF

# xdelta3 helper -> beside dctool so ToolResolver finds it with no flag
while IFS='|' read -r platform rel; do
  name=xdelta3
  [ "$platform" = "windows/x86_64" ] && name=xdelta3.exe
  fetch_verified "${XDELTA_BASE}/${platform}/${name}" "$HERE/$rel" "$(expected_xdelta "$platform")"
done <<'EOF'
windows/x86_64|bin/windows/x86_64/xdelta3.exe
linux/x86_64|bin/linux/x86_64/xdelta3
linux/arm64|bin/linux/arm64/xdelta3
macos/x86_64|bin/macos/x86_64/xdelta3
macos/arm64|bin/macos/arm64/xdelta3
EOF

chmod 0755 "$HERE"/bin/linux/*/dctool "$HERE"/bin/linux/*/xdelta3 \
  "$HERE"/bin/macos/*/dctool "$HERE"/bin/macos/*/xdelta3
chmod 0644 "$HERE"/bin/windows/x86_64/dctool.exe "$HERE"/bin/windows/x86_64/xdelta3.exe
echo "all binaries present and verified"
