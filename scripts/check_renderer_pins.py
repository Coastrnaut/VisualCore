#!/usr/bin/env python3
"""Renderer pin check (feature R03-F02, tasks T-R03F02-007 and T-R03F02-013; specs/r03-f02-gl-es-angle-compatibility-
and-rende, contracts/audit.md "Pin check CLI"; extended by R04-F02, task T-R04F02-008 and analyze amendment A4,
specs/r04-f02-gl-es-angle-compatibility-and-rende, contracts/audit.md "Pin check option").

A Round 3 or Round 4 renderer audit is valid only for the toolchain it ran on. A pin record
(docs/architecture/renderer-pins-round3.json or renderer-pins-round4.json, schema 1) names that toolchain: the ANGLE
commit of the build record, the External/projectm-ios submodule commit, the Xcode version and build, and the build of
each simulator runtime.
This tool compares the record with what the machine and the repository report now:

  read_angle_commit(root, record)   "angleCommit" of the ANGLE build record named by the pin record
  read_projectm_commit(root)        the submodule commit at HEAD (git ls-tree, else git submodule status)
  read_xcode(root)                  {"version", "build"} from xcodebuild -version
  read_runtimes(root)               {version: build} from xcrun simctl list runtimes

Each reader is a module-level function, replaceable in tests (or passed in through `readers` to check()).

CLI: python3 scripts/check_renderer_pins.py --pins <record> [--audit <md>] [--root <repo>]
         [--probes-per-runtime N] [--expect-diff ITEM ...]
  exit 0 "PASS: renderer pins, 0 differences"
  exit 1 one "DIFF <item>: recorded <a>, found <b>" line per difference; with --audit, also the first difference of
         the audit document as "DIFF audit: <problem>" (it must name every recorded pin and hold N PROBE lines per
         runtime, N from --probes-per-runtime, default 14)
  exit 2 an unreadable or malformed record (bad JSON, missing field, schema other than 1), or N < 1

--expect-diff ITEM (repeatable) names a pin item that is expected to differ (the <item> of a DIFF line, for example
xcode.version). With it the tool prints the DIFF lines and exits 0 with "PASS: renderer pins, expected differences
<items>" exactly when the differing items are the named ones; otherwise it exits 1 and a "FAIL:" line names the
unexpected and the missing items. An audit difference is never expected: it always exits 1.
Without the two options the behaviour and the messages are those of Round 3.

Standard library only.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCHEMA = 1
SUBMODULE = "External/projectm-ios"
RUNTIMES = ("27.2", "26.5")
PROBES_PER_RUNTIME = 14
PROBE = re.compile(r"^PROBE \S+ (27\.2|26\.5)\S* 64x64 \S+ sha256=[0-9a-f]{64}$")
SHA = re.compile(r"^[0-9a-f]{40}$")
RUNTIME_LINE = re.compile(r"^iOS (\d+(?:\.\d+)*) \((\d+(?:\.\d+)*) - (\S+)\)")


class RecordError(ValueError):
    """The pin record cannot be read or does not have the schema 1 shape."""


def _run(args: list[str], root: Path) -> str:
    """Stdout of a command run in `root`; empty when it cannot run or fails."""
    try:
        done = subprocess.run(args, cwd=root, capture_output=True, text=True, timeout=60, check=False)
    except (OSError, subprocess.SubprocessError):
        return ""
    return done.stdout if done.returncode == 0 else ""


def read_angle_commit(root: Path, record: dict) -> str:
    """The "angleCommit" of the ANGLE build record the pin record names; "unreadable" when it cannot be read."""
    try:
        data = json.loads((Path(root) / record["angleBuildRecord"]).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return "unreadable"
    value = data.get("angleCommit") if isinstance(data, dict) else None
    return value if isinstance(value, str) and value else "missing"


def read_projectm_commit(root: Path) -> str:
    """The commit of External/projectm-ios recorded at HEAD; "unreadable" when git reports none."""
    for line in _run(["git", "-C", str(root), "ls-tree", "HEAD", SUBMODULE], Path(root)).splitlines():
        parts = line.split()
        if len(parts) >= 4 and parts[1] == "commit":
            return parts[2]
    for line in _run(["git", "-C", str(root), "submodule", "status", SUBMODULE], Path(root)).splitlines():
        parts = line.strip().lstrip("+-U").split()
        if parts:
            return parts[0]
    return "unreadable"


def read_xcode(root: Path) -> dict:
    """{"version", "build"} of the selected Xcode ("Xcode 27.2" / "Build version 27B52")."""
    found = {"version": "unreadable", "build": "unreadable"}
    for line in _run(["xcodebuild", "-version"], Path(root)).splitlines():
        line = line.strip()
        if line.startswith("Xcode "):
            found["version"] = line[len("Xcode "):].strip()
        elif line.startswith("Build version "):
            found["build"] = line[len("Build version "):].strip()
    return found


def read_runtimes(root: Path) -> dict:
    """{version: build} of the installed iOS simulator runtimes ("iOS 27.2 (27.2 - 24B8117) - com.apple...")."""
    found = {}
    for line in _run(["xcrun", "simctl", "list", "runtimes"], Path(root)).splitlines():
        match = RUNTIME_LINE.match(line.strip())
        if match:
            found[match.group(2)] = match.group(3)
    return found


def load_record(path: Path) -> dict:
    """The pin record at `path`, or RecordError naming the problem."""
    try:
        record = json.loads(Path(path).read_text(encoding="utf-8"))
    except OSError as error:
        raise RecordError(f"{path}: unreadable ({error.strerror or error})") from error
    except ValueError as error:
        raise RecordError(f"{path}: not JSON ({error})") from error
    if not isinstance(record, dict):
        raise RecordError(f"{path}: not a JSON object")
    for field in ("schema", "angleCommit", "angleBuildRecord", "projectmCommit", "xcode", "runtimes"):
        if field not in record:
            raise RecordError(f"{path}: missing field {field}")
    if record["schema"] != SCHEMA:
        raise RecordError(f"{path}: schema {record['schema']!r}, expected {SCHEMA}")
    for field in ("angleCommit", "projectmCommit"):
        if not isinstance(record[field], str) or not SHA.match(record[field]):
            raise RecordError(f"{path}: {field} is not a 40-character commit")
    if not isinstance(record["angleBuildRecord"], str) or not record["angleBuildRecord"]:
        raise RecordError(f"{path}: angleBuildRecord is not a path")
    xcode = record["xcode"]
    if not isinstance(xcode, dict) or not all(isinstance(xcode.get(k), str) and xcode[k] for k in ("version", "build")):
        raise RecordError(f"{path}: xcode needs version and build")
    runtimes = record["runtimes"]
    if not isinstance(runtimes, dict) or sorted(runtimes) != sorted(RUNTIMES) or \
            not all(isinstance(v, str) and v for v in runtimes.values()):
        raise RecordError(f"{path}: runtimes needs a build for each of {', '.join(RUNTIMES)}")
    return record


def default_readers() -> dict:
    """The module's current reader functions (looked up at call time, so patches apply)."""
    module = sys.modules[__name__]
    return {"angle": module.read_angle_commit, "projectm": module.read_projectm_commit,
            "xcode": module.read_xcode, "runtimes": module.read_runtimes}


def differences(record: dict, root: Path, readers: dict | None = None) -> list[str]:
    """One "DIFF <item>: recorded <a>, found <b>" line per pin that differs from what the readers report."""
    readers = {**default_readers(), **(readers or {})}
    diffs = []

    def compare(item: str, recorded: str, found: str) -> None:
        if recorded != found:
            diffs.append(f"DIFF {item}: recorded {recorded}, found {found}")

    compare("angleCommit", record["angleCommit"], readers["angle"](root, record))
    compare("projectmCommit", record["projectmCommit"], readers["projectm"](root))
    xcode = readers["xcode"](root)
    compare("xcode.version", record["xcode"]["version"], xcode.get("version", "missing"))
    compare("xcode.build", record["xcode"]["build"], xcode.get("build", "missing"))
    runtimes = readers["runtimes"](root)
    for version in RUNTIMES:
        compare(f"runtime {version}", record["runtimes"][version], runtimes.get(version, "missing"))
    return diffs


def audit_difference(record: dict, text: str, probes_per_runtime: int = PROBES_PER_RUNTIME) -> str | None:
    """The first way the audit document disagrees with the record, or None when it names every pin and holds
    exactly `probes_per_runtime` (default 14) PROBE lines per runtime."""
    for field in ("angleCommit", "projectmCommit"):
        commit = record[field]
        if commit not in text and commit[:7] not in text:
            return f"{field} {commit} not named"
    for key in ("version", "build"):
        if record["xcode"][key] not in text:
            return f"xcode.{key} {record['xcode'][key]} not named"
    for version in RUNTIMES:
        if record["runtimes"][version] not in text:
            return f"runtime {version} build {record['runtimes'][version]} not named"
    counts = {version: 0 for version in RUNTIMES}
    for line in text.splitlines():
        match = PROBE.match(line.strip())
        if match:
            counts[match.group(1)] += 1
    for version in RUNTIMES:
        if counts[version] != probes_per_runtime:
            return f"runtime {version} has {counts[version]} PROBE lines, expected {probes_per_runtime}"
    return None


def diff_item(line: str) -> str:
    """The <item> of a "DIFF <item>: recorded <a>, found <b>" line."""
    return line[len("DIFF "):].split(":", 1)[0]


def check(pins: Path, audit: Path | None = None, root: Path = ROOT, readers: dict | None = None,
          out=None, probes_per_runtime: int = PROBES_PER_RUNTIME, expect_diff: list[str] | None = None) -> int:
    """Run the check and print its lines; the exit code (0 pass, 1 differences, 2 malformed record or N < 1).

    `probes_per_runtime` is the PROBE line count per runtime the audit document must hold. `expect_diff` names the
    pin items expected to differ: with it the check passes exactly when the differing items are those names and
    the audit document (if any) has no difference."""
    out = out or sys.stdout
    if probes_per_runtime < 1:
        print(f"ERROR: --probes-per-runtime must be at least 1, got {probes_per_runtime}", file=out)
        return 2
    try:
        record = load_record(pins)
    except RecordError as error:
        print(f"ERROR: pin record {error}", file=out)
        return 2
    lines = differences(record, Path(root), readers)
    pin_lines = list(lines)
    if audit is not None:
        try:
            problem = audit_difference(record, Path(audit).read_text(encoding="utf-8"), probes_per_runtime)
        except OSError as error:
            problem = f"{audit} unreadable ({error.strerror or error})"
        if problem:
            lines.append(f"DIFF audit: {problem}")
    for line in lines:
        print(line, file=out)
    if expect_diff:
        expected = list(dict.fromkeys(expect_diff))
        found = [diff_item(line) for line in pin_lines]
        unexpected = [item for item in found if item not in expected]
        missing = [item for item in expected if item not in found]
        problems = []
        if unexpected:
            problems.append(f"unexpected differences {', '.join(unexpected)}")
        if missing:
            problems.append(f"expected differences not found {', '.join(missing)}")
        if len(lines) > len(pin_lines):
            problems.append("an audit difference is never expected")
        if problems:
            print(f"FAIL: renderer pins, {'; '.join(problems)}", file=out)
            return 1
        print(f"PASS: renderer pins, expected differences {', '.join(expected)}", file=out)
        return 0
    if lines:
        return 1
    print("PASS: renderer pins, 0 differences", file=out)
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Compare a Round 3 or Round 4 renderer pin record with the toolchain.")
    parser.add_argument("--pins", required=True, type=Path, help="pin record (schema 1)")
    parser.add_argument("--audit", type=Path, help="audit document that must name the pins and hold the PROBE lines")
    parser.add_argument("--root", type=Path, default=ROOT, help="repository root (default: this repository)")
    parser.add_argument("--probes-per-runtime", type=int, default=PROBES_PER_RUNTIME, metavar="N",
                        help=f"PROBE lines per runtime the audit must hold (default {PROBES_PER_RUNTIME}, at least 1)")
    parser.add_argument("--expect-diff", action="append", default=[], metavar="ITEM",
                        help="pin item expected to differ, e.g. xcode.version (repeatable; exit 0 only when the "
                             "differences are exactly these items)")
    args = parser.parse_args(argv)
    pins = args.pins if args.pins.is_absolute() else Path.cwd() / args.pins
    return check(pins, args.audit, args.root, probes_per_runtime=args.probes_per_runtime,
                 expect_diff=args.expect_diff)


if __name__ == "__main__":
    sys.exit(main())
