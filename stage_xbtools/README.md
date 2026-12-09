# XBTools

One CLI for **Original Xbox** and **Xbox 360** disc images. It reads and writes
XISO, CCI, CSO, ZAR and GoD, verifies disc geometry and checksums, extracts
files, and rebuilds an image's AVL tree.

- Publisher: **M5 Dev** (`m5dev`)
- Category: Microsoft
- Version: 1.0.0
- Upstream: <https://github.com/OpenROMs/xbtools>

## Supported platforms

| Platform | Architecture | Binary |
| --- | --- | --- |
| Windows | x86_64 | `bin/windows/x86_64/xbtools.exe` |
| Linux | x86_64 | `bin/linux/x86_64/xbtools` |
| Linux | arm64 | `bin/linux/arm64/xbtools` |
| macOS | Apple Silicon (arm64) | `bin/macos/arm64/xbtools` |
| macOS | Intel (x86_64) | `bin/macos/x86_64/xbtools` |

The macOS builds carry their OpenSSL, libcurl and compression dylibs in the
sibling `libs/` directory (`@executable_path/libs/`). Keep `libs/` next to the
binary when unpacking by hand; OpenROM extracts the whole archive and preserves
the layout.

## Formats

| Format | Read | Write |
| --- | --- | --- |
| XISO (`.iso`, `.xiso`) | Yes | Yes |
| CCI | Yes | Yes |
| CSO | Yes | Yes |
| ZAR | Yes | Yes |
| GoD (folder) | Yes | Yes |
| Loose files (DIR) | Yes | Yes |

XBTools merges the engine behind **XGDTool** with **extract-xiso**'s
rewrite/defrag logic and the **ZArchive** container library. It replaces the
`xgdtool` and `extract-xiso` plugins with a single binary, and adds CSO and GoD
support that neither of them had.

## Usage

```bash
# Read a compressed Xbox 360 image back to XISO
xbtools convert -i game.zar -o game.iso --xiso
xbtools convert -i game.cci -o game.iso --xiso
xbtools convert -i game.cso -o game.iso --xiso

# Other directions
xbtools convert -i game.iso -o out/ --zar --threads 4
xbtools convert -i game.iso -o out/ --cci
xbtools convert -i game.iso -o out/ --cso -l 9
xbtools convert -i game.iso -o out/ --god --split
xbtools convert -i <god-folder> -o game.iso --xiso

# Inspect, verify, extract, defragment
xbtools list    -i game.iso
xbtools verify  -i game.iso
xbtools extract -i game.iso -o files/ --filter '*.xbe'
xbtools rewrite -i game.iso -o game.optimized.iso --checksum
```

`--scrub` zeroes unused sectors, `--partial-scrub` / `--trim` keeps only used
sectors, `--split` splits output at the 4 GB boundary, `--smart-rename` names
output `[TitleID] GameName`, and `--xemu` / `--xenia` / `--xbox360` / `--ogxbox`
apply emulator presets.

### Routes in OpenROM

OpenROM registers the decompression direction, because that is what turns a
stored image into something an emulator can boot:

- `ZAR -> XISO`
- `CCI -> XISO`
- `CSO -> XISO`

GoD is a **folder** format, so it has no extension OpenROM can detect; convert
GoD folders with the CLI (`xbtools convert -i <god-folder> -o game.iso --xiso`).
Writing ZAR/CCI/CSO/GoD from an XISO is also CLI-only: a plugin manifest binds
one fixed argument vector to every route, and those directions each need a
different format flag.

## Licensing and credit

This extension repackages the **v1.0.0** release binaries from
[OpenROMs/xbtools](https://github.com/OpenROMs/xbtools) unmodified. The bundled
`LICENSE` is the upstream **GNU General Public License v3.0**
(`GPL-3.0-or-later`).

XBTools is built on three projects, credited in `ATTRIBUTION.md` upstream:

- [XGDTool](https://github.com/Ashnar2602/XGDTool) (GPL-3.0) — core engine and
  all format handling.
- [ZArchive](https://github.com/Exzap/ZArchive) (MIT-No-Attribution) — ZAR
  container library.
- [extract-xiso](https://github.com/XboxDev/extract-xiso) (BSD-4-Clause) —
  rewrite and defragmentation logic.
