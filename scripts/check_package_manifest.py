#!/usr/bin/env python3
"""Package manifest of one experience (feature R03-G01-10, task T-R03G0110-016; FR-R03G0110-007, FR-R03G0110-008;
research R5, data-model "Package manifest", specs/r03-g01-10-implementation-lock-and-device-read/contracts/api.md;
second experience and per-row shader names: feature R03-G02-10, task T-R03G0210-020, FR-R03G0210-007, FR-R03G0210-008,
specs/r03-g02-10-implementation-lock-and-device-read/research.md R5; third experience: feature R03-G03-10, task
T-R03G0310-019, FR-R03G0310-007, FR-R03G0310-008, specs/r03-g03-10-implementation-lock-and-device-read/research.md R5;
fourth experience: feature R03-G04-10, task T-R03G0410-021, FR-R03G0410-007, FR-R03G0410-008,
specs/r03-g04-10-implementation-lock-and-device-read/research.md R5; fifth experience: feature R03-G05-10, task
T-R03G0510-021, FR-R03G0510-007, FR-R03G0510-008, specs/r03-g05-10-implementation-lock-and-device-read/research.md R5).

  python3 scripts/check_package_manifest.py --experience r03-g01.harmonic-helix            (check)
  python3 scripts/check_package_manifest.py --experience r03-g02.ripple-clockwork          (check)
  python3 scripts/check_package_manifest.py --experience r03-g03.prism-symphony            (check)
  python3 scripts/check_package_manifest.py --experience r03-g04.harmonic-archipelago      (check)
  python3 scripts/check_package_manifest.py --experience r03-g05.color-alchemy-spires      (check)
  python3 scripts/check_package_manifest.py --experience r03-g06.gradient-locksmith        (check)
  python3 scripts/check_package_manifest.py --experience r03-g07.bessel-fountain           (check)
  python3 scripts/check_package_manifest.py --experience r03-g01.harmonic-helix --write    (record)
  python3 scripts/check_package_manifest.py --experience r03-g01.harmonic-helix --root <fixture root>

Inputs, found from the experience id through the constant table EXPERIENCES (one row per experience; <P> is the row's
package, e.g. Packages/ExperiencesRound03/HarmonicHelix, Packages/ExperiencesRound03/RippleClockwork,
Packages/ExperiencesRound03/PrismSymphony, Packages/ExperiencesRound03/HarmonicArchipelago,
Packages/ExperiencesRound03/ColorAlchemySpires or Packages/ExperiencesRound03/GradientLocksmith):

  package     <P>, its six target folders Core, CoreTests, Scene, SceneTests, Experience, ExperienceTests (the files
              git knows there: tracked, plus untracked files that are not ignored, so that a new source file is
              reported before it is committed) and <P>/scenario-manifest.json
  curriculum  the top-level "digest" of the row's curriculum resource (64 lowercase hex):
              Core/Resources/HarmonicHelixCurriculum.json, Core/Resources/RippleClockworkCurriculum.json,
              Core/Resources/PrismSymphonyCurriculum.json, Core/Resources/HarmonicArchipelagoCurriculum.json,
              Core/Resources/ColorAlchemySpiresCurriculum.json, Core/Resources/GradientLocksmithCurriculum.json
  pins        exactly the row's `shader_names` in the Swift table `pinnedShaderDigests` of the row's golden-frame test
              (64 lowercase hex each; "RECORD" is refused):
                r03-g01.harmonic-helix    vertex, fragment-spiral, fragment-ring, fragment-matte
                                          (ExperienceTests/HarmonicHelixGoldenFrameTests.swift)
                r03-g02.ripple-clockwork  vertex, fragment-matte, fragment-sheet, fragment-path, fragment-node,
                                          fragment-ring, fragment-particle
                                          (ExperienceTests/RippleClockworkGoldenFrameTests.swift)
                r03-g03.prism-symphony    vertex, fragment-voice, fragment-prism, fragment-ring, fragment-link
                                          (ExperienceTests/PrismSymphonyGoldenFrameTests.swift)
                r03-g04.harmonic-archipelago  vertex, fragment-island, fragment-membrane, fragment-stone,
                                          fragment-storm
                                          (ExperienceTests/HarmonicArchipelagoGoldenFrameTests.swift)
                r03-g05.color-alchemy-spires  vertex, backdrop-vertex, fragment-0 … fragment-8
                                          (ExperienceTests/ColorAlchemySpiresGoldenFrameTests.swift)
                r03-g06.gradient-locksmith  vertex, backdrop-vertex, fragment-0 … fragment-11
                                          (ExperienceTests/GradientLocksmithGoldenFrameTests.swift)
                r03-g07.bessel-fountain   vertex, backdrop-vertex, bessel-fountain-<part>.frag (14, keyed by file
                                          name; R03-G07-10 research R5)
                                          (ExperienceTests/BesselFountainGoldenFrameTests.swift)
                r03-g08.phase-prism       vertex, backdrop-vertex, phase-prism-<part>.frag (18, keyed by file
                                          name, table `pins`; R03-G08-10 research R5)
                                          (ExperienceTests/PhasePrismGoldenFrameTests.swift)
                r03-g09.polar-waveglass   vertex, backdrop-vertex, polar-waveglass-<part>.frag (17, keyed by
                                          file name, table `pins`; R03-G09-10 research R5)
                                          (ExperienceTests/PolarWaveglassGoldenFrameTests.swift)
  output      docs/apps/harmonic-helix/package-manifest.json, docs/apps/ripple-clockwork/package-manifest.json,
              docs/apps/prism-symphony/package-manifest.json, docs/apps/harmonic-archipelago/package-manifest.json,
              docs/apps/color-alchemy-spires/package-manifest.json, docs/apps/gradient-locksmith/package-manifest.json,
              docs/apps/bessel-fountain/package-manifest.json, docs/apps/phase-prism/package-manifest.json,
              docs/apps/polar-waveglass/package-manifest.json

Manifest (schema 1; sorted keys, 2-space indent, LF at the end):
  {"curriculum_digest", "experience", "files": [{"path", "sha256"}] sorted by path, "schema": 1,
   "shader_pins": {name: digest}}; paths are relative to the repository root, sha256 of the file bytes.

Check (default): the stored manifest is compared with the recomputed one. Exit 1 with one line per problem:
  FAIL: changed <path>        listed, present, bytes differ
  FAIL: missing <path>        listed, gone
  FAIL: unlisted <path>       present, not listed
  FAIL: curriculum digest changed: stored <12 hex>, now <12 hex>
  FAIL: shader pin <name> changed|missing|unlisted …
  FAIL: <reason>              unreadable or malformed stored manifest, unknown experience, unreadable input
Exit 0: "PASS: package manifest <id>: <n> files, curriculum <12 hex>, <k> shader pins" (k = 4 for Harmonic Helix,
7 for Ripple Clockwork, 5 for Prism Symphony, 5 for Harmonic Archipelago).
Write (--write): records the recomputed manifest and prints "WROTE: package manifest <id>: <path> (<n> files)".

Delta (--since REV [--allow PATH ...], feature R03-G02-10, task T-R03G0210-030): compares the manifest recorded at the
git revision REV with the recomputed one, prints one "DELTA: <difference>" line per difference (the forms above), and
passes only when every difference is `changed <path>` or `unlisted <path>` (a file the adoption adds, R03-G06-10) of
an allowed path: "PASS: package manifest <id> since <REV>: <d> allowed changes, curriculum and shader pins
unchanged". Any other difference prints "FAIL: not allowed: <difference>". Used when a shared lift must leave a game's
package unchanged except for the files that adopt it.

Pure functions for tests: compute(root, experience) -> dict (ValueError naming the problem), compare(stored,
computed) -> list[str] (the problems without the "FAIL: " prefix, [] when equal), delta(recorded, computed,
allowed) -> (allowed, other), render(manifest) -> str.
Never contacts a device. Standard library only.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SCHEMA = 1
TARGETS = ("Core", "CoreTests", "Scene", "SceneTests", "Experience", "ExperienceTests")
EXPERIENCES = {
    "r03-g01.harmonic-helix": {
        "package": "Packages/ExperiencesRound03/HarmonicHelix",
        "scenario_manifest": "Packages/ExperiencesRound03/HarmonicHelix/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/HarmonicHelix/Core/Resources/HarmonicHelixCurriculum.json",
        "shader_source": "Packages/ExperiencesRound03/HarmonicHelix/ExperienceTests/"
                         "HarmonicHelixGoldenFrameTests.swift",
        "shader_table": "pinnedShaderDigests",
        "shader_names": ("vertex", "fragment-spiral", "fragment-ring", "fragment-matte"),
        "output": "docs/apps/harmonic-helix/package-manifest.json",
    },
    "r03-g02.ripple-clockwork": {
        "package": "Packages/ExperiencesRound03/RippleClockwork",
        "scenario_manifest": "Packages/ExperiencesRound03/RippleClockwork/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/RippleClockwork/Core/Resources/RippleClockworkCurriculum.json",
        "shader_source": "Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/"
                         "RippleClockworkGoldenFrameTests.swift",
        "shader_table": "pinnedShaderDigests",
        "shader_names": ("vertex", "fragment-matte", "fragment-sheet", "fragment-path", "fragment-node",
                         "fragment-ring", "fragment-particle"),
        "output": "docs/apps/ripple-clockwork/package-manifest.json",
    },
    "r03-g03.prism-symphony": {
        "package": "Packages/ExperiencesRound03/PrismSymphony",
        "scenario_manifest": "Packages/ExperiencesRound03/PrismSymphony/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/PrismSymphony/Core/Resources/PrismSymphonyCurriculum.json",
        "shader_source": "Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/"
                         "PrismSymphonyGoldenFrameTests.swift",
        "shader_table": "pinnedShaderDigests",
        "shader_names": ("vertex", "fragment-voice", "fragment-prism", "fragment-ring", "fragment-link"),
        "output": "docs/apps/prism-symphony/package-manifest.json",
    },
    "r03-g04.harmonic-archipelago": {
        "package": "Packages/ExperiencesRound03/HarmonicArchipelago",
        "scenario_manifest": "Packages/ExperiencesRound03/HarmonicArchipelago/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/HarmonicArchipelago/Core/Resources/"
                      "HarmonicArchipelagoCurriculum.json",
        "shader_source": "Packages/ExperiencesRound03/HarmonicArchipelago/ExperienceTests/"
                         "HarmonicArchipelagoGoldenFrameTests.swift",
        "shader_table": "pinnedShaderDigests",
        "shader_names": ("vertex", "fragment-island", "fragment-membrane", "fragment-stone", "fragment-storm"),
        "output": "docs/apps/harmonic-archipelago/package-manifest.json",
    },
    "r03-g05.color-alchemy-spires": {
        "package": "Packages/ExperiencesRound03/ColorAlchemySpires",
        "scenario_manifest": "Packages/ExperiencesRound03/ColorAlchemySpires/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/ColorAlchemySpires/Core/Resources/"
                      "ColorAlchemySpiresCurriculum.json",
        "shader_source": "Packages/ExperiencesRound03/ColorAlchemySpires/ExperienceTests/"
                         "ColorAlchemySpiresGoldenFrameTests.swift",
        "shader_table": "pinnedShaderDigests",
        "shader_names": ("vertex", "backdrop-vertex") + tuple(f"fragment-{n}" for n in range(9)),
        "output": "docs/apps/color-alchemy-spires/package-manifest.json",
    },
    "r03-g06.gradient-locksmith": {
        "package": "Packages/ExperiencesRound03/GradientLocksmith",
        "scenario_manifest": "Packages/ExperiencesRound03/GradientLocksmith/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/GradientLocksmith/Core/Resources/"
                      "GradientLocksmithCurriculum.json",
        "shader_source": "Packages/ExperiencesRound03/GradientLocksmith/ExperienceTests/"
                         "GradientLocksmithGoldenFrameTests.swift",
        "shader_table": "pinnedShaderDigests",
        "shader_names": ("vertex", "backdrop-vertex") + tuple(f"fragment-{n}" for n in range(12)),
        "output": "docs/apps/gradient-locksmith/package-manifest.json",
    },
    "r03-g07.bessel-fountain": {
        "package": "Packages/ExperiencesRound03/BesselFountain",
        "scenario_manifest": "Packages/ExperiencesRound03/BesselFountain/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/BesselFountain/Core/Resources/BesselFountainCurriculum.json",
        "shader_source": "Packages/ExperiencesRound03/BesselFountain/ExperienceTests/"
                         "BesselFountainGoldenFrameTests.swift",
        "shader_table": "pinnedShaderDigests",
        "shader_names": ("vertex", "backdrop-vertex") + tuple(
            f"bessel-fountain-{part}.frag" for part in (
                "rim", "emitter", "pump", "crowns", "lids", "sheet", "backdrop", "emitter-highlight",
                "crowns-highlight", "lids-highlight", "crowns-clue", "lids-clue", "crowns-highlight-clue",
                "lids-highlight-clue")),
        "output": "docs/apps/bessel-fountain/package-manifest.json",
    },
    "r03-g08.phase-prism": {
        "package": "Packages/ExperiencesRound03/PhasePrism",
        "scenario_manifest": "Packages/ExperiencesRound03/PhasePrism/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/PhasePrism/Core/Resources/PhasePrismCurriculum.json",
        "shader_source": "Packages/ExperiencesRound03/PhasePrism/ExperienceTests/PhasePrismGoldenFrameTests.swift",
        "shader_table": "pins",
        "shader_names": ("vertex", "backdrop-vertex") + tuple(
            f"phase-prism-{part}.frag" for part in (
                "frame", "cages", "chambers", "sources", "rings", "lights", "backdrop", "cages-highlight",
                "chambers-highlight", "sources-highlight", "rings-highlight", "cages-clue", "sources-clue",
                "rings-clue", "lights-clue", "cages-clue-highlight", "sources-clue-highlight",
                "rings-clue-highlight")),
        "output": "docs/apps/phase-prism/package-manifest.json",
    },
    "r03-g09.polar-waveglass": {
        "package": "Packages/ExperiencesRound03/PolarWaveglass",
        "scenario_manifest": "Packages/ExperiencesRound03/PolarWaveglass/scenario-manifest.json",
        "curriculum": "Packages/ExperiencesRound03/PolarWaveglass/Core/Resources/PolarWaveglassCurriculum.json",
        "shader_source": ("Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests/"
                          "PolarWaveglassGoldenFrameTests.swift"),
        "shader_table": "pins",
        "shader_names": ("vertex", "backdrop-vertex") + tuple(
            f"polar-waveglass-{part}.frag" for part in (
                "frame", "shards", "disk", "lenses", "gates", "rim", "backdrop", "lenses-highlight",
                "gates-highlight", "shards-highlight", "rim-highlight", "shards-clue", "gates-clue", "rim-clue",
                "shards-clue-highlight", "gates-clue-highlight", "rim-clue-highlight")),
        "output": "docs/apps/polar-waveglass/package-manifest.json",
    },
}
HEX64 = re.compile(r"^[0-9a-f]{64}$")
# The pin table: `static let pinnedShaderDigests: [String: String] = [` … the first line that is only `]`.
PIN_TABLE = r"\b{name}\s*:\s*\[\s*String\s*:\s*String\s*\]\s*=\s*\[(?P<body>.*?)^\s*\]"
# One pin entry inside the table: `"vertex": "f64c…",` (a value of 64 hex or the word RECORD, or anything else that
# is then refused by name). A name may hold a `.` (Bessel Fountain keys its pins by file name, `…-rim.frag`;
# R03-G07-10 research R5); an entry wrapped after its colon matches too, since `\s*` spans the line break.
PIN_ENTRY = re.compile(r'^\s*"(?P<name>[A-Za-z0-9.-]+)"\s*:\s*"(?P<value>[^"]*)"\s*,?\s*$', re.MULTILINE)


def sha256_file(path: Path) -> str:
    """The SHA-256 hex digest of the bytes of a file."""
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def package_files(root: Path, package: str) -> list[str]:
    """The repository-relative paths git knows under the six target folders of `package` (tracked plus untracked
    and not ignored), present on disk, sorted; ValueError when git fails."""
    targets = [f"{package}/{target}" for target in TARGETS]
    done = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", *targets],
                          cwd=root, capture_output=True, check=False)
    if done.returncode != 0:
        raise ValueError(f"git ls-files failed in {root.name}: {done.stderr.decode(errors='replace').strip()}")
    paths = {p for p in done.stdout.decode("utf-8").split("\0") if p}
    return sorted(p for p in paths if (root / p).is_file())


def curriculum_digest(root: Path, rel: str) -> str:
    """The top-level `digest` of the curriculum resource; ValueError when unreadable or not 64 lowercase hex."""
    try:
        data = json.loads((root / rel).read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise ValueError(f"curriculum {rel} unreadable: {error.__class__.__name__}") from None
    digest = data.get("digest") if isinstance(data, dict) else None
    if not isinstance(digest, str) or not HEX64.match(digest):
        raise ValueError(f"curriculum {rel}: digest is not 64 lowercase hex")
    return digest


def parse_shader_pins(text: str, table: str = "pinnedShaderDigests",
                      names: tuple[str, ...] = EXPERIENCES["r03-g01.harmonic-helix"]["shader_names"]
                      ) -> dict[str, str]:
    """The pins of the Swift dictionary literal `table` in `text`: exactly `names` (an experience row's
    `shader_names`; Harmonic Helix's four by default), each 64 lowercase hex; ValueError naming the first problem (no
    table, a missing or extra name, a RECORD or malformed value)."""
    match = re.search(PIN_TABLE.format(name=re.escape(table)), text, re.DOTALL | re.MULTILINE)
    if not match:
        raise ValueError(f"shader pin table {table} not found")
    pins: dict[str, str] = {}
    for entry in PIN_ENTRY.finditer(match.group("body")):
        name, value = entry.group("name"), entry.group("value")
        if name in pins:
            raise ValueError(f"shader pin {name} repeated")
        if value == "RECORD":
            raise ValueError(f"shader pin {name} is RECORD (not yet pinned)")
        if not HEX64.match(value):
            raise ValueError(f"shader pin {name} is not 64 lowercase hex")
        pins[name] = value
    for name in names:
        if name not in pins:
            raise ValueError(f"shader pin {name} not found in {table}")
    extra = sorted(set(pins) - set(names))
    if extra:
        raise ValueError(f"shader pin {extra[0]} not expected in {table}")
    return {name: pins[name] for name in sorted(pins)}


def compute(root: Path, experience: str) -> dict:
    """The manifest of `experience` recomputed from the tree at `root`; ValueError naming the problem (unknown
    experience, no scenario manifest, unreadable curriculum or pin table)."""
    spec = EXPERIENCES.get(experience)
    if spec is None:
        raise ValueError(f"unknown experience {experience} (known: {', '.join(sorted(EXPERIENCES))})")
    scenario = spec["scenario_manifest"]
    if not (root / scenario).is_file():
        raise ValueError(f"scenario manifest {scenario} not found")
    paths = sorted(set(package_files(root, spec["package"])) | {scenario})
    try:
        pin_text = (root / spec["shader_source"]).read_text(encoding="utf-8")
    except OSError as error:
        raise ValueError(f"shader pin source {spec['shader_source']} unreadable: {error.__class__.__name__}") from None
    return {
        "curriculum_digest": curriculum_digest(root, spec["curriculum"]),
        "experience": experience,
        "files": [{"path": p, "sha256": sha256_file(root / p)} for p in paths],
        "schema": SCHEMA,
        "shader_pins": parse_shader_pins(pin_text, spec["shader_table"], spec["shader_names"]),
    }


def render(manifest: dict) -> str:
    """The manifest text: sorted keys, 2-space indent, one LF at the end."""
    return json.dumps(manifest, indent=2, sort_keys=True, ensure_ascii=False) + "\n"


def _short(value: object) -> str:
    return value[:12] if isinstance(value, str) else repr(value)


def stored_shape(stored: object) -> list[str]:
    """The structural problems of a stored manifest, [] when it has the schema-1 shape."""
    if not isinstance(stored, dict):
        return ["stored manifest is not a JSON object"]
    problems: list[str] = []
    expected = {"curriculum_digest", "experience", "files", "schema", "shader_pins"}
    for key in sorted(expected - set(stored)):
        problems.append(f"stored manifest lacks {key}")
    for key in sorted(set(stored) - expected):
        problems.append(f"stored manifest has unknown key {key}")
    if "schema" in stored and stored["schema"] != SCHEMA:
        problems.append(f"stored manifest schema {stored['schema']!r} is not {SCHEMA}")
    files = stored.get("files")
    if "files" in stored:
        if not isinstance(files, list) or not all(
                isinstance(f, dict) and set(f) == {"path", "sha256"} and isinstance(f["path"], str)
                and isinstance(f["sha256"], str) for f in files):
            problems.append("stored manifest files are not [{path, sha256}]")
        else:
            paths = [f["path"] for f in files]
            if paths != sorted(paths):
                problems.append("stored manifest files are not sorted by path")
            if len(set(paths)) != len(paths):
                problems.append("stored manifest files repeat a path")
    if "shader_pins" in stored and not (isinstance(stored["shader_pins"], dict)
                                        and all(isinstance(v, str) for v in stored["shader_pins"].values())):
        problems.append("stored manifest shader_pins is not {name: digest}")
    return problems


def compare(stored: object, computed: dict) -> list[str]:
    """The differences of a stored manifest from the recomputed one, without the "FAIL: " prefix: shape problems
    first, then `changed|missing|unlisted <path>` by path, the curriculum digest and the shader pins by name."""
    problems = stored_shape(stored)
    if problems:
        return problems
    if stored["experience"] != computed["experience"]:
        problems.append(f"experience {stored['experience']!r} is not {computed['experience']}")
    old = {f["path"]: f["sha256"] for f in stored["files"]}
    new = {f["path"]: f["sha256"] for f in computed["files"]}
    for path in sorted(set(old) | set(new)):
        if path not in new:
            problems.append(f"missing {path}")
        elif path not in old:
            problems.append(f"unlisted {path}")
        elif old[path] != new[path]:
            problems.append(f"changed {path}")
    if stored["curriculum_digest"] != computed["curriculum_digest"]:
        problems.append(f"curriculum digest changed: stored {_short(stored['curriculum_digest'])}, "
                        f"now {_short(computed['curriculum_digest'])}")
    old_pins, new_pins = stored["shader_pins"], computed["shader_pins"]
    for name in sorted(set(old_pins) | set(new_pins)):
        if name not in new_pins:
            problems.append(f"shader pin {name} missing")
        elif name not in old_pins:
            problems.append(f"shader pin {name} unlisted")
        elif old_pins[name] != new_pins[name]:
            problems.append(f"shader pin {name} changed: stored {_short(old_pins[name])}, "
                            f"now {_short(new_pins[name])}")
    return problems


def write(manifest: dict, path: Path) -> None:
    """Writes the manifest whole or not at all (temporary file, then os.replace)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(render(manifest), encoding="utf-8", newline="\n")
    os.replace(temporary, path)


def delta(recorded: object, computed: dict, allowed: list[str]) -> tuple[list[str], list[str]]:
    """The differences of the manifest `recorded` at an earlier revision from `computed`, split into the allowed ones
    (`changed <path>` or `unlisted <path>` with the path in `allowed`: an adoption may change a file or add one,
    R03-G06-10) and the rest, each without a prefix, in `compare` order."""
    differences = compare(recorded, computed)
    allowed_changes = {f"{kind} {path}" for path in allowed for kind in ("changed", "unlisted")}
    return ([d for d in differences if d in allowed_changes], [d for d in differences if d not in allowed_changes])


def since(base: Path, experience: str, rel: str, revision: str, allowed: list[str], computed: dict) -> int:
    """--since: the manifest stored at `revision` (git show) against `computed`; exit 0 only when every difference is
    an allowed `changed <path>` or `unlisted <path>`."""
    shown = subprocess.run(["git", "show", f"{revision}:{rel}"], cwd=base, capture_output=True, text=True)
    if shown.returncode != 0:
        print(f"FAIL: no manifest {rel} at {revision}")
        return 1
    try:
        recorded = json.loads(shown.stdout)
    except ValueError as error:
        print(f"FAIL: manifest {rel} at {revision} unreadable: {error.__class__.__name__}")
        return 1
    ok, bad = delta(recorded, computed, allowed)
    for difference in ok:
        print(f"DELTA: {difference}")
    for difference in bad:
        print(f"FAIL: not allowed: {difference}")
    if bad:
        return 1
    print(f"PASS: package manifest {experience} since {revision}: {len(ok)} allowed changes, curriculum and shader "
          "pins unchanged")
    return 0


def main(argv: list[str] | None = None, root: Path = ROOT) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--experience", required=True, help="experience id, e.g. r03-g01.harmonic-helix")
    ap.add_argument("--write", action="store_true", help="record the recomputed manifest instead of checking")
    ap.add_argument("--root", type=Path, default=None, help="repository root (default: this repository)")
    ap.add_argument("--since", default=None, help="compare with the manifest recorded at this git revision")
    ap.add_argument("--allow", nargs="*", default=[], help="with --since: paths that may have changed")
    args = ap.parse_args(argv)
    if args.allow and not args.since:
        ap.error("--allow needs --since")
    if args.since and args.write:
        ap.error("--since and --write exclude each other")
    base = (args.root or root).resolve()
    try:
        computed = compute(base, args.experience)
    except ValueError as error:
        print(f"FAIL: {error}")
        return 1
    output = base / EXPERIENCES[args.experience]["output"]
    if args.write:
        write(computed, output)
        print(f"WROTE: package manifest {args.experience}: {output.relative_to(base).as_posix()} "
              f"({len(computed['files'])} files)")
        return 0
    rel = output.relative_to(base).as_posix()
    if args.since:
        return since(base, args.experience, rel, args.since, args.allow, computed)
    try:
        stored = json.loads(output.read_text(encoding="utf-8"))
    except FileNotFoundError:
        print(f"FAIL: stored manifest {rel} not found (record it with --write)")
        return 1
    except (OSError, ValueError) as error:
        print(f"FAIL: stored manifest {rel} unreadable: {error.__class__.__name__}")
        return 1
    problems = compare(stored, computed)
    if problems:
        for problem in problems:
            print(f"FAIL: {problem}")
        return 1
    print(f"PASS: package manifest {args.experience}: {len(computed['files'])} files, "
          f"curriculum {computed['curriculum_digest'][:12]}, {len(computed['shader_pins'])} shader pins")
    return 0


if __name__ == "__main__":
    sys.exit(main())
