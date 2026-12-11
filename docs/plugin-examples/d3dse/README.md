# d3DSe — manifest reference

A complete v3 manifest example: two `actions`, a `ui.json` sidecar with one tab
per action, and one `python` execution per action.

**This folder is a schema reference, not a buildable plugin.** It holds only
`plugin.json` and `ui.json`. The implementation — `d3dse/`, `decrypt.py`,
`encrypt.py`, `requirements.txt`, the tests — lives in
[`OpenROMs/d3DSe`](https://github.com/OpenROMs/d3DSe), which is the source of
truth for the code. Nothing here is duplicated from there on purpose, so the two
cannot drift apart unnoticed.

## Validating this example

The `entrypoint` files named in `plugin.json` (`decrypt.py`, `encrypt.py`) are
deliberately absent, so the packager's file checks do not apply. Use
`--docs-only` to validate the structure, the UI sidecar and the schema while
skipping the "file is in the staged directory" rule:

```bash
python3 scripts/orplug_manifest.py docs/plugin-examples/d3dse --docs-only \
  --schema-dir ../manifests/schemas
```

Without `--docs-only` the validator still rejects it — that is the correct
behaviour for a real staging directory, and `scripts/package_orplug.py` refuses
it for the same reason. To package d3DSe, stage a copy of the repository above
and point the packager at that.

## What the manifest shows

- Two `actions` (`decrypt`, `encrypt`) with opposite routes, so each direction
  gets its own label, description and argument list.
- `execution.kind: "python"` with a `runtime` constraint, an `entrypoint`
  relative to the bundle root, and `field` arguments bound to UI elements.
- Permissions limited to what the script needs (`fs.read:input`,
  `fs.read:plugin`, `fs.write:output`) and a wall-clock/memory limit.
- A `ui.json` sidecar with one tab per action.

The published `d3dse-1.0.0.orplug` (SHA-256 `2b0dcc81…48560`) is built from the
`OpenROMs/d3DSe` checkout, not from this folder.

Licence: GPL-3.0-or-later — see the
[upstream licence](https://github.com/OpenROMs/d3DSe/blob/main/LICENSE).
