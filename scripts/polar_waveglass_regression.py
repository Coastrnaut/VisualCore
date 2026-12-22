#!/usr/bin/env python3
"""Polar Waveglass regression, one local command (feature R03-G09-09, task T-R03G0909-033, User Story 5; research
D10): runs the host, iOS 27.2, iOS 26.5, memory and stills parts of the Polar Waveglass regression and prints one
summary line per part (the package part joins at R03-G09-10).

  python3 scripts/polar_waveglass_regression.py                    # host, sim27, sim26, memory, stills
  python3 scripts/polar_waveglass_regression.py --only host        # one part (or several: --only host stills)
  python3 scripts/polar_waveglass_regression.py --skip-simulator   # host and stills only
  python3 scripts/polar_waveglass_regression.py --dry-run          # print the planned commands, run nothing

Parts, in run order:

- host: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglass`.
- sim27 / sim26: `scripts/xcodebuild_package.py --action test` on `sim-27.2` / `sim-26.5`, in two runs. The first runs
  PolarWaveglassExperienceTests/PolarWaveglassGoldenFrameTests alone with `TEST_RUNNER_VC_WRITE_STILLS` naming
  `docs/apps/polar-waveglass/stills-golden/ios27` (`ios26`), so the golden stills, and only they, land there. The
  second runs PolarWaveglassCoreTests, PolarWaveglassSceneTests and the Guide, Input, LitStill, LookParity,
  PersistenceStill, Still and Session suites of PolarWaveglassExperienceTests (every other suite except the memory
  suite). The part passes only when both runs pass.
- memory: PolarWaveglassExperienceTests/PolarWaveglassMemoryTests on `sim-27.2` with
  `TEST_RUNNER_POLAR_WAVEGLASS_MEMORY_ISOLATED=1` (the footprint bound applies only in a process of its own).
- stills: `scripts/compare_stills.py --dir docs/apps/polar-waveglass/stills-golden` (every channel within 2/255);
  NOT RUN when `ios27` or `ios26` is missing there.

Every simulator run is stopped after 540 s and reported as FAIL naming the test it was on. A simulator runtime that
is not installed makes that part NOT RUN, never PASS. Each part prints `polar-waveglass-regression <part>: PASS`,
`... FAIL (exit N; first failing: <name>)` or `... NOT RUN (<reason>)`; then `polar-waveglass-regression: PASS|FAIL`.
Exit code 0 only when every part that should run ran and passed. Never names a physical device. Standard library
only; this file holds only the settings, the runner is `scripts/experience_regression.py`.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import experience_regression as shared  # noqa: E402
from experience_regression import (  # noqa: E402,F401  (re-exported for the script tests)
    Settings, SimulatorRun, first_failing, last_started, missing_runtime, tee_run)

ROOT = Path(__file__).resolve().parent.parent

# The settings (`Settings.for_game`, lift L10 of R03-G04-09); no presenter run and no package part until R03-G09-10.
SETTINGS = Settings.for_game(
    "PolarWaveglass", "polar-waveglass",
    ("Guide", "Input", "LitStill", "LookParity", "PersistenceStill", "Still", "Session"),
    parts=("host", "sim27", "sim26", "memory", "stills"),
    description=__doc__,
)


def commands(root: Path = ROOT) -> list[tuple[str, list[list[str]]]]:
    """The parts in run order, each as (name, [argv, ...]); every argv runs from the repository root."""
    return shared.commands(SETTINGS, root)


def main(argv: list[str] | None = None, root: Path = ROOT, run=tee_run) -> int:
    """The Polar Waveglass regression: the shared runner with SETTINGS."""
    return shared.main(SETTINGS, argv, root, run)


if __name__ == "__main__":
    sys.exit(main())
