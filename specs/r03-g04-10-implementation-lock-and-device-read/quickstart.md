# Quickstart: validating R03-G04-10

1. Shared host: `swift test --package-path Packages/VisualCore --filter
   "SchemaOneExample|BackdropFrameProbes|ArchivedScenarioBuilder|TierSnapshotCache|PuzzleCoreParts|PuzzleSummaryText"` and the
   VisualCoreRendering / VisualCoreUI host or simulator runs of the lifted presenter pieces → pass.
2. Earlier games unchanged: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03
   --filter "HarmonicHelixScenario|RippleClockworkScenario|PrismSymphonyScenario"`, then `git diff --exit-code` on
   the three games' `scenario-manifest.json` → no difference; their presenter suites pass on sim-27.2 and sim-26.5.
3. Archipelago scenarios: `swift test --package-path Packages/ExperiencesRound03 --filter
   HarmonicArchipelagoScenario` → 141 scenarios replayed twice; the committed manifest equals a regeneration.
4. Package manifests: `python3 scripts/check_package_manifest.py --experience r03-g04.harmonic-archipelago` (and the
   three earlier games) → PASS.
5. Device rows: `python3 scripts/check_device_rows.py --experience r03-g04.harmonic-archipelago` → PASS, 8 rows.
6. Presenter on simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
   HarmonicArchipelagoExperienceTests/HarmonicArchipelagoPresenterTests` (and FaultTests; then sim-26.5) → pass.
7. App: `xcodegen generate`, then `scripts/xcodebuild_app.py` build-for-testing and the chunks
   `HarmonicArchipelagoCandidateTests`, `AppModelTests`, `HarmonicArchipelagoUITests` on sim-27.2 → pass.
8. Runner plan: `python3 scripts/verify_experiences.py --only r03-g04.harmonic-archipelago --dry-run` → 141
   scenarios, no content shortfall.
9. Regression command: `python3 scripts/harmonic_archipelago_regression.py --only package` → PASS.
10. Expected non-results: a build without `-vcCandidates` lists the same experiences as before; DEV1/2/3-R03-G04 stay
    pending.
