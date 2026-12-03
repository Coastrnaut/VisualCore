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

Since R03-G02-09 (T-R03G0209-006) this file holds only the settings; the runner is `scripts/experience_regression.py`.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import experience_regression as shared  # noqa: E402
from experience_regression import (  # noqa: E402,F401  (re-exported: the script tests call these by name)
    MISSING_RUNTIME, SWIFT_TESTING_FAILURE, SWIFT_TESTING_STARTED, TIMED_OUT, XCTEST_FAILURE, XCTEST_STARTED,
    Settings, SimulatorRun, first_failing, last_started, missing_runtime, tee_run)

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
EXPERIENCE = "r03-g01.harmonic-helix"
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


SETTINGS = Settings(
    name="harmonic-helix",
    package=PACKAGE,
    scheme=SCHEME,
    host_filter=HOST_FILTER,
    runtimes=RUNTIMES,
    simulator_runs=(SimulatorRun(GOLDEN_TESTS, stills=True), SimulatorRun(SUITE_TESTS), SimulatorRun(PRESENTER_TESTS)),
    memory_tests=MEMORY_TESTS,
    memory_env=MEMORY_ISOLATION,
    memory_destination=MEMORY_DESTINATION,
    stills=STILLS,
    experience=EXPERIENCE,
    parts=PARTS,
    max_seconds=MAX_SECONDS,
    description=__doc__,
)
assert SETTINGS.simulator_parts == SIMULATOR_PARTS


def package_test(destination: str, tests: tuple[str, ...], env: list[str] | None = None) -> list[str]:
    """One `xcodebuild_package.py --action test` run of `tests` on `destination`, with `env` assignments in front."""
    return shared.package_test(SETTINGS, destination, tests, env)


def commands(root: Path = ROOT) -> list[tuple[str, list[list[str]]]]:
    """The parts in run order, each as (name, [argv, ...]); every argv runs from the repository root."""
    return shared.commands(SETTINGS, root)


def summary(part: str, status: str) -> str:
    """One summary line for a part."""
    return shared.summary(SETTINGS, part, status)


def run_part(part: str, cmds: list[list[str]], root: Path, run) -> str:
    """Runs the commands of one part in order, stopping at the first that does not pass; returns its status."""
    return shared.run_part(SETTINGS, part, cmds, root, run)


def main(argv: list[str] | None = None, root: Path = ROOT, run=tee_run) -> int:
    """The Harmonic Helix regression: the shared runner with SETTINGS."""
    return shared.main(SETTINGS, argv, root, run)


if __name__ == "__main__":
    sys.exit(main())
