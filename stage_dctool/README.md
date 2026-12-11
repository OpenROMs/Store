# Dreamcast Toolkit

A local-only Dreamcast disc toolkit for OpenROM:

- **IP.BIN editor** — decode or rewrite the 2048-byte boot sector, including
  region and VGA flags.
- **GDI inspector** — list tracks, LBAs, sector sizes, and file sizes, or extract
  the boot sector from the high-density data track.
- **DCP builder/applier** — build and apply Universal Dreamcast Patcher (UDP)
  v2.1.7 `.dcp` patches. Changed files use xdelta3 deltas; new files and
  `bootsector/IP.BIN` are stored whole.

Everything runs on your machine. No disc image, IP.BIN, or patch is uploaded.

## Platforms

The bundle contains `dctool` and `xdelta3` for:

| Platform | `dctool` | `xdelta3` |
| --- | --- | --- |
| Windows x86_64 | yes | yes |
| Linux x86_64 | yes | yes |
| Linux arm64 | yes | yes |
| macOS x86_64 | yes | yes |
| macOS arm64 | yes | yes |

Windows arm64 is not covered because upstream `dctool` 1.0.0 has no Windows
arm64 release. Core reports the plugin as unsupported there instead of running
an emulated binary.

Each `dctool` digest is pinned in `plugin.json` and verified before every run.
`xdelta3-sha256.json` records the helper digests for reviewers; `dctool` finds
`xdelta3` beside its own executable.

## DCP compatibility

`.dcp` files use the UDP v2.1.7 ZIP layout:

- `bootsector/IP.BIN` — replacement boot sector;
- ordinary relative paths — whole replacement files;
- `xdelta/<path>.xdelta` — xdelta3 deltas against the source disc.

The same layout is produced and applied by `M5Devs/OpenROM` and by the
standalone `OpenROMs/dctool` CLI. Applying a patch that contains xdelta entries
without a working `xdelta3` is a hard error, not a partial patch.

## Credits

`dctool` is a port of the Dreamcast modules from
[`M5Devs/OpenROM`](https://github.com/M5Devs/OpenROM), GPL-3.0-or-later. The
standalone source, tests, and release binaries live at
[`OpenROMs/dctool`](https://github.com/OpenROMs/dctool).

`xdelta3` is [jmacd/xdelta](https://github.com/jmacd/xdelta), Apache-2.0. The
binary is taken from the OpenROMs binary mirror.

See `LICENSE` (dctool, GPL-3.0-or-later) and `LICENSE.xdelta3` (Apache-2.0).
