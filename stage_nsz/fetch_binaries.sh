#!/usr/bin/env bash
# Fetch the NSZ 5.0.0 CLI binaries this bundle ships.
#
# They are upstream's self-contained builds (~53 MB in total), so they are not
# committed. Each file is checked against the digest pinned in plugin.json
# before it is moved into place, which is the same digest Core verifies at run
# time — a tampered or truncated download never reaches the archive.
set -euo pipefail

VERSION="5.0.0"
BASE="https://github.com/nicoboss/nsz/releases/download/${VERSION}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# upstream asset -> staged path
FILES=(
  "nsz-cli-windows-x64.exe:bin/windows/x86_64/nsz.exe"
  "nsz-cli-windows-arm64.exe:bin/windows/arm64/nsz.exe"
  "nsz-cli-linux-x64:bin/linux/x86_64/nsz"
  "nsz-cli-linux-arm64:bin/linux/arm64/nsz"
  "nsz-cli-macos-arm64:bin/macos/arm64/nsz"
)

sha_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

expected_for() {
  python3 - "$HERE/plugin.json" "$1" <<'PY'
import json, sys
manifest, rel = sys.argv[1], sys.argv[2]
for action in json.load(open(manifest))["actions"]:
    for entry in action["execution"]["environments"].values():
        if entry["executable"] == rel:
            print(entry["sha256"])
            raise SystemExit(0)
raise SystemExit(f"{rel} is not declared in plugin.json")
PY
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

for pair in "${FILES[@]}"; do
  asset="${pair%%:*}"
  rel="${pair##*:}"
  dest="$HERE/$rel"
  mkdir -p "$(dirname "$dest")"
  printf 'fetching %s -> %s\n' "$asset" "$rel"
  curl -fsSL --retry 3 -o "$tmp/$asset" "$BASE/$asset"
  want="$(expected_for "$rel")"
  got="$(sha_of "$tmp/$asset")"
  if [ "$want" != "$got" ]; then
    echo "checksum mismatch for $asset" >&2
    echo "  expected $want" >&2
    echo "  got      $got" >&2
    exit 1
  fi
  mv "$tmp/$asset" "$dest"
done

chmod 0755 "$HERE"/bin/linux/*/nsz "$HERE"/bin/macos/arm64/nsz
chmod 0644 "$HERE"/bin/windows/*/nsz.exe
echo "all binaries present and verified"
