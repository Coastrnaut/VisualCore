# Quickstart: R02-G25-05

Each command runs as `python3 scripts/migration_ledger.py run-check --gate R02-G25-05 --name <check> -- <command>`;
read `exit=` before ticking.

1. Host (`host-2`, `host-3`, `host-4`):
   `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`
   — exact hints win all 100 levels from the start with the certified turns and zooms; 200 seeded states get accepted
   hints (stuck only where a brute force finds no win), work ≤ 15,000; 500 seeded failures over depth, edge, aperture,
   glare and unfinished explained truly; tutorial steps, progress, stars, daily (100 consecutive days visit every
   level; 2026-11-29 → 89), practice, `r02-g25.locked` and `r02-g25.date`, 13 controls, digest v2 and the schema 1 → 2
   migration of every level; each test < 10 s locally.
2. Simulator (`sim-27`):
   `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package
   --destination sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests`
   — the tutorial, the three hint levels, a stale search never owning the hint, the failure explanation, band, goal,
   stars, modes and refusals in words in the panel.
3. Round-two host chunks (`round02-host-1`, `-2`, `-3c`, `-3e`, `-3f`; baselines `baseline-round02-*` before):
   `swift test --package-path Packages/ExperiencesRound02 --filter
   'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors'`;
   `--filter 'MoonlitMechanism|AcousticConstellator|HarmonicBridges|BinaryGardens'`;
   `--filter 'AuroraLoom|LissajousLabyrinth|HueCompass|WaveKnotKeeper|ChronoConstellator|AmethystEscape|
   CelestialEclipseLab'`; `--filter 'FacetedForge|NocturneGarden|BackwardsAurora|MicroscopicAurora'`;
   `--filter 'EchoCartographer|ColorfallCanyons|StarlitCartouche|ApsidesWorkshop|MushroomWeather'` — exit 0.
4. Baselines (`baseline-host`, `baseline-timing`): `swift test --package-path Packages/VisualCore`;
   `env VC_TIMING_ASSERTS=1 swift test --package-path Packages/VisualCore --filter '<names>'`, the names joined by `|`
   in this order (verbatim from `R02-G25-04.baseline-timing.json`): `aMeshAtTheBudgetBuildsAndValidates`,
   `analysisTimingLevelZeroMeanBelowBudget`, `wholeRunForTheSampleTakesLessThanTenSeconds`,
   `aPreparationOverItsLimitTimesOut`, `aCancelledPreparationEndsWithinOneSecond`.
5. Stage One: `rendering-27` / `rendering-26`: `python3 scripts/xcodebuild_package.py --package
   Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2` (`sim-26.5`) `--action
   test`; `experiences`: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesCreative --scheme
   ExperiencesCreative-Package --destination sim-27.2 --action test`; `host-full`: `swift test --package-path
   Packages/VisualCore`.
6. App (`app-unit`): `python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27` — schema 2
   accepted; no schema example required before X-R02-G25.
7. Reference (`reference-1`, `reference-2`): `python3 scripts/release_check.py --only reference-engine-xcframework
   reference-build-projectm-ios-sim reference-clean`; `python3 scripts/release_check.py --only
   reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
   projectm-reference-ios26` — 7 of 7.
8. Scripts, alone (`script-tests`): `python3 scripts/test_scripts.py` — exit 0.
