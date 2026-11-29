# Quickstart: R02-G25-03

Host: `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors` — adapter controls and
refusals (`r02-g25.not-whole`, `r02-g25.step`, `action.out-of-range`, the kernel's `r02-g25.action`, `r02-g25.budget`
and `r02-g25.stage`), digest purity under tier, time and crystal-fraction changes on 200 seeded snapshots, the crystal
fraction after a won commit, a failed commit, undo, `level.next`, reset and restore, the sky helper equal to the
kernel's pair reports, geometry finiteness, bounds and vertex limits for extreme levels at f = 0 and 1, painter's order,
the CPU reference, shader sources (uniform slots ≤ 16, no samplers, bounded loops, palette and material table equal to
Swift), scenario manifest (94 scenarios, 80 distinct acceptance levels, every certified action accepted, every illegal
one refused with its code). The kernel's existing tests (features 541 and 542) run unchanged in the same filter.
Simulator: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests` —
frames of levels 1, 21, 41, 61, 81 at each tier, at opening and after the witness plan's commit (f = 1), match the CPU
reference; forced shader failure shows the unlit fallback. App: `python3 scripts/release_check.py --only
app-build-for-testing-ios27 app-unit-ios27` — the candidate opens and is not available (run `xcodegen generate --spec
project.yml` first, after the `project.yml` change).

Evidence (gate R02-G25-03): `python3 scripts/migration_ledger.py run-check --gate R02-G25-03 --name <name> --
<command>`, names and commands:

| Name | Command |
|---|---|
| `baseline-host`, `host-full` | `swift test --package-path Packages/VisualCore` |
| `baseline-timing` | `env VC_TIMING_ASSERTS=1 swift test … VisualCore --filter '…'` (as R02-G25-02) |
| `baseline-round02-1`, `round02-host-1` | `… --filter 'VoxelOrigami\|…\|StarlightSurveyors'` (as R02-G25-02) |
| `baseline-round02-2`, `round02-host-2` | `… --filter 'MoonlitMechanism\|…\|BinaryGardens'` (as R02-G25-02) |
| `baseline-round02-3c`, `round02-host-3c` | `… --filter 'AuroraLoom\|…\|CelestialEclipseLab'` (as R02-G25-02) |
| `baseline-round02-3e`, `round02-host-3e` | `… --filter 'FacetedForge\|…\|MicroscopicAurora'` (as R02-G25-02) |
| `baseline-round02-3f`, `round02-host-3f` | `… --filter 'EchoCartographer\|…\|MushroomWeather'` (as R02-G25-02) |
| `host`, `host-2`, `host-3` … | `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors` |
| `sim-27`, `sim-27-2` … | `python3 scripts/xcodebuild_package.py … --only-testing StarlightSurveyorsExperienceTests` |
| `packages` | `python3 scripts/check_experience_packages.py` |
| `catalog-search` | `swift test … VisualCore --filter 'CatalogSearchTests\|RealCatalogTests\|RegistryReportTests'` |
| `app-unit` | `python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27` |
| `rendering-27`, `rendering-26` | `xcodebuild_package.py … VisualCoreRendering … sim-27.2` / `sim-26.5` |
| `experiences` | `xcodebuild_package.py --package Packages/ExperiencesCreative … --destination sim-27.2` |
| `reference-1` | `release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim …` |
| `reference-2` | `release_check.py --only reference-test-anglerendering-ios27 … projectm-reference-ios26` |
| `script-tests` | `python3 scripts/test_scripts.py` (alone, no run-check or tick meanwhile) |

The round02 chunks and baselines use R02-G25-02's filters (chunk 1 already holds `StarlightSurveyors`, which also
matches the new `StarlightSurveyorsExperienceTests`, empty on the host); the full filters and the elided `…` parts are
those of `.autonomy/migration/checks/R02-G25-02.*.json`. The baselines run once on the recorded R02-G25-02 commit; no
rerun on an unchanged commit. CI half b of `round02-host-tests` already filters `StarlightSurveyors`; no workflow
edit.
