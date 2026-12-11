#!/usr/bin/env python3
"""Check a staged plugin directory before it is packaged.

The canonical schema lives in `OpenROMs/manifests`
(`schemas/orplug.v3.schema.json`). This module re-implements the rules the store
relies on so packaging fails early and offline, and — when `jsonschema` and a
schema directory are available — also runs the real schema so the two can never
drift silently.

Usage:
    python3 scripts/orplug_manifest.py <stage_dir> [--schema-dir DIR]
                                       [--require-binaries] [--docs-only]

`--docs-only` validates a reference-only example — the manifest and UI sidecar
are committed, the implementation is hosted in its own repository — so script
entrypoints and native executables need not be present. It still checks the
structure, the UI wiring and the canonical schema. Packaging never uses it:
`package_orplug.py` runs the strict check, because a bundle whose entrypoint is
missing would install and then fail at run time.
"""

from __future__ import annotations

import json
import os
import re
import sys
from typing import Any

SCHEMA_VERSION_DEFAULT = 1
SUPPORTED_VERSIONS = (1, 2, 3)

PLUGIN_ID = re.compile(r"^[a-z0-9_-]+$")
ACTION_ID = re.compile(r"^[a-z][a-z0-9_-]*$")
ELEMENT_ID = re.compile(r"^[a-z][a-z0-9_]*$")
SEMVER = re.compile(r"^\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?(\+[0-9A-Za-z.-]+)?$")

EXECUTION_KINDS = ("process", "python", "javascript", "wasm")
ARG_KINDS = (
    "executable",
    "literal",
    "input",
    "output",
    "outputDir",
    "cue",
    "inputName",
    "outputName",
    "field",
    "fieldList",
)
ELEMENT_TYPES = (
    "filePicker",
    "folderPicker",
    "dropdown",
    "checkbox",
    "textField",
    "button",
    "note",
)
PERMISSIONS = (
    "fs.read:input",
    "fs.read:plugin",
    "fs.write:output",
    "fs.write:plugin",
    "net:download",
    "process:spawn",
)
SCRIPT_ENTRYPOINTS = {"python": ".py", "javascript": (".js", ".mjs", ".cjs")}
SCRIPT_RUNTIMES = {"python": ("python",), "javascript": ("node", "quickjs")}

# `additionalProperties: false` in the schema means an unknown key is a hard
# error there, and it is the easiest mistake to make (a `license` or `homepage`
# copied in from another manifest format). Mirror the v3 key sets here so the
# offline check catches it too.
PUBLISHER_KEYS = frozenset({"id", "name", "verified"})
V3_ROOT_KEYS = frozenset(
    {
        "$schema",
        "$comment",
        "schemaVersion",
        "id",
        "name",
        "version",
        "minCoreVersion",
        "description",
        "publisher",
        "category",
        "routes",
        "extensions",
        "execution",
        "actions",
        "ui",
    }
)
ACTION_KEYS = frozenset({"id", "label", "description", "routes", "execution"})
EXECUTION_KEYS = frozenset(
    {
        "kind",
        "environments",
        "runtime",
        "entrypoint",
        "module",
        "imports",
        "args",
        "permissions",
        "limits",
        "successExitCodes",
        "timeoutSeconds",
    }
)
UI_KEYS = frozenset({"$schema", "$comment", "title", "description", "tabs"})
TAB_KEYS = frozenset({"id", "label", "description", "sections"})
SECTION_KEYS = frozenset({"title", "description", "elements"})
ELEMENT_KEYS = frozenset(
    {
        "type",
        "id",
        "label",
        "description",
        "options",
        "default",
        "required",
        "extensions",
        "multiple",
        "mode",
        "action",
        "primary",
        "text",
    }
)


def _check_keys(node: Any, allowed: frozenset[str], where: str) -> None:
    if not isinstance(node, dict):
        return
    unknown = sorted(set(node) - allowed)
    if unknown:
        raise ManifestError(f"{where} has unknown key(s): {', '.join(unknown)}")


class ManifestError(Exception):
    """A staged manifest the store refuses to publish."""


def load_manifest(stage_dir: str) -> dict[str, Any]:
    path = os.path.join(stage_dir, "plugin.json")
    if not os.path.isfile(path):
        raise ManifestError(f"{stage_dir} has no plugin.json")
    try:
        with open(path, encoding="utf-8") as fh:
            manifest = json.load(fh)
    except json.JSONDecodeError as exc:
        raise ManifestError(f"plugin.json is not valid JSON: {exc}") from exc
    if not isinstance(manifest, dict):
        raise ManifestError("plugin.json must hold an object")
    return manifest


def schema_version(manifest: dict[str, Any]) -> int:
    version = manifest.get("schemaVersion", SCHEMA_VERSION_DEFAULT)
    if version not in SUPPORTED_VERSIONS:
        raise ManifestError(
            f"schemaVersion {version!r} is not supported (expected one of {SUPPORTED_VERSIONS})"
        )
    return int(version)


def validate(
    stage_dir: str,
    schema_dir: str | None = None,
    *,
    require_binaries: bool = False,
    docs_only: bool = False,
) -> list[str]:
    """Validate the staged plugin. Returns human-readable notes, raises on error.

    Scripts, the UI sidecar and other source files must be staged. Native
    binaries are only checked when ``require_binaries`` is set, because the
    release assets are downloaded into ``bin/`` just before packaging.

    ``docs_only`` relaxes the file-presence rule for a reference-only example:
    the manifest still has to be structurally and schema-correct, but its
    entrypoints and executables live in the plugin's own repository.
    """
    manifest = load_manifest(stage_dir)
    version = schema_version(manifest)
    notes: list[str] = []

    _check_common(manifest)
    require_files = not docs_only
    if version == 3:
        notes.extend(_check_v3(manifest, stage_dir, require_binaries, require_files))
    else:
        notes.extend(_check_legacy(manifest, stage_dir, version, require_binaries, require_files))

    if schema_dir:
        notes.extend(_check_against_schema(manifest, stage_dir, version, schema_dir))
    return notes


# -- shared rules ---------------------------------------------------------


def _check_common(manifest: dict[str, Any]) -> None:
    for field in ("id", "name", "version"):
        if not isinstance(manifest.get(field), str) or not manifest[field]:
            raise ManifestError(f"plugin.json is missing {field!r}")
    if not PLUGIN_ID.match(manifest["id"]):
        raise ManifestError(f"id {manifest['id']!r} must match {PLUGIN_ID.pattern}")
    if not SEMVER.match(manifest["version"]):
        raise ManifestError(f"version {manifest['version']!r} is not semver")
    publisher = manifest.get("publisher")
    if publisher is not None:
        if not isinstance(publisher, dict) or not publisher.get("id") or not publisher.get("name"):
            raise ManifestError("publisher needs an id and a name")
        _check_keys(publisher, PUBLISHER_KEYS, "publisher")


def _check_relative(path: str, what: str, stage_dir: str, *, required: bool = True) -> None:
    if os.path.isabs(path) or path.startswith(("/", "\\")) or ".." in path.split("/"):
        raise ManifestError(f"{what} {path!r} must be a relative path inside the plugin")
    if required and not os.path.isfile(os.path.join(stage_dir, path)):
        raise ManifestError(f"{what} {path!r} is not in the staged files")


def _check_args(args: Any, where: str, elements: set[str], *, require_executable: bool) -> None:
    if not isinstance(args, list) or not args:
        raise ManifestError(f"{where}.args must be a non-empty array")
    for index, arg in enumerate(args):
        if not isinstance(arg, dict) or arg.get("kind") not in ARG_KINDS:
            raise ManifestError(f"{where}.args[{index}] has an unknown kind {arg!r}")
        kind = arg["kind"]
        if kind == "literal" and not arg.get("value"):
            raise ManifestError(f"{where}.args[{index}] is a literal without a value")
        if kind in ("field", "fieldList"):
            field = arg.get("field")
            if not field:
                raise ManifestError(f"{where}.args[{index}] is {kind} without a field")
            if elements and field not in elements:
                raise ManifestError(
                    f"{where}.args[{index}] reads field {field!r}, which no UI element declares"
                )
        if require_executable and index == 0 and kind != "executable":
            raise ManifestError(f"{where}.args must start with {{'kind': 'executable'}}")
        if not require_executable and kind == "executable":
            raise ManifestError(f"{where} is a script plugin and cannot use an executable arg")


def _check_execution(
    execution: Any,
    where: str,
    stage_dir: str,
    elements: set[str],
    *,
    require_binaries: bool,
    require_files: bool = True,
) -> str:
    if not isinstance(execution, dict):
        raise ManifestError(f"{where} must be an object")
    _check_keys(execution, EXECUTION_KEYS, where)
    kind = execution.get("kind")
    if kind not in EXECUTION_KINDS:
        raise ManifestError(f"{where}.kind {kind!r} is not one of {EXECUTION_KINDS}")

    if kind == "process":
        environments = execution.get("environments")
        if not isinstance(environments, dict) or not environments:
            raise ManifestError(f"{where} needs at least one environment")
        for key, entry in environments.items():
            if not isinstance(entry, dict) or not entry.get("executable"):
                raise ManifestError(f"{where}.environments.{key} has no executable")
            _check_relative(
                entry["executable"],
                f"{where}.environments.{key}.executable",
                stage_dir,
                required=require_binaries and require_files,
            )
        _check_args(execution.get("args"), where, elements, require_executable=True)
        return kind

    if kind == "wasm":
        module = execution.get("module")
        if not module or not str(module).endswith(".wasm"):
            raise ManifestError(f"{where}.module must name a .wasm file")
        _check_relative(module, f"{where}.module", stage_dir, required=require_files)
        _check_args(execution.get("args") or [], where, elements, require_executable=False)
        return kind

    runtime = execution.get("runtime") or {}
    allowed = SCRIPT_RUNTIMES[kind]
    if runtime.get("name") not in allowed:
        raise ManifestError(f"{where}.runtime.name must be one of {allowed}")
    entrypoint = execution.get("entrypoint")
    suffix = SCRIPT_ENTRYPOINTS[kind]
    if not entrypoint or not str(entrypoint).endswith(suffix):
        raise ManifestError(f"{where}.entrypoint must be a {suffix} file")
    _check_relative(entrypoint, f"{where}.entrypoint", stage_dir, required=require_files)
    _check_args(execution.get("args") or [], where, elements, require_executable=False)

    for permission in execution.get("permissions") or []:
        if permission not in PERMISSIONS:
            raise ManifestError(f"{where}.permissions has unknown entry {permission!r}")
    return kind


# -- v3 -------------------------------------------------------------------


def _check_v3(
    manifest: dict[str, Any], stage_dir: str, require_binaries: bool, require_files: bool
) -> list[str]:
    notes: list[str] = []
    _check_keys(manifest, V3_ROOT_KEYS, "plugin.json")
    elements, actions = _ui_elements_and_actions(manifest, stage_dir)

    has_execution = "execution" in manifest
    has_actions = "actions" in manifest
    if has_execution == has_actions:
        raise ManifestError("a v3 manifest needs exactly one of `execution` or `actions`")

    kinds: list[str] = []
    if has_actions:
        declared = manifest["actions"]
        if not isinstance(declared, list) or not declared:
            raise ManifestError("`actions` must be a non-empty array")
        seen: set[str] = set()
        for index, action in enumerate(declared):
            if not isinstance(action, dict) or not action.get("id"):
                raise ManifestError(f"actions[{index}] needs an id")
            _check_keys(action, ACTION_KEYS, f"actions[{index}]")
            action_id = action["id"]
            if not ACTION_ID.match(action_id):
                raise ManifestError(f"action id {action_id!r} must match {ACTION_ID.pattern}")
            if action_id in seen:
                raise ManifestError(f"duplicate action id {action_id!r}")
            seen.add(action_id)
            kinds.append(
                _check_execution(
                    action.get("execution"),
                    f"actions[{action_id}]",
                    stage_dir,
                    elements,
                    require_binaries=require_binaries,
                    require_files=require_files,
                )
            )
        actions = seen
        notes.append(f"actions: {', '.join(sorted(seen))}")
    else:
        kinds.append(
            _check_execution(
                manifest["execution"],
                "execution",
                stage_dir,
                elements,
                require_binaries=require_binaries,
                require_files=require_files,
            )
        )
        notes.append("actions: (single default execution)")

    for element in _iter_elements(manifest, stage_dir):
        if element.get("type") == "button" and element.get("action") not in actions:
            raise ManifestError(
                f"button {element.get('id')!r} runs action {element.get('action')!r}, "
                "which no action declares"
            )

    notes.append(f"runtime: {', '.join(sorted(set(kinds)))}")
    return notes


# -- v1/v2 ----------------------------------------------------------------


def _check_legacy(
    manifest: dict[str, Any],
    stage_dir: str,
    version: int,
    require_binaries: bool,
    require_files: bool,
) -> list[str]:
    notes: list[str] = []
    if version >= 2:
        execution = manifest.get("execution")
        if not isinstance(execution, dict):
            raise ManifestError("a v2 manifest needs an `execution` object")
        kind = _check_execution(
            execution,
            "execution",
            stage_dir,
            set(),
            require_binaries=require_binaries,
            require_files=require_files,
        )
        notes.append(f"runtime: {kind}")
    else:
        conversions = manifest.get("conversions")
        if not isinstance(conversions, list) or not conversions:
            raise ManifestError("a v1 manifest needs a non-empty `conversions` array")
        notes.append(f"conversions: {len(conversions)}")
    return notes


# -- UI helpers -----------------------------------------------------------


def _ui_document(manifest: dict[str, Any], stage_dir: str) -> dict[str, Any] | None:
    ui = manifest.get("ui")
    if ui is None:
        return None
    if isinstance(ui, str):
        path = os.path.join(stage_dir, ui)
        if not os.path.isfile(path):
            raise ManifestError(f"ui sidecar {ui!r} is not in the staged files")
        try:
            with open(path, encoding="utf-8") as fh:
                document = json.load(fh)
        except json.JSONDecodeError as exc:
            raise ManifestError(f"{ui} is not valid JSON: {exc}") from exc
        if not isinstance(document, dict):
            raise ManifestError(f"{ui} must hold an object")
        return document
    if not isinstance(ui, dict):
        raise ManifestError("`ui` must be an object or the path of a ui.json")
    return ui


def _iter_elements(manifest: dict[str, Any], stage_dir: str):
    document = _ui_document(manifest, stage_dir)
    if document is None:
        return
    _check_keys(document, UI_KEYS, "the UI descriptor")
    tabs = document.get("tabs")
    if not isinstance(tabs, list) or not tabs:
        raise ManifestError("the UI descriptor needs a non-empty `tabs` array")
    for tab in tabs:
        _check_keys(tab, TAB_KEYS, "a UI tab")
        for section in tab.get("sections") or []:
            _check_keys(section, SECTION_KEYS, "a UI section")
            for element in section.get("elements") or []:
                if isinstance(element, dict):
                    _check_keys(element, ELEMENT_KEYS, "a UI element")
                    yield element


def _ui_elements_and_actions(
    manifest: dict[str, Any], stage_dir: str
) -> tuple[set[str], set[str]]:
    elements: set[str] = set()
    duplicates: set[str] = set()
    for element in _iter_elements(manifest, stage_dir):
        element_type = element.get("type")
        if element_type not in ELEMENT_TYPES:
            raise ManifestError(f"UI element type {element_type!r} is not supported")
        element_id = element.get("id")
        if element_type != "note":
            if not isinstance(element_id, str) or not ELEMENT_ID.match(element_id):
                raise ManifestError(f"{element_type} needs an id matching {ELEMENT_ID.pattern}")
            if element_id in elements:
                duplicates.add(element_id)
            elements.add(element_id)
    if duplicates:
        raise ManifestError(f"duplicate UI element id(s): {', '.join(sorted(duplicates))}")
    return elements, set()


# -- optional: the canonical schema ---------------------------------------


def _check_against_schema(
    manifest: dict[str, Any], stage_dir: str, version: int, schema_dir: str
) -> list[str]:
    try:
        import jsonschema
    except ImportError:  # pragma: no cover - optional dependency
        return ["schema: jsonschema not installed, structural checks only"]

    name = f"orplug.v{version}.schema.json"
    path = os.path.join(schema_dir, name)
    if not os.path.isfile(path):
        return [f"schema: {name} not found in {schema_dir}, structural checks only"]
    with open(path, encoding="utf-8") as fh:
        schema = json.load(fh)
    validator = jsonschema.Draft202012Validator(schema)
    errors = sorted(validator.iter_errors(manifest), key=lambda e: list(e.path))
    if errors:
        first = errors[0]
        where = "/".join(str(part) for part in first.path) or "(root)"
        raise ManifestError(f"{name}: {where}: {first.message}")

    ui = manifest.get("ui")
    if isinstance(ui, str):
        with open(os.path.join(stage_dir, ui), encoding="utf-8") as fh:
            document = json.load(fh)
        subschema = schema["$defs"]["ui"]
        ui_validator = validator.evolve(schema=subschema)
        ui_errors = sorted(ui_validator.iter_errors(document), key=lambda e: list(e.path))
        if ui_errors:
            first = ui_errors[0]
            where = "/".join(str(part) for part in first.path) or "(root)"
            raise ManifestError(f"{ui} against $defs/ui: {where}: {first.message}")
        return [f"schema: {name} + $defs/ui ok"]
    return [f"schema: {name} ok"]


def main() -> None:
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    stage_dir = args[0]
    schema_dir = None
    if "--schema-dir" in args:
        schema_dir = args[args.index("--schema-dir") + 1]
    try:
        notes = validate(
            stage_dir,
            schema_dir,
            require_binaries="--require-binaries" in args,
            docs_only="--docs-only" in args,
        )
    except ManifestError as exc:
        sys.exit(f"invalid: {exc}")
    for note in notes:
        print(f"  {note}")
    print("manifest: ok")


if __name__ == "__main__":
    main()
