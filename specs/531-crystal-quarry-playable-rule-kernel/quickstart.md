# Quickstart: R02-G24-01

## Run the kernel's tests

`swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry` — commits agree with an independent
reimplementation of the rock on 500 seeded runs (every chunk membership, piece, cut cost, energy, exposure, support,
seam count and outcome); known plans win when committed; `energy`, `gem` (a split across a critical seam, a lift of a
critical node), `collapse` and `buried` failures named with the step, the place and the value, in the judge order
splits (energy, then seam) → lifts → support → exposure; a split cost one unit either side of the energy left, a cut
one cell either side of a critical seam and a lift one piece either side of collapse; equal squared distances broken by
the lower seed index, every plane direction's side rule at its first and last offset, a disconnected split side kept as
one piece, a node on row 0 exposed from the start and a node in a lifted piece removed; refusals with reason codes
`r02-g24.*` (plane not in the set, already selected, one direction, off the lattice, bedrock, lifted, empty side,
repeated split, unsplit under a lift, nothing to remove, budget, stage, stale); undo (including from failed), redo and
replay fingerprints on 500 seeded traces; stored-form round trips and refusals (damaged, edited, newer, an invalid
value, a disconnected chunk, bedrock off the bed, every target exposed at load, no plane crossing a chunk) and the nine
invariant tests; each test under 10 s.

## Evidence (gate R02-G24-01)

Every check runs in the foreground through
`python3 scripts/migration_ledger.py run-check --gate R02-G24-01 --name <check> -- <command>` (never a scratchpad
path; recorded only after every agent has reported; read `exit=` before ticking):

| Check | Command |
|---|---|
| `baseline-host` | `swift test --package-path Packages/VisualCore` |
| `baseline-timing` | `env VC_TIMING_ASSERTS=1 swift test --package-path Packages/VisualCore --filter 'aMeshAtTheBudgetBuildsAndValidates\|analysisTimingLevelZeroMeanBelowBudget\|wholeRunForTheSampleTakesLessThanTenSeconds\|aPreparationOverItsLimitTimesOut\|aCancelledPreparationEndsWithinOneSecond'` |
| `baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` | the five round-two filters as at R02-G23-10 (below, without `CrystalQuarry`) |
| `host` … `host-5` | `swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry` (one per task) |
| `round02-host-1` | `swift test --package-path Packages/ExperiencesRound02 --filter 'VoxelOrigami\|MyceliumArchitect\|ErosionPainter\|CrystalQuarry'` (gains CrystalQuarry) |
| `round02-host-2` | `swift test --package-path Packages/ExperiencesRound02 --filter 'MoonlitMechanism\|AcousticConstellator\|HarmonicBridges\|BinaryGardens'` |
| `round02-host-3c` | `swift test --package-path Packages/ExperiencesRound02 --filter 'AuroraLoom\|LissajousLabyrinth\|HueCompass\|WaveKnotKeeper\|ChronoConstellator\|AmethystEscape\|CelestialEclipseLab'` |
| `round02-host-3e` | `swift test --package-path Packages/ExperiencesRound02 --filter 'FacetedForge\|NocturneGarden\|BackwardsAurora\|MicroscopicAurora'` |
| `round02-host-3f` | `swift test --package-path Packages/ExperiencesRound02 --filter 'EchoCartographer\|ColorfallCanyons\|StarlitCartouche\|ApsidesWorkshop\|MushroomWeather'` |
| `rendering-27`, `rendering-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2` (`sim-26.5`) `--action test` |
| `experiences` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesCreative --scheme ExperiencesCreative-Package --destination sim-27.2 --action test` |
| `host-full` | `swift test --package-path Packages/VisualCore` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `script-tests` | `python3 scripts/test_scripts.py` (run alone: no run-check or tick meanwhile) |

The two reference chunks together are the seven-step ProjectM reference regression (SC-R02G2401-006).

## CI

`.github/workflows/ci.yml`, job `round02-host-tests`, matrix `group: b`: the filter gains `|CrystalQuarry` after
`ErosionPainter`; half a is unchanged. Check a run with `gh run list` between steps, never by watching a queued run.
