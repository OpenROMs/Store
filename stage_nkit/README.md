# NKit

NKit is a lossless Nintendo GameCube, Wii, and Wii U disc image toolkit. It
converts, restores, verifies, and compresses disc images while keeping the
original data byte-identical, so a converted image can always be expanded back
to a bit-for-bit copy of the source disc.

This is the **community-packaged** OpenROM plugin build of NKit. It bundles
Nanook's official standalone CLI executables, unmodified.

- **Upstream:** https://github.com/Nanook/NKit
- **Original author:** Nanook
- **Version:** 3.2.2
- **License:** MIT (see `LICENSE`)

## What it does

NKit handles the GameCube/Wii/Wii U disc formats used by preservation and
emulation workflows:

- **Restoration** — rebuild a full, byte-identical disc image from an NKit image.
- **NKit conversion** — shrink a disc to `.nkit.iso` losslessly, including
  relocated DOLs and custom disc layouts.
- **WUA** — Wii U archive output, with image and index formats configurable
  independently (`image=wux` with `index=app`, `wua`, or `loadiine`).
- **ZArchive** — parallel per-block ZStd compression for WUA output.
- **Verification** — check images against checksums, DAT files, and NKit scans.

### Supported routes

| From | To |
| --- | --- |
| ISO | WUA |
| WUD | Loadiine |
| WUX | WUA |
| RVZ | ISO |
| GCZ | ISO |

## Platforms

| Platform | Executable |
| --- | --- |
| Windows x64 | `bin/windows/x86_64/nkit.exe` |
| Linux x64 | `bin/linux/x86_64/nkit` |
| macOS arm64 (Apple Silicon) | `bin/macos/arm64/nkit` |
| macOS x64 (Intel) | `bin/macos/x86_64/nkit` |

## Usage

```bash
nkit convert --input game.iso --output game.wua
```

`--output` names a **directory**; NKit derives the output filename from the
input. Run `nkit --help` for the full task list, which also covers `expand`,
`extract`, `fix`, `fixextract`, `scan`, `verify`, `dedupe`, `ogmr`, and `wipe`.

## What changed in 3.2.2

3.2.2 is a bug-fix release focused on data integrity and pipeline stability:

- **Fixed** — GameCube NKit ISO read corruption when the relocated-DOL path met a
  junk-encoded FST file at the same compact-source position.
- **Fixed** — pipeline stalls and hangs on slow or network-backed storage, and
  during GameCube compaction.
- **Fixed** — CHD damaged-hunk crashes and RVZ conversion thread leaks (~17
  threads per image in batch runs).
- **Fixed** — Linux system-install config persistence and save handling.

## Notes on this build

- The bundled executables are the upstream CLI release binaries, taken as-is from
  the `v3.2.2` release assets. Their SHA-256 digests are recorded in
  `plugin.json` and verified on install.
- Upstream 3.2.2 ships self-contained AOT-compiled native executables; no .NET
  runtime is required. On Linux NKit still needs `libicu` present (or
  `DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1`); Windows and macOS need no extra
  runtime.
- Only the `nkit` CLI is bundled. The upstream archive also ships a `nkds`
  DataStore CLI and a per-platform `nkit.yaml`/`defaults/` seed; neither is
  included. NKit runs in *system* mode without a local config and creates its own
  configuration on first run, which is why it is not duplicated per platform.
- Upstream 3.2.2 fixed Linux system-install config and persistence, so the
  no-local-config path remains supported.

## Credits

NKit was created by **Nanook** and is maintained upstream at
<https://github.com/Nanook/NKit>. This plugin is an OpenROM community
repackage; it does not modify the binaries. All credit for NKit belongs to its
original author.
