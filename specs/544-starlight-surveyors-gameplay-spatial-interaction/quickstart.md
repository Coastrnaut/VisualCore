# Quickstart: R02-G25-04

Host: `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors` — expected: every
StarlightSurveyors test passes, each under 10 s: picker, sweep and pinch readers against an independent computation
(500 cases from seed 2_544 over certified levels of every difficulty band with 1, 2 and 3 turnable gimbals, orbits
within bounds including the four corners, aspects 0.4 … 2.5); the controller (500 scripted taps, presses, drags and
pinches against independent actions and inspected targets; every refusal path named; second and third fingers,
cancels, net-zero sweeps and pinches and every stage outside playing send nothing); orbit fit with ≥ 5 % margin at
aspects 0.4 … 2.5 and the authored orbit equal to feature 543's camera; previews equal to the kernel's report on the
changed play (200 cases); digest unchanged by orbit, previews, grab and inspection; all 100 witnesses won through panel
actions (10 tests of 10 levels); feature 543's tests unchanged.

Simulator: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests` —
expected: exit 0 with the 12 gesture wiring cases (ring drag turns, refused drag explained and logged, pinch zoom, dial
tap, pip lock and unlock, star inspect, press preview and release, orbit and double-tap reset, finished play sends
nothing, Inspect buttons, Inspect: none, Reset view) and the existing identity, fallback, render and tier tests.

Evidence (gate R02-G25-04; `python3 scripts/migration_ledger.py run-check --gate R02-G25-04 --name <check> --
<command>`, read `exit=` before ticking):

| Check | Command |
|---|---|
| `baseline-host`, `host-full` | `swift test --package-path Packages/VisualCore` |
| `baseline-timing` | `env VC_TIMING_ASSERTS=1 swift test --package-path Packages/VisualCore --filter '…'` |
| `baseline-round02-1`, `round02-host-1` | round02 chunk 1 (filter below) |
| `baseline-round02-2`, `-3c`, `-3e`, `-3f` | round02 chunks 2, 3c, 3e, 3f (R02-G25-03's filters, unchanged) |
| `round02-host-2`, `-3c`, `-3e`, `-3f` | the same chunks after the change |
| `host` … `host-4` | `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors` |
| `sim-27` | the simulator command above |
| `rendering-27`, `rendering-26` | `xcodebuild_package.py` on `Packages/VisualCoreRendering`, sim-27.2 / sim-26.5 |
| `experiences` | `xcodebuild_package.py` on `Packages/ExperiencesCreative`, sim-27.2 |
| `reference-1`, `reference-2` | `python3 scripts/release_check.py --only …` (the two reference chunks) |
| `script-tests` (alone) | `python3 scripts/test_scripts.py` |

Full commands, exactly as recorded for R02-G25-03 (`.autonomy/migration/checks/R02-G25-03.*.json`):

```text
swift test --package-path Packages/ExperiencesRound02 \
  --filter 'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors'
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
  --scheme VisualCoreRendering-Package --destination sim-27.2 --action test        # sim-26.5 for rendering-26
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesCreative \
  --scheme ExperiencesCreative-Package --destination sim-27.2 --action test
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim \
  reference-clean
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 \
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```

Every check: exit 0. Not needed: `app-unit`, `catalog-search`, `packages` (no registration, catalog or app change).
