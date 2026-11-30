# Quickstart: R02-G25-07

Evidence: `python3 scripts/migration_ledger.py run-check --gate R02-G25-07 --name <check> -- <command>`; read
`exit=` before ticking a task.

1. Host (checks `host-2` … `host-3`): `swift test --package-path Packages/ExperiencesRound02 --filter
   StarlightSurveyors` — `winningTrace` leaves out undone turns, a lock taken back with its unlock and an undone failed
   commit; every edit kind dropped and counted; schema 3, digest v3, 17 controls, the replay and sound controls; every
   existing test passes apart from the named changed assertions; exit 0.
2. Host (check `host-4`): `swift test --package-path Packages/ExperiencesRound02 --filter
   StarlightSurveyorsPersistence` — 500 snapshot round trips (sound on and off, equal digests), 100 schema-1 and 100
   schema-2 migrations (results unverified, sound off), 200 honest and edited saves reconciled with the frontier
   unchanged, damaged and schema-4 payloads refused; seed 5_470; each test < 10 s (asserted locally only); exit 0.
3. Host (check `host-5`): `swift test --package-path Packages/ExperiencesRound02 --filter
   StarlightSurveyorsReplayCatalog` — every certified level won through the adapter with its witness actions, its
   stored trace equal to the witness actions (5 … 12) and replayed step by step on its witness fingerprints, progress
   unchanged by replay; exit 0.
4. Simulator (check `sim-27`): `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
   ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests` —
   replay through the port with the fingerprints action by action ending won, refusals during replay announced as
   "Stop the replay first.", the dropped-results announcement once, the saved sound choice applied on open; exit 0.
5. Round-two host chunks (checks `round02-host-1`, `round02-host-2`, `round02-host-3c`, `round02-host-3e`,
   `round02-host-3f`; baselines `baseline-round02-*` before T-002):
   `swift test --package-path Packages/ExperiencesRound02 --filter
   'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors'`, then the filters
   `'MoonlitMechanism|AcousticConstellator|HarmonicBridges|BinaryGardens'`,
   `'AuroraLoom|LissajousLabyrinth|HueCompass|WaveKnotKeeper|ChronoConstellator|AmethystEscape|CelestialEclipseLab'`,
   `'FacetedForge|NocturneGarden|BackwardsAurora|MicroscopicAurora'` and
   `'EchoCartographer|ColorfallCanyons|StarlitCartouche|ApsidesWorkshop|MushroomWeather'`; exit 0 each.
6. Baselines (checks `baseline-host`, `baseline-timing`): `swift test --package-path Packages/VisualCore`;
   `env VC_TIMING_ASSERTS=1 swift test --package-path Packages/VisualCore --filter '<names>'`, where `<names>` joins
   with `|`, in one argument and this order, `aMeshAtTheBudgetBuildsAndValidates`,
   `analysisTimingLevelZeroMeanBelowBudget`, `wholeRunForTheSampleTakesLessThanTenSeconds`,
   `aPreparationOverItsLimitTimesOut` and `aCancelledPreparationEndsWithinOneSecond` (the command of check
   `R02-G25-06.baseline-timing`); exit 0 each.
7. No Stage One breakage: `app-unit` `python3 scripts/release_check.py --only app-build-for-testing-ios27
   app-unit-ios27` (the schema changes); `experiences` `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesCreative --scheme ExperiencesCreative-Package --destination sim-27.2 --action test`;
   `host-full` `swift test --package-path Packages/VisualCore`; `rendering-26` and `rendering-27`
   `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
   --destination sim-26.5 --action test` (and `sim-27.2`); exit 0 each.
8. Reference regression, 7 of 7 in two chunks: `reference-1` `python3 scripts/release_check.py --only
   reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`; `reference-2` `python3
   scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26
   projectm-reference-ios27 projectm-reference-ios26`; exit 0 each.
9. Script tests alone (check `script-tests`, no run-check or tick meanwhile): `python3 scripts/test_scripts.py`;
   exit 0.
10. Device (after ImplementationLock-100): a save survives a real termination on D1–D3 (SC-R02G2507-007).
