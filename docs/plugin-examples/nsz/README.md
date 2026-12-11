# NSZ

Compress Nintendo Switch dumps to NSZ/XCZ, decompress them back, and verify them
against their hashes. This is [nicoboss/nsz](https://github.com/nicoboss/nsz)
5.0.0, MIT licensed, packaged for OpenROM.

## No keys are included

NSZ ships **zero** key material. It needs `prod.keys` (or `keys.txt`) to read
NCA headers, and it reads yours:

1. the file you pick in the dialog, passed through `--keys`;
2. otherwise `~/.switch/prod.keys`, then `~/.switch/keys.txt`;
3. otherwise `~/.config/nsz/prod.keys`, `~/.config/nsz/keys.txt`;
4. otherwise `prod.keys` / `keys.txt` next to the executable.

Leaving the picker empty is the normal case if you already keep keys in
`~/.switch`. A run that cannot find keys stops with
`Could not load keys file.` and writes nothing.

## Actions

| Action | Routes | Command |
| --- | --- | --- |
| Compress | NSP → NSZ, XCI → XCZ | `nsz -C <file> -l <level> --solid\|--block -o <dir> --keys <keys>` |
| Decompress | NSZ → NSP, XCZ → XCI | `nsz -D <file> -o <dir> --keys <keys>` |
| Verify | — | `nsz -V <file> --keys <keys>` |

**Compression level** is `-l`, from 15 (fast) through 18 (the NSZ default) to 22
(maximum). Higher levels take longer and need more memory; 22 on a large game
can take hours.

**Container mode** is a dropdown rather than a checkbox because the flag itself
is the value:

- `--solid` — smallest output, but the archive cannot be mounted; it must be
  installed or decompressed before play. This is the NSZ default.
- `--block` — slightly larger, but mountable with random read access.

## Why binaries instead of the Python source

`nsz.py` needs `pycryptodome` and `zstandard`, both compiled extensions, plus
`enlighten`. Shipping the Python source would mean building or fetching wheels
for every platform and Python ABI at run time, which a plugin cannot do offline
and reliably. Upstream already publishes self-contained CLI builds for each
platform, so this bundle ships those instead — the same code, the same flags,
no build step on the user's machine.

## Platforms

| Platform | Bundled |
| --- | --- |
| Windows x86_64 | yes |
| Windows arm64 | yes |
| Linux x86_64 | yes |
| Linux arm64 | yes |
| macOS arm64 | yes |
| macOS x86_64 | **no** — upstream 5.0.0 publishes no Intel macOS build |

Each binary's SHA-256 is pinned in `plugin.json`, and Core verifies it again
before every run.

## Rebuilding the bundle

The binaries are upstream assets, so they are fetched rather than committed:

```bash
# from this directory: downloads the five builds, verifies each digest
./fetch_binaries.sh

# from the repository root
python3 scripts/package_orplug.py docs/plugin-examples/nsz dist/nsz-5.0.0.orplug
```

The fetched binaries land in `bin/`, which is ignored by git — they are never
committed.

`fetch_binaries.sh` checks every file against the digest pinned in
`plugin.json`, so a truncated or swapped download never reaches the archive.

The packaged result is byte-identical to the published `nsz-5.0.0.orplug`
(SHA-256 `47548b10…8da1e112`) once the licence text is dropped back in as
`LICENSE.md` — this example ships the manifest, the UI and the fetch script
only.

## Licence

MIT — Copyright (c) 2019 Nico Bosshard and Blake Warner. The full text is in the
[upstream licence](https://github.com/nicoboss/nsz/blob/master/LICENSE.md).
Source: <https://github.com/nicoboss/nsz>
