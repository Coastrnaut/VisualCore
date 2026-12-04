#!/usr/bin/env python3
"""Prism Symphony regression, one local command (feature R03-G03-09, task T-R03G0309-023, User Story 5;
FR-R03G0309-011; research D8): runs the host, iOS 27.2, iOS 26.5, memory and stills parts of the Prism Symphony
regression and prints one summary line per part (a package part joins at R03-G03-10 with Prism's manifest).

  python3 scripts/prism_symphony_regression.py                    # host, sim27, sim26, memory, stills
  python3 scripts/prism_symphony_regression.py --only host        # one part (or several: --only host stills)
  python3 scripts/prism_symphony_regression.py --skip-simulator   # host and stills only
  python3 scripts/prism_symphony_regression.py --dry-run          # print the planned commands, run nothing

Parts, in run order:

- host: `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphony`.
- sim27 / sim26: `scripts/xcodebuild_package.py --action test` on `sim-27.2` / `sim-26.5`, in two runs. The first runs
  PrismSymphonyExperienceTests/PrismSymphonyGoldenFrameTests alone with `TEST_RUNNER_VC_WRITE_STILLS` naming
  `docs/apps/prism-symphony/stills-golden/ios27` (`ios26`), so the golden stills, and only they, land there (the
  other still suites read the same variable and would write their stills into that folder too). The second runs
  PrismSymphonyCoreTests, PrismSymphonySceneTests and every other PrismSymphonyExperienceTests suite except the
  memory suite (the package runner has no skip option, so the suites are listed). The part passes only when every
  run passes.
- memory: PrismSymphonyExperienceTests/PrismSymphonyMemoryTests on `sim-27.2` with
  `TEST_RUNNER_PRISM_SYMPHONY_MEMORY_ISOLATED=1` (the footprint bound applies only in a process of its own);
  xcodebuild passes TEST_RUNNER_-prefixed variables to the test process without the prefix.
- stills: `scripts/compare_stills.py --dir docs/apps/prism-symphony/stills-golden` (every channel within 2/255);
  NOT RUN when `ios27` or `ios26` is missing there.

Every simulator run is stopped after 540 s (`--max-seconds`, below the ten-minute limit of one foreground command)
and reported as FAIL naming the test it was on; inside that, the package runner bounds every test with xcodebuild's
per-test allowance. A simulator runtime that is not installed (the package runner's `no available iPhone simulator
for iOS <runtime>`) makes that part NOT RUN, never PASS. Everything runs from the repository root; the child output
streams to the terminal while it is read, so nothing is hidden.

Each part prints `prism-symphony-regression <part>: PASS`, `... FAIL (exit N; first failing: <name>)` or
`... NOT RUN (<reason>)`, the name parsed from a swift-testing line `✘ Test <name>(` or an XCTest line
`Test Case '-[<Module.Class> <name>]' failed`; then `prism-symphony-regression: PASS|FAIL`. Exit code 0 only when
every part that should run ran and passed, 1 otherwise. Never names a physical device. Standard library only; this
file holds only the settings, the runner is `scripts/experience_regression.py`.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import experience_regression as shared  # noqa: E402
from experience_regression import (  # noqa: E402,F401  (re-exported for the script tests)
    Settings, SimulatorRun, first_failing, last_started, missing_runtime, tee_run)

ROOT = Path(__file__).resolve().parent.parent

PACKAGE = "Packages/ExperiencesRound03"
SCHEME = "ExperiencesRound03-Package"
HOST_FILTER = "PrismSymphony"
# No package part until R03-G03-10 (Prism's package manifest); EXPERIENCE stays unset until then.
PARTS = ("host", "sim27", "sim26", "memory", "stills")
SIMULATOR_PARTS = ("sim27", "sim26", "memory")
RUNTIMES = {"sim27": ("sim-27.2", "ios27"), "sim26": ("sim-26.5", "ios26")}
MEMORY_DESTINATION = "sim-27.2"
MAX_SECONDS = 540
STILLS = "docs/apps/prism-symphony/stills-golden"
GOLDEN_TESTS = ("PrismSymphonyExperienceTests/PrismSymphonyGoldenFrameTests",)
SUITE_TESTS = (
    "PrismSymphonyCoreTests",
    "PrismSymphonySceneTests",
    "PrismSymphonyExperienceTests/PrismSymphonyGuideTests",
    "PrismSymphonyExperienceTests/PrismSymphonyInputTests",
    "PrismSymphonyExperienceTests/PrismSymphonyLitStillTests",
    "PrismSymphonyExperienceTests/PrismSymphonyLookParityTests",
    "PrismSymphonyExperienceTests/PrismSymphonyPersistenceStillTests",
    "PrismSymphonyExperienceTests/PrismSymphonyStillTests",
    "PrismSymphonyExperienceTests/PrismSymphonySessionTests",
)
MEMORY_TESTS = ("PrismSymphonyExperienceTests/PrismSymphonyMemoryTests",)
MEMORY_ISOLATION = "TEST_RUNNER_PRISM_SYMPHONY_MEMORY_ISOLATED=1"

SETTINGS = Settings(
    name="prism-symphony",
    package=PACKAGE,
    scheme=SCHEME,
    host_filter=HOST_FILTER,
    runtimes=RUNTIMES,
    simulator_runs=(SimulatorRun(GOLDEN_TESTS, stills=True), SimulatorRun(SUITE_TESTS)),
    memory_tests=MEMORY_TESTS,
    memory_env=MEMORY_ISOLATION,
    memory_destination=MEMORY_DESTINATION,
    stills=STILLS,
    parts=PARTS,
    max_seconds=MAX_SECONDS,
    description=__doc__,
)


def commands(root: Path = ROOT) -> list[tuple[str, list[list[str]]]]:
    """The parts in run order, each as (name, [argv, ...]); every argv runs from the repository root."""
    return shared.commands(SETTINGS, root)


def main(argv: list[str] | None = None, root: Path = ROOT, run=tee_run) -> int:
    """The Prism Symphony regression: the shared runner with SETTINGS."""
    return shared.main(SETTINGS, argv, root, run)


if __name__ == "__main__":
    sys.exit(main())
