# Saturn Patcher

Applies **Sega Saturn Patcher** (`.ssp`) patches to Sega Saturn disc images.
`.ssp` archives are how the Saturn translation and hacking scene ships fan
translations, region fixes and hacks, so this extension is the apply step for
that ecosystem inside OpenROM.

- Publisher: **M5 Dev** (`m5dev`)
- Category: Sega
- Version: 0.2.2
- Upstream: <https://github.com/OpenROMs/saturn-patcher> (port of
  <https://github.com/ralfguth/saturn-patcher-egui>)

## Supported platforms

| Platform | Architecture | Binary |
| --- | --- | --- |
| Windows | x86_64 | `bin/windows/x86_64/saturn-patcher.exe` |
| Linux | x86_64 | `bin/linux/x86_64/saturn-patcher` |
| Linux | arm64 | `bin/linux/arm64/saturn-patcher` |
| macOS | Apple Silicon (arm64) | `bin/macos/arm64/saturn-patcher` |
| macOS | Intel (x86_64) | `bin/macos/x86_64/saturn-patcher` |

Linux needs `libzip.so.4`, which ships in the sibling `libs/` directory; the
macOS binaries resolve their OpenSSL and libzip dylibs the same way
(`@executable_path/libs/`). Keep the `libs/` directories next to the binaries
when unpacking by hand — OpenROM extracts the whole archive and preserves the
layout.

This bundle ships the **command-line** binary only. Upstream also publishes a
GUI, which is not used by OpenROM and is therefore not packaged.

v0.2.2 is a release-packaging fix: the Linux GUI failed to start without SDL2
installed, so the archive now carries `libSDL2-2.0.so.0` beside `libzip`. The
CLI payload is unchanged from v0.2.1 (byte-identical on Linux and macOS); the
Windows executable differs only in its embedded version resource.

## Usage

The tool takes positional arguments and has two modes:

```bash
# Apply a patch. Rewrites Track 1 of the .bin IN PLACE.
saturn-patcher <patch.ssp> <track1.bin>

# Build a patch from an original and a modified Track 1 .bin.
saturn-patcher build <original.bin> <modified.bin> <out.ssp> [--version <v>]
```

Applying rewrites Track 1 of a raw **2352-byte/sector** `.bin` rip. It does not
create a new file, so copy your dump first — the tool does not back up.

In OpenROM this is the SSP apply path: OpenROM resolves the `saturn-patcher`
binary for your platform and runs it with the patch and the track-1 BIN.

### `.ssp` Patch Builder

v0.2.0 added a native builder, so translations and hacks can be *created* with
the same binary that applies them. It walks the ISO9660 tree of both Track 1
BINs, `bsdiff`s every changed file and writes `changes.md5`, `version.txt` and
one patch entry per file, producing an archive that Sega Saturn Patcher reads.
`--version <v>` sets the `version.txt` label (default `1.0`).

### Supported routes

- `CUE -> CUE`
- `BIN -> BIN`
- `ISO -> ISO`

## How it works

A clean-room re-implementation of the `.ssp` apply path — no .NET, no Wine:

1. ZIP extraction of the `.ssp` archive.
2. ISO9660 directory walk over raw 2352-byte sectors.
3. `bsdiff` patching of each file.
4. Mode-1 EDC + ECC P/Q regeneration so the result stays a valid disc.

The builder runs the same pipeline in reverse: it diffs each changed file and
writes the `.ssp` archive directly.

### Limitations

- Only handles `.ssp` patches that keep every patched file the same size
  (in-place rewrite). Patches that *grow* a file would need a full ISO rebuild,
  which is not implemented.
- Operates on **Track 1** of a BIN/CUE rip only.

## Licensing and credit

This extension repackages the **v0.2.2** release binaries from
[OpenROMs/saturn-patcher](https://github.com/OpenROMs/saturn-patcher) unmodified.
The bundled `LICENSE` is the upstream **GNU General Public License v3.0 or
later** (`GPL-3.0-or-later`). The v0.2.1 bundle shipped the GPLv2 text in error;
upstream has been GPLv3 since the initial C++17 port.

Credit to **Ralf Guth** (<https://github.com/ralfguth>) for
`saturn-patcher-egui`, and to the wider **Sega Saturn preservation and
translation community** — the SegaXtreme forums and the teams whose `.ssp`
patches this tool applies. The EDC/ECC primitives upstream ports come from
Neill Corlett's ECM work, via `ecmlib`.
