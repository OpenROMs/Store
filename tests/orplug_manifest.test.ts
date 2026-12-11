import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync, mkdtempSync, mkdirSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const SCRIPT = new URL('../scripts/orplug_manifest.py', import.meta.url).pathname;
const STAGE = new URL('../stage_d3dse', import.meta.url).pathname;

function check(stage: string): { code: number; out: string; err: string } {
  try {
    const out = execFileSync('python3', [SCRIPT, stage], { stdio: 'pipe' }).toString();
    return { code: 0, out, err: '' };
  } catch (error) {
    const failure = error as { status?: number; stdout?: Buffer; stderr?: Buffer };
    return {
      code: failure.status ?? 1,
      out: failure.stdout?.toString() ?? '',
      err: failure.stderr?.toString() ?? '',
    };
  }
}

/** A v3 stage dir with one action, one tab and whatever the test needs. */
function makeStage(manifest: Record<string, unknown>, ui?: Record<string, unknown>): string {
  const dir = mkdtempSync(join(tmpdir(), 'orplug-v3-'));
  writeFileSync(join(dir, 'plugin.json'), JSON.stringify(manifest));
  writeFileSync(join(dir, 'run.py'), 'print("hi")\n');
  if (ui) writeFileSync(join(dir, 'ui.json'), JSON.stringify(ui));
  mkdirSync(join(dir, 'bin'), { recursive: true });
  return dir;
}

function baseManifest(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    schemaVersion: 3,
    id: 'demo',
    name: 'Demo',
    version: '1.0.0',
    publisher: { id: 'm5dev', name: 'M5 Dev' },
    actions: [
      {
        id: 'run',
        label: 'Run',
        execution: {
          kind: 'python',
          runtime: { name: 'python', version: '>=3.10' },
          entrypoint: 'run.py',
          args: [{ kind: 'field', field: 'rom' }],
        },
      },
    ],
    ui: 'ui.json',
    ...overrides,
  };
}

const uiWith = (elements: unknown[], action = 'run'): Record<string, unknown> => ({
  title: 'Demo',
  tabs: [{ id: 'main', label: 'Main', sections: [{ elements }] }],
  ...(action ? {} : {}),
});

test('the shipped d3dse stage validates', () => {
  const result = check(STAGE);
  assert.equal(result.code, 0, result.err);
  assert.match(result.out, /actions: decrypt, encrypt/);
  assert.match(result.out, /manifest: ok/);
});

test('a v3 manifest whose field no element declares is refused', () => {
  const stage = makeStage(
    baseManifest(),
    uiWith([{ type: 'filePicker', id: 'other', label: 'Other' }]),
  );
  try {
    const result = check(stage);
    assert.equal(result.code, 1);
    assert.match(result.err, /no UI element declares/);
  } finally {
    rmSync(stage, { recursive: true, force: true });
  }
});

test('a button that names an undeclared action is refused', () => {
  const stage = makeStage(
    baseManifest(),
    uiWith([
      { type: 'filePicker', id: 'rom', label: 'ROM' },
      { type: 'button', id: 'go', label: 'Go', action: 'missing' },
    ]),
  );
  try {
    const result = check(stage);
    assert.equal(result.code, 1);
    assert.match(result.err, /runs action 'missing'/);
  } finally {
    rmSync(stage, { recursive: true, force: true });
  }
});

test('a python action without a runtime is refused', () => {
  const stage = makeStage(
    baseManifest({
      actions: [
        {
          id: 'run',
          execution: { kind: 'python', entrypoint: 'run.py', args: [{ kind: 'input' }] },
        },
      ],
    }),
    uiWith([{ type: 'filePicker', id: 'rom', label: 'ROM' }]),
  );
  try {
    const result = check(stage);
    assert.equal(result.code, 1);
    assert.match(result.err, /runtime\.name must be one of/);
  } finally {
    rmSync(stage, { recursive: true, force: true });
  }
});

test('a missing entrypoint file is refused', () => {
  const stage = makeStage(
    baseManifest({
      actions: [
        {
          id: 'run',
          execution: {
            kind: 'python',
            runtime: { name: 'python' },
            entrypoint: 'nope.py',
            args: [{ kind: 'field', field: 'rom' }],
          },
        },
      ],
    }),
    uiWith([{ type: 'filePicker', id: 'rom', label: 'ROM' }]),
  );
  try {
    const result = check(stage);
    assert.equal(result.code, 1);
    assert.match(result.err, /nope\.py' is not in the staged files/);
  } finally {
    rmSync(stage, { recursive: true, force: true });
  }
});

test('an unknown key at the root is refused, like the schema refuses it', () => {
  const stage = makeStage(
    baseManifest({ license: 'MIT' }),
    uiWith([{ type: 'filePicker', id: 'rom', label: 'ROM' }]),
  );
  try {
    const result = check(stage);
    assert.equal(result.code, 1);
    assert.match(result.err, /plugin\.json has unknown key\(s\): license/);
  } finally {
    rmSync(stage, { recursive: true, force: true });
  }
});

test('an unknown key inside an action is refused', () => {
  const manifest = baseManifest();
  (manifest.actions as Record<string, unknown>[])[0].timeout = 10;
  const stage = makeStage(manifest, uiWith([{ type: 'filePicker', id: 'rom', label: 'ROM' }]));
  try {
    const result = check(stage);
    assert.equal(result.code, 1);
    assert.match(result.err, /actions\[0\] has unknown key\(s\): timeout/);
  } finally {
    rmSync(stage, { recursive: true, force: true });
  }
});

test('the shipped nsz stage validates once its binaries are fetched', (t) => {
  // The 53 MB of upstream binaries are fetched by stage_nsz/fetch_binaries.sh,
  // not committed, so this check only runs where they are present.
  const stage = new URL('../stage_nsz', import.meta.url).pathname;
  if (!existsSync(`${stage}/bin/linux/x86_64/nsz`)) {
    t.skip('stage_nsz/bin is absent; run stage_nsz/fetch_binaries.sh first');
    return;
  }
  const result = check(stage);
  assert.equal(result.code, 0, result.err);
  assert.match(result.out, /actions: compress, decompress, verify/);
});

test('the shipped dctool stage validates once its binaries are fetched', (t) => {
  // dctool and xdelta3 are fetched by stage_dctool/fetch_binaries.sh, not
  // committed, so this check only runs where they are present.
  const stage = new URL('../stage_dctool', import.meta.url).pathname;
  if (!existsSync(`${stage}/bin/linux/x86_64/dctool`)) {
    t.skip('stage_dctool/bin is absent; run stage_dctool/fetch_binaries.sh first');
    return;
  }
  const result = check(stage);
  assert.equal(result.code, 0, result.err);
  assert.match(
    result.out,
    /actions: dcp_apply, dcp_build, gdi_extract_ipbin, gdi_info, ipbin_read, ipbin_write/,
  );
});

test('the d3dse manifest and UI match the canonical schema when it is available', () => {
  const schemaDir = new URL('../../manifests/schemas', import.meta.url).pathname;
  const result = check(STAGE);
  assert.equal(result.code, 0, result.err);
  // The schema check only runs when jsonschema is installed and the schema is
  // present; CI without those still exercises the structural rules above.
  try {
    const out = execFileSync('python3', [SCRIPT, STAGE, '--schema-dir', schemaDir], {
      stdio: 'pipe',
    }).toString();
    assert.match(out, /orplug\.v3\.schema\.json/);
  } catch (error) {
    const err = String((error as { stderr?: Buffer }).stderr ?? '');
    assert.match(err, /jsonschema not installed|schema directory/);
  }
});
