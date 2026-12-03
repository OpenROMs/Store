### Z3DS Compress

Azahar-compatible **Z3DS** compression for Nintendo 3DS ROMs. Z3DS is the
seekable Zstandard container used by [Azahar](https://azahar-emu.org/), so a
compressed image stays playable while taking less disk space.

This is an **internal converter extension**: it adds routes to OpenROM's
conversion pipeline and does not open a separate tool window.

#### Supported conversions

| Input | Output | Notes |
| --- | --- | --- |
| `.3ds.cci` | `.zcci` | 3DS CCI / NCSD image |
| `.zcci` | `.3ds.cci` | Restores the original CCI |
| `.cia` | `.zcia` | 3DS CIA package |
| `.zcia` | `.cia` | Restores the original CIA |
| `.cxi` | `.zcxi` | 3DS CXI / NCCH executable |
| `.zcxi` | `.cxi` | Restores the original CXI |
| `.3dsx` | `.z3dsx` | 3DS homebrew executable |
| `.z3dsx` | `.3dsx` | Restores the original 3DSX |

> **Why `.3ds.cci`?** OpenROM core already reserves the plain `.cci`
> extension for **Xbox 360 CCI**. Naming a 3DS CCI dump `game.3ds.cci` keeps
> the Nintendo 3DS badge and route separate from Xbox 360. The bundled CLI
> itself also accepts a plain `.cci` when run directly.

Compression and decompression are **lossless**: compressing then decompressing
a file restores the original byte-for-byte. Upstream has verified round-trips
for CCI, CIA, and 3DSX; only CCI has been confirmed to load in Azahar, so treat
compressed CIA and 3DSX as experimental.

#### Usage in OpenROM

1. Add a 3DS image to the converter.
2. Pick a Z3DS target (`.zcci`, `.zcia`, `.zcxi`, or `.z3dsx`), or pick the
   original format to decompress a Z3DS file.
3. Convert. The plugin selects the correct binary for Windows, Linux, or macOS
   and verifies its SHA-256 before running.

#### Standalone CLI

The same binary can be used outside OpenROM. The mode is detected from the
input: a file beginning with the `Z3DS` magic is decompressed, everything else
is compressed.

```bash
z3ds_compressor game.cci                 # compress   -> game.zcci
z3ds_compressor game.zcci                # decompress -> game.cci
z3ds_compressor game.cia game.zcia       # explicit output
z3ds_compressor -d game.zcci game.cci    # force decompression
z3ds_compressor --frame-size 33554432 game.cci
```

`-c` / `--compress` and `-d` / `--decompress` override auto-detection.
`--frame-size` sets the Zstandard frame size in bytes; the default is chosen
automatically.

#### Supported platforms

| Platform | Architecture |
| --- | --- |
| Windows | x86_64 |
| Linux | x86_64, arm64 |
| macOS | Apple Silicon (arm64), Intel (x86_64) |

#### Credits

Based on [energeticokay/z3ds_compress](https://github.com/energeticokay/z3ds_compress),
the original Z3DS compression tool for Azahar. This is an OpenROM community
repackage; the bundled executables are built from the OpenROMs fork at
[OpenROMs/z3ds-compress](https://github.com/OpenROMs/z3ds-compress) and linked
against a static Zstandard build. Licensed under the GNU General Public
License v2.0 (GPL-2.0).
