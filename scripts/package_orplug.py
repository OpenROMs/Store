#!/usr/bin/env python3
"""Package a staged plugin directory into a deterministic `.orplug` archive.

An `.orplug` is a ZIP whose entries sit at the archive root (so `plugin.json`
is the first thing a reader sees and the manifest's relative paths such as
`bin/linux/x86_64/nkit` resolve against the archive root).

The archive is built deterministically — entries are sorted and every member
gets a fixed timestamp — so re-packaging the same staged files yields the same
SHA-256. That is what makes the checksum recorded in D1 independently
reproducible by anyone who rebuilds from the same inputs.

The staged manifest is validated first (see `scripts/orplug_manifest.py`), so a
broken plugin.json or a UI button that names an action nobody declares fails
before an archive exists. Pass `--skip-validation` only to inspect a broken
stage, and `--require-binaries` when the native binaries must already be in
place (they are usually downloaded into `bin/` first).

Usage:
    python3 scripts/package_orplug.py <stage_dir> <output.orplug> [options]
"""

from __future__ import annotations

import hashlib
import os
import sys
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orplug_manifest

# Fixed timestamp for every entry (1980-01-01, the ZIP epoch) so the output does
# not depend on when the files were created.
ZIP_DATE = (1980, 1, 1, 0, 0, 0)


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def build(stage_dir: str, out_path: str) -> str:
    if not os.path.isdir(stage_dir):
        sys.exit(f"stage directory not found: {stage_dir}")

    entries: list[tuple[str, str]] = []
    for root, _dirs, files in os.walk(stage_dir):
        for name in files:
            full = os.path.join(root, name)
            rel = os.path.relpath(full, stage_dir).replace(os.sep, "/")
            entries.append((rel, full))
    entries.sort(key=lambda e: e[0])

    if not any(rel == "plugin.json" for rel, _ in entries):
        sys.exit("stage directory has no plugin.json at its root")

    with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as zf:
        for rel, full in entries:
            info = zipfile.ZipInfo(rel, date_time=ZIP_DATE)
            info.compress_type = zipfile.ZIP_DEFLATED
            # Preserve the executable bit so the binaries stay runnable after
            # extraction (zip stores the Unix mode in the external attributes).
            # Normalise to 0644/0755: the digest must depend on the content and
            # the executable bit, not on the umask of whoever staged the files.
            executable = os.stat(full).st_mode & 0o111
            info.external_attr = (0o755 if executable else 0o644) << 16
            with open(full, "rb") as src, zf.open(info, "w") as dst:
                for chunk in iter(lambda: src.read(1024 * 1024), b""):
                    dst.write(chunk)

    return sha256_file(out_path)


def main() -> None:
    args = [arg for arg in sys.argv[1:] if not arg.startswith("--")]
    flags = {arg for arg in sys.argv[1:] if arg.startswith("--")}
    if len(args) != 2:
        sys.exit(__doc__)
    stage_dir, out_path = args

    if "--skip-validation" not in flags:
        try:
            notes = orplug_manifest.validate(
                stage_dir,
                os.environ.get("ORPLUG_SCHEMA_DIR"),
                require_binaries="--require-binaries" in flags,
            )
        except orplug_manifest.ManifestError as exc:
            sys.exit(f"refusing to package {stage_dir}: {exc}")
        for note in notes:
            print(f"  {note}")

    digest = build(stage_dir, out_path)
    size = os.path.getsize(out_path)
    print(f"packaged : {out_path}")
    print(f"size     : {size} bytes")
    print(f"sha256   : {digest}")


if __name__ == "__main__":
    main()
