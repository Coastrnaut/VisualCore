#!/usr/bin/env python3
"""Lock manifest of the unified app (feature UA-F12, task T-U12-003; specs/198-ua-f12-implementation-lock).

One shared module for the three lock sets (free → LOCK-FREE-50, premium → LOCK-PREMIUM-50, all →
ImplementationLock-100), used by the lock driver (scripts/verify_experiences.py) and the migration ledger tool:

  launch_scope(catalog)          the 100 launch experiences {id: {code, tier}} of the experience catalog
  plan(set, scope, ui_chunks)    the ordered pieces of a lock run
  source_state(root)             commit, tree, source trees and submodule pins at HEAD
  build(...)                     the manifest (FR-U12-008)
  validate(manifest, root, gate) the problems of a manifest, [] when valid (FR-U12-009, FR-U12-011, FR-U12-014,
                                 FR-U12-022)
  stale(manifest, root)          the first source path changed since the manifest (FR-U12-015)
  write(manifest, path)          whole or not at all (temporary file, then os.replace)
  read(path)                     a manifest, or ValueError naming the path

CLI: python3 scripts/lock_manifest.py --validate <manifest> [--gate <gate>] [--root <repo>]
  exit 0 "PASS: lock manifest <gate>: <n> experiences"; exit 1 one "FAIL: <problem>" line per problem.

Standard library only; imports neither the lock driver nor the ledger tool.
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
SETS = {
    "free": {"gate": "LOCK-FREE-50", "manifest": "docs/verification/lock-free-50.json", "counts": {"free": 50}},
    "premium": {"gate": "LOCK-PREMIUM-50", "manifest": "docs/verification/lock-premium-50.json",
                "counts": {"premium": 50}},
    "all": {"gate": "ImplementationLock-100", "manifest": "docs/verification/implementation-lock-100.json",
            "counts": {"free": 50, "premium": 50}},
}
GATE_SETS = {v["gate"]: k for k, v in SETS.items()}
MANIFEST_PATHS = {v["gate"]: v["manifest"] for v in SETS.values()}
SOURCE_PATHS = ["Apps", "Packages", "Catalog", "Configs", "project.yml"]
SUBMODULES = ["External/projectm-ios", "Vendor/angle"]
HARDWARE_CAPABILITIES = {"microphone-input-quality", "haptics", "frame-pacing-thermal", "ipad-multi-window",
                         "display-layout"}
PURCHASE_SCENARIOS = ["locked-without-entitlement", "opens-with-entitlement"]

FIELDS = ["schema", "set", "gate", "commit", "tree", "source_trees", "submodules", "catalog_sha256", "tools",
          "runtimes", "pieces", "audits", "release", "experiences", "limits"]
ENTRY_FIELDS = ["id", "code", "tier", "results", "evidence", "pending_hardware"]
LAUNCH_TIERS = ("free", "premium")
# Each runtime's scenario set runs in two halves (a: the first half of the set in manifest order, b: the rest), so a
# piece stays under 540 s; the app is built once, in its own piece `app-build` (UA-F12 implement, 2026-11-30: one
# runtime's whole set with a cold build took 590 s).
EXPERIENCE_PIECES = [("host", "host", None), ("package-27", "package", "27"), ("package-26", "package", "26"),
                     ("scenarios-27a", "scenarios", "27"), ("scenarios-27b", "scenarios", "27"),
                     ("scenarios-26a", "scenarios", "26"), ("scenarios-26b", "scenarios", "26")]
IDENTIFIER = re.compile(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", re.IGNORECASE)
ABSOLUTE_MARKERS = ("/Users/", "/home/", "/private/")


def default_git(root: Path, *args: str) -> str:
    """Runs `git -C root args...` and returns its stripped standard output; raises CalledProcessError on failure."""
    out = subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True)
    return out.stdout.strip()


def launch_scope(catalog: dict) -> dict[str, dict]:
    """The launch experiences of a loaded experience catalog: {id: {"code", "tier"}} for tier free or premium."""
    return {e["id"]: {"code": e["code"], "tier": e["tier"]}
            for e in catalog.get("experiences", []) if e.get("tier") in LAUNCH_TIERS}


def _set(set_name: str) -> dict:
    if set_name not in SETS:
        raise ValueError(f"unknown lock set {set_name!r}; expected one of {', '.join(SETS)}")
    return SETS[set_name]


def _piece(name: str, kind: str, experience: str | None = None, runtime: str | None = None) -> dict:
    return {"name": name, "kind": kind, "experience": experience, "runtime": runtime}


def plan(set_name: str, scope: dict[str, dict], ui_chunks: list[str]) -> list[dict]:
    """The ordered pieces of a lock run of set_name over scope: prepare, host-visualcore, rendering-27/26, app-build,
    seven pieces per experience of the set (sorted by id: host, package-27, package-26, scenarios-27a/b,
    scenarios-26a/b), app-unit, one ui-<chunk> per chunk in the given order, audits, release.
    Raises ValueError for an unknown set."""
    tiers = set(_set(set_name)["counts"])
    pieces = [_piece("prepare", "prepare"), _piece("host-visualcore", "host"),
              _piece("rendering-27", "rendering", runtime="27"), _piece("rendering-26", "rendering", runtime="26"), _piece("app-build", "app-build")]
    for ident in sorted(i for i, v in scope.items() if v.get("tier") in tiers):
        pieces += [_piece(f"{ident}/{suffix}", kind, ident, runtime) for suffix, kind, runtime in EXPERIENCE_PIECES]
    pieces.append(_piece("app-unit", "app-unit"))
    pieces += [_piece(f"ui-{chunk}", "ui") for chunk in ui_chunks]
    pieces += [_piece("audits", "audits"), _piece("release", "release")]
    return pieces


def source_state(root: Path, git=default_git) -> dict:
    """Commit, tree, the tree or blob of every SOURCE_PATHS entry present at HEAD and the checked-out commit of every
    SUBMODULES entry reported by `git submodule status`."""
    trees = {}
    for path in SOURCE_PATHS:
        try:
            trees[path] = git(root, "rev-parse", f"HEAD:{path}")
        except subprocess.CalledProcessError:
            continue
    submodules = {}
    for line in git(root, "submodule", "status").splitlines():
        fields = line.strip().lstrip("+-U").split()
        if len(fields) >= 2 and fields[1] in SUBMODULES:
            submodules[fields[1]] = fields[0]
    return {"commit": git(root, "rev-parse", "HEAD"), "tree": git(root, "rev-parse", "HEAD^{tree}"),
            "source_trees": trees, "submodules": submodules}


def build(set_name: str, state: dict, scope: dict[str, dict], entries: list[dict], pieces: list[dict], tools: dict,
          runtimes: list[dict], catalog_sha256: str, audits: str, release: str, limits: list[str]) -> dict:
    """The schema-1 manifest of a completed lock run (FR-U12-008). Entries are copied and sorted by id; an entry
    without code or tier takes them from scope. Raises ValueError for an unknown set."""
    spec = _set(set_name)
    experiences = []
    for entry in entries:
        entry = dict(entry)
        known = scope.get(entry.get("id"), {})
        for field in ("code", "tier"):
            if field not in entry and field in known:
                entry[field] = known[field]
        experiences.append(entry)
    experiences.sort(key=lambda e: str(e.get("id")))
    return {"schema": SCHEMA, "set": set_name, "gate": spec["gate"], "commit": state["commit"],
            "tree": state["tree"], "source_trees": dict(state["source_trees"]),
            "submodules": dict(state["submodules"]), "catalog_sha256": catalog_sha256, "tools": dict(tools),
            "runtimes": list(runtimes), "pieces": list(pieces), "audits": audits, "release": release,
            "experiences": experiences, "limits": list(limits)}


def _strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for key, item in value.items():
            yield from _strings(key)
            yield from _strings(item)
    elif isinstance(value, list):
        for item in value:
            yield from _strings(item)


def _identifiers(manifest: dict) -> list[str]:
    found = []
    for text in _strings(manifest):
        if (IDENTIFIER.search(text) or any(m in text for m in ABSOLUTE_MARKERS)) and text not in found:
            found.append(text)
    return [f"manifest contains a device identifier or absolute path: {text}" for text in found]


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


#: The raw verification runs (records, frames, run state): gitignored, so present only on the machine that ran the
#: lock; their tracked summaries under docs/verification carry the results to every checkout (UA-F09, UA-F12).
LOCAL_EVIDENCE = ".autonomy/verify/"


def _evidence(ident: str, evidence: list, root: Path, local_may_be_absent: bool = False) -> list[str]:
    problems = []
    for item in evidence if isinstance(evidence, list) else [evidence]:
        rel = item.get("path") if isinstance(item, dict) else item
        path = root / str(rel)
        if (local_may_be_absent and isinstance(rel, str) and rel.startswith(LOCAL_EVIDENCE)
                and ".." not in Path(rel).parts and not path.exists()):
            continue  # a checkout without the lock's raw runs (CI) checks only the tracked evidence
        if not isinstance(rel, str) or Path(rel).is_absolute() or ".." in Path(rel).parts or not path.is_file():
            problems.append(f"{ident}: evidence {rel} missing")
        elif _sha256(path) != item.get("sha256"):
            problems.append(f"{ident}: evidence {rel} changed")
    return problems


def _purchase(ident: str, purchase, versions: list[str]) -> list[str]:
    problems = []
    for version in versions:
        results = purchase.get(version) if isinstance(purchase, dict) else None
        if not isinstance(results, dict) or any(s not in results for s in PURCHASE_SCENARIOS):
            return [f"{ident}: purchase scenarios missing"]
        problems += [f"{ident}: purchase {version} {s} {results[s]}" for s in PURCHASE_SCENARIOS
                     if results[s] != "pass"]
    return problems


def _entry(index: int, entry, scope: dict, versions: list[str], root: Path, seen: set,
           local_may_be_absent: bool = False) -> list[str]:
    if not isinstance(entry, dict):
        return [f"manifest field experiences[{index}] missing"]
    missing = [f"manifest field experiences[{index}].{f} missing" for f in ENTRY_FIELDS if f not in entry]
    if missing:
        return missing
    ident, problems = entry["id"], []
    if ident in seen:
        problems.append(f"duplicate experience {ident}")
    seen.add(ident)
    if ident not in scope:
        problems.append(f"{ident} is not in the launch scope")
    elif entry["tier"] != scope[ident]["tier"]:
        problems.append(f"{ident}: tier {entry['tier']}, expected {scope[ident]['tier']}")
    results = entry["results"] if isinstance(entry["results"], dict) else {}
    for version in versions:
        result = results.get(version, "missing")
        if result != "pass":
            problems.append(f"{ident}: {version} {result}")
    problems += [f"{ident}: {version} unexpected" for version in results if version not in versions]
    problems += _evidence(ident, entry["evidence"], root, local_may_be_absent)
    if entry["tier"] == "premium" or scope.get(ident, {}).get("tier") == "premium":
        problems += _purchase(ident, entry.get("purchase"), versions)
    for item in entry["pending_hardware"] if isinstance(entry["pending_hardware"], list) else []:
        capability = item.get("capability") if isinstance(item, dict) else item
        if capability not in HARDWARE_CAPABILITIES:
            problems.append(f"{ident}: pending hardware {capability} is not allowed")
        elif not (isinstance(item, dict) and isinstance(item.get("device_task"), str) and item["device_task"].strip()):
            problems.append(f"{ident}: pending hardware {capability} has no device task")
    return problems


def validate(manifest: dict, root: Path, gate: str | None = None, scope: dict | None = None,
             local_may_be_absent: bool = False) -> list[str]:
    """The problems of a lock manifest, [] when it is valid (FR-U12-009, FR-U12-010, FR-U12-011, FR-U12-014,
    FR-U12-022). A missing field or unknown schema is refused alone, never partly read. scope defaults to the launch
    scope of root/docs/catalog/experience-catalog.json; gate, when given, must be the manifest's gate. The ledger tool
    adds the sealed-revision check. local_may_be_absent (the re-check of a recorded lock in another checkout, such as
    CI) skips evidence under LOCAL_EVIDENCE that does not exist there; evidence that exists is still hashed."""
    if not isinstance(manifest, dict):
        return [f"manifest field {f} missing" for f in FIELDS]
    if "schema" in manifest and manifest["schema"] != SCHEMA:
        return [f"schema {manifest['schema']} is not supported"]
    missing = [f"manifest field {f} missing" for f in FIELDS if f not in manifest]
    if missing:
        return missing
    problems = _identifiers(manifest)
    if scope is None:
        catalog_path = Path("docs") / "catalog" / "experience-catalog.json"
        try:
            scope = launch_scope(json.loads((root / catalog_path).read_text(encoding="utf-8")))
        except (OSError, ValueError, KeyError, AttributeError) as error:
            return problems + [f"launch scope unreadable from {catalog_path}: {type(error).__name__}"]
    set_name = manifest["set"]
    if set_name not in SETS:
        return problems + [f"set {set_name} is not supported"]
    spec = SETS[set_name]
    if manifest["gate"] != spec["gate"]:
        problems.append(f"manifest is for {manifest['gate']}, but set {set_name} is {spec['gate']}")
    if gate is not None and manifest["gate"] != gate:
        problems.append(f"manifest is for {manifest['gate']}, not {gate}")
    runtimes = manifest["runtimes"] if isinstance(manifest["runtimes"], list) else []
    versions = [r["version"] for r in runtimes if isinstance(r, dict) and "version" in r]
    if not versions:
        problems.append("manifest field runtimes missing")
    entries = manifest["experiences"] if isinstance(manifest["experiences"], list) else []
    expected = sum(spec["counts"].values())
    if len(entries) != expected:
        problems.append(f"expected {expected} experiences, found {len(entries)}")
    else:
        tiers = [e.get("tier") for e in entries if isinstance(e, dict)]
        for tier in sorted(set(spec["counts"]) | set(tiers), key=str):
            want, have = spec["counts"].get(tier, 0), tiers.count(tier)
            if want != have:
                problems.append(f"expected {want} experiences, found {have} with tier {tier}")
    seen: set = set()
    for index, entry in enumerate(entries):
        problems += _entry(index, entry, scope, versions, root, seen, local_may_be_absent)
    for piece in manifest["pieces"] if isinstance(manifest["pieces"], list) else []:
        if isinstance(piece, dict) and piece.get("exit_code") != 0:
            problems.append(f"piece {piece.get('name')} exit code {piece.get('exit_code')}")
    for field in ("audits", "release"):
        if manifest[field] != "pass":
            problems.append(f"{field} {manifest[field]}")
    return problems


def stale(manifest: dict, root: Path, git=default_git) -> str | None:
    """The first path of SOURCE_PATHS, then SUBMODULES, whose value at HEAD differs from the manifest's (a path added
    or removed counts as a change); None when the locked sources are unchanged (FR-U12-015)."""
    now = source_state(root, git)
    for key, paths in (("source_trees", SOURCE_PATHS), ("submodules", SUBMODULES)):
        recorded = manifest.get(key) or {}
        for path in paths:
            if recorded.get(path) != now[key].get(path):
                return path
    return None


def write(manifest: dict, path: Path) -> None:
    """Writes the manifest whole or not at all: sorted keys, two-space indent, LF, to path.with_suffix(".tmp"), then
    os.replace onto path; the temporary file is removed when anything fails before the rename completes."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(".tmp")
    text = json.dumps(manifest, sort_keys=True, indent=2, ensure_ascii=False) + "\n"
    try:
        with temporary.open("w", encoding="utf-8", newline="\n") as handle:
            handle.write(text)
        os.replace(temporary, path)
    except BaseException:
        temporary.unlink(missing_ok=True)
        raise


def read(path: Path) -> dict:
    """The manifest at path; raises ValueError("unreadable lock manifest <path>: ...") when it is missing, is not
    valid JSON or is not a JSON object (FR-U12-014)."""
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise ValueError(f"unreadable lock manifest {path}: {error}") from error
    if not isinstance(data, dict):
        raise ValueError(f"unreadable lock manifest {path}: not a JSON object")
    return data


def main(argv=None) -> int:
    """CLI: --validate <manifest> [--gate <gate>] [--root <repo>]; exit 0 with one PASS line, exit 1 with one FAIL
    line per problem."""
    parser = argparse.ArgumentParser(description="Validate a UA-F12 lock manifest.")
    parser.add_argument("--validate", required=True, type=Path, metavar="MANIFEST")
    parser.add_argument("--gate", choices=sorted(GATE_SETS))
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args(argv)
    try:
        manifest = read(args.validate)
        problems = validate(manifest, args.root, args.gate)
    except ValueError as error:
        problems = [str(error)]
    if problems:
        for problem in problems:
            print(f"FAIL: {problem}")
        return 1
    print(f"PASS: lock manifest {manifest['gate']}: {len(manifest['experiences'])} experiences")
    return 0


if __name__ == "__main__":
    sys.exit(main())
