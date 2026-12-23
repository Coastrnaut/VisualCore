#!/usr/bin/env python3
"""Round 4 renderer requirement table (feature R04-F02, task T-R04F02-003; specs/r04-f02-gl-es-angle-compatibility-
and-rende, contracts/audit.md "Table generator", data-model.md "Requirement table").

The table docs/architecture/renderer-requirements-round4.json (schema 1, the Round 3 shape) lists, per Round 4 family,
the GPU features its games need and the minimum each must be offered. It is generated from
docs/catalog/experience-catalog.json (fields "id", "code", "family", "design") by the rules of the clarification of
2026-12-23 (spec.md, Clarifications):

  every family        depthTarget 1, additiveBlend 1, fragmentHighp 23, textureSize 2048 (all its games)
  glow games          halfFloatTarget 1, drawBuffers 2 (games whose design text names "glow", "emiss" or "bloom";
                      only for families that have such a game)
  clarified lists     stencilBits 8 (R04-G10, G11, G12, G14, G17), instancedDraw 1 (the seven Crystal solids games
                      and R04-G23), depthTexture 1 (R04-G07)

Each clarified code must be a Round 4 catalog game whose design text contains the feature's word ("stencil",
"instanc", "shadow map"); otherwise the clarification no longer matches the catalog and the tool refuses to run.
Families appear in catalog order of first appearance; games are sorted by id; "fallback" is always null.

CLI: python3 scripts/renderer_requirements_round4.py [--write | --check] [--root DIR]
  --write  writes the table and prints "WROTE <path>: <n> entries"
  --check  (default) regenerates and compares byte for byte:
           exit 0 "PASS: renderer requirements round 4, <n> entries"
           exit 1 "DIFF <description>" naming the first differing entry (family, feature) or a missing file
  exit 2   an unreadable catalog or a failed cross-check of a clarified list ("ERROR <problem>" on stderr)

Standard library only.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = Path("docs/catalog/experience-catalog.json")
TABLE = Path("docs/architecture/renderer-requirements-round4.json")
SCHEMA = 1
ROUND = 4
PREFIX = "r04-"
SOURCE = "docs/catalog/experience-catalog.json (family, design); feature R04-F02"
GLOW_WORDS = ("glow", "emiss", "bloom")

# (feature, minimum, reason) for the entries every family gets, in table order.
BASE = (
    ("depthTarget", 1, "3D geometry (ribbons, surfaces, solids) is depth-tested"),
    ("additiveBlend", 1, "light, interference and highlights are added to the scene"),
    ("fragmentHighp", 23, "phase, wave and colour arithmetic needs 32-bit float precision in fragment shaders"),
    ("textureSize", 2048, "full-screen targets and lookup textures up to 2048 pixels"),
)
# (feature, minimum, reason) for the games whose design names glow, emission or bloom.
GLOW = (
    ("halfFloatTarget", 1, "emission and interference accumulate above 1.0 before tone mapping"),
    ("drawBuffers", 2, "the emissive pass writes colour and emission in one draw"),
)
# (feature, minimum, design word, reason) for the clarified game lists, in table order.
CLARIFIED_FEATURES = (
    ("stencilBits", 8, "stencil", "shadow volumes and light masks are counted in the stencil buffer"),
    ("instancedDraw", 1, "instanc", "repeated lattice cells, facets and line meshes are drawn in one instanced call"),
    ("depthTexture", 1, "shadow map", "the shadow map is a depth texture sampled by the lit pass"),
)
# The clarified catalog codes per feature (spec.md, Clarifications, session 2026-12-23).
CLARIFIED = {
    "stencilBits": ("R04-G10", "R04-G11", "R04-G12", "R04-G14", "R04-G17"),
    "instancedDraw": ("R04-G01", "R04-G02", "R04-G03", "R04-G04", "R04-G19", "R04-G20", "R04-G25", "R04-G23"),
    "depthTexture": ("R04-G07",),
}


class CatalogError(ValueError):
    """The catalog cannot be read, or a clarified list no longer matches it (exit 2)."""


def design_text(value: object) -> str:
    """Every string of a design value (nested lists and objects included), joined by spaces and lower-cased."""
    if isinstance(value, str):
        return value.lower()
    if isinstance(value, dict):
        return " ".join(design_text(item) for item in value.values())
    if isinstance(value, (list, tuple)):
        return " ".join(design_text(item) for item in value)
    return "" if value is None else str(value).lower()


def load_catalog(path: Path) -> list[dict]:
    """The catalog's experiences; raises CatalogError when the file or an experience's fields are unreadable."""
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise CatalogError(f"unreadable catalog {path}: {error}") from error
    experiences = data.get("experiences") if isinstance(data, dict) else None
    if not isinstance(experiences, list):
        raise CatalogError(f"catalog {path} has no \"experiences\" list")
    for index, item in enumerate(experiences):
        if not isinstance(item, dict) or not all(isinstance(item.get(key), str) for key in ("id", "code", "family")):
            raise CatalogError(f"catalog experience {index} lacks a string id, code or family")
    return experiences


def build(experiences: list[dict], clarified: dict | None = None) -> dict:
    """The requirement table for the Round 4 games of `experiences`; raises CatalogError on a failed cross-check."""
    clarified = CLARIFIED if clarified is None else clarified
    games = [item for item in experiences if item["id"].startswith(PREFIX)]
    if not games:
        raise CatalogError("the catalog has no Round 4 game")
    texts = {item["id"]: design_text(item.get("design")) for item in games}
    by_code = {item["code"]: item for item in games}
    families: list[str] = []
    for item in games:
        if item["family"] not in families:
            families.append(item["family"])

    clarified_ids: dict[str, set[str]] = {}
    for feature, _minimum, word, _reason in CLARIFIED_FEATURES:
        ids = set()
        for code in clarified.get(feature, ()):
            item = by_code.get(code)
            if item is None:
                raise CatalogError(f"clarified {feature} game {code} is not a Round 4 catalog game")
            if word not in texts[item["id"]]:
                raise CatalogError(f"clarified {feature} game {code} has no \"{word}\" in its design")
            ids.add(item["id"])
        clarified_ids[feature] = ids

    entries = []

    def add(family: str, feature: str, minimum: int, ids: list[str], reason: str) -> None:
        entries.append({"family": family, "feature": feature, "minimum": minimum, "games": sorted(ids),
                        "reason": reason, "fallback": None})

    for family in families:
        members = [item["id"] for item in games if item["family"] == family]
        for feature, minimum, reason in BASE:
            add(family, feature, minimum, members, reason)
        glowing = [gid for gid in members if any(word in texts[gid] for word in GLOW_WORDS)]
        if glowing:
            for feature, minimum, reason in GLOW:
                add(family, feature, minimum, glowing, reason)
        for feature, minimum, _word, reason in CLARIFIED_FEATURES:
            chosen = [gid for gid in members if gid in clarified_ids[feature]]
            if chosen:
                add(family, feature, minimum, chosen, reason)
    return {"schema": SCHEMA, "round": ROUND, "source": SOURCE, "families": families, "entries": entries}


def render(table: dict) -> str:
    """The table as the Round 3 file is formatted: two-space indentation, one value per line, final newline."""
    return json.dumps(table, indent=2, ensure_ascii=False) + "\n"


def first_difference(recorded: object, generated: dict) -> str:
    """A description of the first difference between a recorded table and the generated one."""
    if not isinstance(recorded, dict):
        return "table is not a JSON object"
    for key in ("schema", "round", "source", "families"):
        if recorded.get(key) != generated[key]:
            return f"{key}: recorded {json.dumps(recorded.get(key))}, generated {json.dumps(generated[key])}"
    old = recorded.get("entries") if isinstance(recorded.get("entries"), list) else []
    new = generated["entries"]
    for index in range(max(len(old), len(new))):
        if index >= len(old):
            return f"entry ({new[index]['family']}, {new[index]['feature']}): missing from the recorded table"
        entry = old[index] if isinstance(old[index], dict) else {}
        if index >= len(new):
            return f"entry ({entry.get('family')}, {entry.get('feature')}): not generated"
        want = new[index]
        if entry == want:
            continue
        name = f"({want['family']}, {want['feature']})"
        for key in ("family", "feature", "minimum", "games", "reason", "fallback"):
            if entry.get(key) != want[key]:
                return (f"entry {name} {key}: recorded {json.dumps(entry.get(key), ensure_ascii=False)}, "
                        f"generated {json.dumps(want[key], ensure_ascii=False)}")
        return f"entry {name}: unexpected keys {sorted(set(entry) - set(want))}"
    return "formatting differs from the generated text"


def check(root: Path) -> int:
    """Regenerates the table under `root` and compares it with the written file; the exit code."""
    root = Path(root)
    generated = build(load_catalog(root / CATALOG))
    path = root / TABLE
    try:
        text = path.read_text(encoding="utf-8")
    except OSError:
        print(f"DIFF missing {TABLE.as_posix()}")
        return 1
    count = len(generated["entries"])
    if text == render(generated):
        print(f"PASS: renderer requirements round 4, {count} entries")
        return 0
    try:
        recorded = json.loads(text)
    except ValueError:
        print(f"DIFF unreadable {TABLE.as_posix()}")
        return 1
    print(f"DIFF {first_difference(recorded, generated)}")
    return 1


def write(root: Path) -> int:
    """Writes the generated table under `root`; the exit code."""
    root = Path(root)
    table = build(load_catalog(root / CATALOG))
    path = root / TABLE
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(render(table), encoding="utf-8", newline="\n")
    print(f"WROTE {TABLE.as_posix()}: {len(table['entries'])} entries")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Generate or check the Round 4 renderer requirement table.")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--write", action="store_true", help="write docs/architecture/renderer-requirements-round4.json")
    mode.add_argument("--check", action="store_true", help="compare the written table with the catalog (default)")
    parser.add_argument("--root", type=Path, default=ROOT, help="repository root (default: this repository)")
    args = parser.parse_args(argv)
    try:
        return write(args.root) if args.write else check(args.root)
    except CatalogError as error:
        print(f"ERROR {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
