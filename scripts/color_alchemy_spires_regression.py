#!/usr/bin/env python3
"""Color Alchemy Spires regression, one local command (feature R03-G05-09, task T-R03G0509-025, User Story 5;
FR-R03G0509-011; research D8): runs the host, iOS 27.2, iOS 26.5, memory, stills and package parts of the Color
Alchemy Spires regression and prints one summary line per part (the presenter run and the package part: R03-G05-10,
task T-R03G0510-022).

  python3 scripts/color_alchemy_spires_regression.py                    # host, sim27, sim26, memory, stills, package
  python3 scripts/color_alchemy_spires_regression.py --only host        # one part (or several: --only host stills)
  python3 scripts/color_alchemy_spires_regression.py --skip-simulator   # host, stills and package only
  python3 scripts/color_alchemy_spires_regression.py --dry-run          # print the planned commands, run nothing

Parts, in run order:

- host: `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpires`.
- sim27 / sim26: `scripts/xcodebuild_package.py --action test` on `sim-27.2` / `sim-26.5`, in three runs. The first runs
  ColorAlchemySpiresExperienceTests/ColorAlchemySpiresGoldenFrameTests alone with `TEST_RUNNER_VC_WRITE_STILLS`
  naming `docs/apps/color-alchemy-spires/stills-golden/ios27` (`ios26`), so the golden stills, and only they, land
  there. The second runs ColorAlchemySpiresCoreTests, ColorAlchemySpiresSceneTests and every other
  ColorAlchemySpiresExperienceTests suite except the memory suites. The third runs ColorAlchemySpiresPresenterTests
  and ColorAlchemySpiresFaultTests (R03-G05-10) in a process of their own. The part passes only when all three runs
  pass.
- memory: ColorAlchemySpiresExperienceTests/ColorAlchemySpiresMemoryTests and ColorAlchemySpiresPresenterMemoryTests
  on `sim-27.2` with
  `TEST_RUNNER_COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED=1` (the footprint bound applies only in a process of its own).
- stills: `scripts/compare_stills.py --dir docs/apps/color-alchemy-spires/stills-golden` (every channel within
  2/255); NOT RUN when `ios27` or `ios26` is missing there.
- package: `scripts/check_package_manifest.py --experience r03-g05.color-alchemy-spires` (sha256 of every tracked
  file of the six target folders and the scenario manifest, the curriculum digest and the eleven shader pins).

Every simulator run is stopped after 540 s and reported as FAIL naming the test it was on. A simulator runtime that
is not installed makes that part NOT RUN, never PASS. Each part prints `color-alchemy-spires-regression <part>: PASS`,
`... FAIL (exit N; first failing: <name>)` or `... NOT RUN (<reason>)`; then `color-alchemy-spires-regression:
PASS|FAIL`. Exit code 0 only when every part that should run ran and passed. Never names a physical device. Standard
library only; this file holds only the settings, the runner is `scripts/experience_regression.py`.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import experience_regression as shared  # noqa: E402
from experience_regression import (  # noqa: E402,F401  (re-exported for the script tests)
    Settings, SimulatorRun, first_failing, last_started, missing_runtime, tee_run)

ROOT = Path(__file__).resolve().parent.parent

# The settings (`Settings.for_game`, lift L10 of R03-G04-09); the presenter run and the package part: R03-G05-10.
SETTINGS = Settings.for_game(
    "ColorAlchemySpires", "color-alchemy-spires",
    ("Guide", "Input", "LitStill", "LookParity", "PersistenceStill", "Still", "Session"),
    extra_runs=(("Presenter", "Fault"),),
    memory_suites=("Memory", "PresenterMemory"),
    experience="r03-g05.color-alchemy-spires",
    description=__doc__,
)


def commands(root: Path = ROOT) -> list[tuple[str, list[list[str]]]]:
    """The parts in run order, each as (name, [argv, ...]); every argv runs from the repository root."""
    return shared.commands(SETTINGS, root)


def main(argv: list[str] | None = None, root: Path = ROOT, run=tee_run) -> int:
    """The Color Alchemy Spires regression: the shared runner with SETTINGS."""
    return shared.main(SETTINGS, argv, root, run)


if __name__ == "__main__":
    sys.exit(main())
