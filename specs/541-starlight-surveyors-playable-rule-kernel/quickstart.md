# Quickstart: R02-G25-01

## Run the kernel's tests

`swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors` — every one of the 19 table
entries within 0.5 of 16384·sin (the only use of platform trigonometry) and |sin² + cos² − 16384²| ≤ 23,171 for all 72
angles; pose (0, 0, 0) giving exactly 16384·I and c = w; bases, camera coordinates, near-plane verdicts, projections,
residuals, errors and outcomes agreeing with an independent reimplementation on 500 seeded runs; rounding half away
from zero on both signs; 500 seeded constructed levels whose known pose sequence wins when locked and committed;
`viewport` (not projected; the x edge before the y edge, with the overshoot), `aperture`, `glare` and `unfinished`
failures named with the checkpoint, star, lens and value, in the judge order locked checkpoints → pairs → glare →
unfinished; one unit of the compared integer either side of the near depth (d = near vs near + 1), the viewport edge
(q·|c| = 4d vs 4d + 1), a lens rim (N = (d·r)² vs (d·r)² + 1) and a bright star either side of a lens in use; x and z
wrapping at 71 → 0 and 0 → 71, y refused at ±17; refusals with reason codes `r02-g25.*` (axis not turnable, range,
zoom end, lock with all locked, unlock with none, budget for turn and zoom only, stage, stale); lock, unlock and commit
with the budget spent; undo (including from failed), redo and replay fingerprints on 500 seeded traces; stored-form
round trips and refusals (damaged, edited, newer, a tuple of the wrong length, an invalid value, two stars on one ray, a
lens leaving the viewport, equal lenses, a non-designated star in a pair, a lens with two pairs on one checkpoint, an
unrequired designated star, a start pose that already wins); the puzzle's move order and its agreement with the play;
and the nine invariant tests; each test under 10 s.

## Evidence (gate R02-G25-01)

Every check runs in the foreground through
`python3 scripts/migration_ledger.py run-check --gate R02-G25-01 --name <check> -- <command>` (never a scratchpad
path; recorded only after every agent has reported; read `exit=` before ticking):

Each command below follows `-- ` in that line (long commands continue with `\`):

```text
baseline-host        swift test --package-path Packages/VisualCore
baseline-timing      env VC_TIMING_ASSERTS=1 swift test --package-path Packages/VisualCore --filter \
                     'aMeshAtTheBudgetBuildsAndValidates|analysisTimingLevelZeroMeanBelowBudget|'\
'wholeRunForTheSampleTakesLessThanTenSeconds|aPreparationOverItsLimitTimesOut|aCancelledPreparationEndsWithinOneSecond'
baseline-round02-1, -2, -3c, -3e, -3f
                     the five round-two filters as at R02-G24-10 (round02-host-1 … -3f below, chunk 1
                     without StarlightSurveyors), on the committed tree before the targets exist
host … host-5        swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors   (one per task)
round02-host-1       swift test --package-path Packages/ExperiencesRound02 \
                     --filter 'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors'
round02-host-2       swift test --package-path Packages/ExperiencesRound02 \
                     --filter 'MoonlitMechanism|AcousticConstellator|HarmonicBridges|BinaryGardens'
round02-host-3c      swift test --package-path Packages/ExperiencesRound02 --filter \
                     'AuroraLoom|LissajousLabyrinth|HueCompass|WaveKnotKeeper|ChronoConstellator|AmethystEscape|'\
'CelestialEclipseLab'
round02-host-3e      swift test --package-path Packages/ExperiencesRound02 \
                     --filter 'FacetedForge|NocturneGarden|BackwardsAurora|MicroscopicAurora'
round02-host-3f      swift test --package-path Packages/ExperiencesRound02 \
                     --filter 'EchoCartographer|ColorfallCanyons|StarlitCartouche|ApsidesWorkshop|MushroomWeather'
rendering-27         python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
                     --scheme VisualCoreRendering-Package --destination sim-27.2 --action test
rendering-26         the same with --destination sim-26.5
experiences          python3 scripts/xcodebuild_package.py --package Packages/ExperiencesCreative \
                     --scheme ExperiencesCreative-Package --destination sim-27.2 --action test
host-full            swift test --package-path Packages/VisualCore
reference-1          python3 scripts/release_check.py --only reference-engine-xcframework \
                     reference-build-projectm-ios-sim reference-clean
reference-2          python3 scripts/release_check.py --only reference-test-anglerendering-ios27 \
                     reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
script-tests         python3 scripts/test_scripts.py   (run alone: no run-check or tick meanwhile)
```

The filters are the exact strings recorded in `.autonomy/migration/checks/R02-G24-10.*.json` (the split filter strings
join without spaces). The two reference chunks together are the seven-step ProjectM reference
regression (SC-R02G2501-006). Measured at R02-G24-10 (local): round02-host-1 163.2 s, -2 85.6 s, -3c 134.4 s,
-3e 202.3 s, -3f 152.3 s, script-tests 284.5 s; at R02-G24-01: experiences 370.6 s; all under the 540 s limit.

## CI

`.github/workflows/ci.yml`, job `round02-host-tests`, matrix `group: b`: the filter gains `|StarlightSurveyors` after
`CrystalQuarry`; half a is unchanged. Check a run with `gh run list` between steps, never by watching a queued run.
