# d3DSe — manifest reference

A complete v3 manifest example: nine `actions` on one entrypoint, a `ui.json`
sidecar with one tab per action, and one `python` execution per action.

**This folder is a schema reference, not a buildable plugin.** It holds only
`plugin.json` and `ui.json`. The implementation — `d3dse/`, `d3dse.py`,
`decrypt.py`, `encrypt.py`, `requirements.txt`, the tests — lives in
[`OpenROMs/d3DSe`](https://github.com/OpenROMs/d3DSe), which is the source of
truth for the code. Nothing here is duplicated from there on purpose, so the two
cannot drift apart unnoticed.

## Validating this example

The `entrypoint` file named in `plugin.json` (`d3dse.py`) is deliberately
absent, so the packager's file checks do not apply. Use `--docs-only` to
validate the structure, the UI sidecar and the schema while skipping the "file
is in the staged directory" rule:

```bash
python3 scripts/orplug_manifest.py docs/plugin-examples/d3dse --docs-only \
  --schema-dir ../manifests/schemas
```

Without `--docs-only` the validator still rejects it — that is the correct
behaviour for a real staging directory, and `scripts/package_orplug.py` refuses
it for the same reason. To package d3DSe, stage a copy of the repository above
and point the packager at that.

## What the manifest shows

- **One entrypoint, many actions.** Every action runs `d3dse.py` with its
  subcommand as the first literal argument (`decrypt`, `cia-to-cci`, `trim`, …),
  so the bundle ships the real CLI rather than a wrapper per action.
- **Nine actions**: `decrypt`, `encrypt`, `cia_to_cci`, `cci_to_cia`, `trim`,
  `bundle_azahar`, `extract`, `rebuild`, `info`. Six carry routes; the three
  tool actions (`extract`, `rebuild`, `info`) have none, because they do not
  convert a ROM from one format to another.
- **`execution.kind: "python"`** with a runtime constraint, a relative
  entrypoint, and `field` arguments bound to UI element ids.
- **Optional pickers.** `bundle_azahar` takes an optional update and an optional
  DLC; a picker the user leaves blank arrives as one empty argument, which the
  CLI drops instead of failing.
- **Permissions** limited to what the scripts need (`fs.read:input`,
  `fs.read:plugin`, `fs.write:output`) and a wall-clock/memory limit.
- **A `ui.json` sidecar** with one tab per action, each section ending in a
  `button` that names the action it runs.

The published `d3dse-2.0.0.orplug` (SHA-256 `7dae066a…ac4cc5`) is built from the
`OpenROMs/d3DSe` checkout at tag `v2.0.0`, not from this folder.

Licence: GPL-3.0-or-later — see the
[upstream licence](https://github.com/OpenROMs/d3DSe/blob/main/LICENSE).
