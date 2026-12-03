#!/usr/bin/env python3
"""Harmonic Helix regression, one local command (feature R03-G01-09, task T-R03G0109-016, User Story 5, research D8):
runs the host, iOS 27.2, iOS 26.5, memory, stills and package parts of the Harmonic Helix regression and prints one
summary line per part (the package part: R03-G01-10, T-R03G0110-017).

  python3 scripts/harmonic_helix_regression.py                    # host, sim27, sim26, memory, stills, package
  python3 scripts/harmonic_helix_regression.py --only host        # one part (or several: --only host stills)
  python3 scripts/harmonic_helix_regression.py --skip-simulator   # host, stills and package only
  python3 scripts/harmonic_helix_regression.py --dry-run          # print the planned commands, run nothing

Parts, in run order:

- host: `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelix`.
- sim27 / sim26: `scripts/xcodebuild_package.py --action test` on `sim-27.2` / `sim-26.5`, in three runs. The first runs
  HarmonicHelixExperienceTests/HarmonicHelixGoldenFrameTests alone with `TEST_RUNNER_VC_WRITE_STILLS` naming
  `docs/apps/harmonic-helix/stills-golden/ios27` (`ios26`), so the golden stills, and only they, land there (the
  other still suites read the same variable and would write their stills into that folder too). The second runs
  HarmonicHelixCoreTests, HarmonicHelixSceneTests and every other HarmonicHelixExperienceTests suite except the memory
  and presenter suites (the package runner has no skip option, so the suites are listed). The third runs
  HarmonicHelixPresenterTests and HarmonicHelixFaultTests (R03-G01-10) in a process of their own. The part passes only
  when all three runs pass.
- memory: HarmonicHelixExperienceTests/HarmonicHelixMemoryTests and HarmonicHelixPresenterMemoryTests alone on
  `sim-27.2` with `TEST_RUNNER_HARMONIC_HELIX_MEMORY_ISOLATED=1` (the footprint bound applies only in a process of
  its own); xcodebuild passes TEST_RUNNER_-prefixed variables to the test process without the prefix.
- stills: `scripts/compare_stills.py --dir docs/apps/harmonic-helix/stills-golden` (every channel within 2/255);
  NOT RUN when `ios27` or `ios26` is missing there.
- package: `scripts/check_package_manifest.py --experience r03-g01.harmonic-helix` (sha256 of every tracked file
  of the six target folders and the scenario manifest, the curriculum digest and the four shader pins).

Every simulator run is stopped after 540 s (`--max-seconds`, below the ten-minute limit of one foreground command)
and reported as FAIL naming the test it was on; inside that, the package runner bounds every test with xcodebuild's
per-test allowance. A simulator runtime that is not installed (the package runner's `no available iPhone simulator
for iOS <runtime>`) makes that part NOT RUN, never PASS. Everything runs from the repository root; the child output
streams to the terminal while it is read, so nothing is hidden.

Each part prints `harmonic-helix-regression <part>: PASS`, `... FAIL (exit N; first failing: <name>)` or
`... NOT RUN (<reason>)`, the name parsed from a swift-testing line `✘ Test <name>(` or an XCTest line
`Test Case '-[<Module.Class> <name>]' failed`; then `harmonic-helix-regression: PASS|FAIL`. Exit code 0 only when
every part that should run ran and passed, 1 otherwise. Never names a physical device. Standard library only.
"""
from __future__ import annotations

import argparse
import contextlib
import os
import re
import signal
import subprocess
import sys
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

PACKAGE = "Packages/ExperiencesRound03"
SCHEME = "ExperiencesRound03-Package"
HOST_FILTER = "HarmonicHelix"
PARTS = ("host", "sim27", "sim26", "memory", "stills", "package")
SIMULATOR_PARTS = ("sim27", "sim26", "memory")
RUNTIMES = {"sim27": ("sim-27.2", "ios27"), "sim26": ("sim-26.5", "ios26")}
MEMORY_DESTINATION = "sim-27.2"
MAX_SECONDS = 540
STILLS = "docs/apps/harmonic-helix/stills-golden"
GOLDEN_TESTS = ("HarmonicHelixExperienceTests/HarmonicHelixGoldenFrameTests",)
SUITE_TESTS = (
    "HarmonicHelixCoreTests",
    "HarmonicHelixSceneTests",
    "HarmonicHelixExperienceTests/HarmonicHelixSessionTests",
    "HarmonicHelixExperienceTests/HarmonicHelixGuideTests",
    "HarmonicHelixExperienceTests/HarmonicHelixInputTests",
    "HarmonicHelixExperienceTests/HarmonicHelixLitStillTests",
    "HarmonicHelixExperienceTests/HarmonicHelixLookParityTests",
    "HarmonicHelixExperienceTests/HarmonicHelixPersistenceStillTests",
    "HarmonicHelixExperienceTests/HarmonicHelixStillTests",
)
# R03-G01-10: the presenter of the one app and the simulator side of the fault cases, in a process of their own (their
# async tests suspend on the main actor, and a still suite run in between lost its GL readback).
PRESENTER_TESTS = (
    "HarmonicHelixExperienceTests/HarmonicHelixPresenterTests",
    "HarmonicHelixExperienceTests/HarmonicHelixFaultTests",
)
MEMORY_TESTS = ("HarmonicHelixExperienceTests/HarmonicHelixMemoryTests",
                # R03-G01-10 SC-003: the presenter's 12 open/close cycles, bounded only in the isolated process.
                "HarmonicHelixExperienceTests/HarmonicHelixPresenterMemoryTests")
MEMORY_ISOLATION = "TEST_RUNNER_HARMONIC_HELIX_MEMORY_ISOLATED=1"
TIMED_OUT = 124

SWIFT_TESTING_FAILURE = re.compile(r"✘ Test ([^\s(]+)\(")
XCTEST_FAILURE = re.compile(r"Test Case '-\[[^\]]*?(\w+)\]' failed")
SWIFT_TESTING_STARTED = re.compile(r"◇ Test ([^\s(]+)\(\) started")
XCTEST_STARTED = re.compile(r"Test Case '-\[[^\]]*?(\w+)\]' started")
MISSING_RUNTIME = re.compile(r"no available iPhone simulator for iOS (\S+)")


def package_test(destination: str, tests: tuple[str, ...], env: list[str] | None = None) -> list[str]:
    """One `xcodebuild_package.py --action test` run of `tests` on `destination`, with `env` assignments in front."""
    prefix = ["env", *env] if env else []
    return [*prefix, "python3", "scripts/xcodebuild_package.py", "--package", PACKAGE, "--scheme", SCHEME,
            "--destination", destination, "--action", "test", "--only-testing", *tests]


def commands(root: Path = ROOT) -> list[tuple[str, list[list[str]]]]:
    """The parts in run order, each as (name, [argv, ...]); every argv runs from the repository root. The stills
    folder is passed as an absolute path built from `root`, because the test process does not run in the
    repository."""
    parts: list[tuple[str, list[list[str]]]] = [
        ("host", [["swift", "test", "--package-path", PACKAGE, "--filter", HOST_FILTER]])]
    for part, (destination, folder) in RUNTIMES.items():
        stills = f"TEST_RUNNER_VC_WRITE_STILLS={root / STILLS / folder}"
        parts.append((part, [package_test(destination, GOLDEN_TESTS, [stills]),
                             package_test(destination, SUITE_TESTS),
                             package_test(destination, PRESENTER_TESTS)]))
    parts.append(("memory", [package_test(MEMORY_DESTINATION, MEMORY_TESTS, [MEMORY_ISOLATION])]))
    parts.append(("stills", [["python3", "scripts/compare_stills.py", "--dir", STILLS]]))
    parts.append(("package", [["python3", "scripts/check_package_manifest.py", "--experience",
                               "r03-g01.harmonic-helix"]]))
    return parts


def first_failing(output: str) -> str | None:
    """The name of the first failing test in the output: swift-testing `✘ Test name(` or XCTest
    `Test Case '-[Module.Class name]' failed`, whichever comes first; None when no line matches."""
    for line in output.splitlines():
        for pattern in (SWIFT_TESTING_FAILURE, XCTEST_FAILURE):
            match = pattern.search(line)
            if match:
                return match.group(1)
    return None


def last_started(output: str) -> str | None:
    """The name of the last test that started (swift-testing `◇ Test name() started` or XCTest
    `Test Case '-[Module.Class name]' started`); None when no line matches."""
    name = None
    for line in output.splitlines():
        for pattern in (SWIFT_TESTING_STARTED, XCTEST_STARTED):
            match = pattern.search(line)
            if match:
                name = match.group(1)
    return name


def missing_runtime(output: str) -> str | None:
    """The runtime the package runner found no simulator for, or None."""
    match = MISSING_RUNTIME.search(output)
    return match.group(1) if match else None


def tee_run(cmd: list[str], cwd: Path, max_seconds: int | None = None) -> tuple[int, str]:
    """Runs cmd in cwd, streaming its combined output to stdout while collecting it; returns (exit code, output).
    With `max_seconds`, the whole process group is stopped after that many seconds and the code is 124."""
    lines: list[str] = []
    with subprocess.Popen(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                          encoding="utf-8", errors="replace", bufsize=1, start_new_session=True) as proc:
        assert proc.stdout is not None

        def pump() -> None:
            for line in proc.stdout:
                sys.stdout.write(line)
                sys.stdout.flush()
                lines.append(line)

        reader = threading.Thread(target=pump, daemon=True)
        reader.start()
        try:
            code = proc.wait(timeout=max_seconds)
        except subprocess.TimeoutExpired:
            with contextlib.suppress(ProcessLookupError):
                os.killpg(proc.pid, signal.SIGTERM)
            try:
                proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                with contextlib.suppress(ProcessLookupError):
                    os.killpg(proc.pid, signal.SIGKILL)
                proc.wait()
            code = TIMED_OUT
        reader.join(timeout=10)
    return code, "".join(lines)


def summary(part: str, status: str) -> str:
    """One summary line for a part."""
    return f"harmonic-helix-regression {part}: {status}"


def run_part(part: str, cmds: list[list[str]], root: Path, run) -> str:
    """Runs the commands of one part in order, stopping at the first that does not pass; returns its status."""
    limit = MAX_SECONDS if part in SIMULATOR_PARTS else None
    for cmd in cmds:
        print("$ " + " ".join(cmd), flush=True)
        code, output = run(cmd, root, limit)
        if code == 0:
            continue
        runtime = missing_runtime(output)
        if runtime:
            return f"NOT RUN (no available iPhone simulator for iOS {runtime})"
        if code == TIMED_OUT and limit:
            return f"FAIL (stopped after {limit} s; running: {last_started(output) or 'unknown'})"
        return f"FAIL (exit {code}; first failing: {first_failing(output) or 'unknown'})"
    return "PASS"


def main(argv: list[str] | None = None, root: Path = ROOT, run=tee_run) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true", help="print the planned commands in order and run nothing")
    ap.add_argument("--skip-simulator", action="store_true", help="skip the sim27, sim26 and memory parts")
    ap.add_argument("--only", nargs="+", choices=PARTS, metavar="PART",
                    help="run only these parts: " + ", ".join(PARTS))
    a = ap.parse_args(argv)
    parts = [p for p in commands(root)
             if (not a.only or p[0] in a.only) and not (a.skip_simulator and p[0] in SIMULATOR_PARTS)]
    if not parts:
        ap.error("no part left to run")
    if a.dry_run:
        for part, cmds in parts:
            print(f"# {part}")
            for cmd in cmds:
                print("$ " + " ".join(cmd))
        return 0
    ok = True
    lines = []
    for part, cmds in parts:
        missing = [d for d in ("ios27", "ios26") if not (root / STILLS / d).is_dir()] if part == "stills" else []
        if missing:
            status = "NOT RUN (missing " + ", ".join(f"{STILLS}/{d}" for d in missing) + ")"
        else:
            status = run_part(part, cmds, root, run)
        ok = ok and status == "PASS"
        lines.append(summary(part, status))
    for line in lines:
        print(line)
    print("harmonic-helix-regression: " + ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
