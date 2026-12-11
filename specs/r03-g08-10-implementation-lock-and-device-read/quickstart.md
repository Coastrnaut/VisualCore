# Quickstart: validating R03-G08-10 (2026-12-11)

1. Shared lifts: `swift test --package-path Packages/VisualCore --filter
   'ArchivedScenarioChecks|ScenarioScriptOrder|ScenarioScriptPairs'` and the C3 suite on sim-27.2
   (`scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
   --destination sim-27.2 --action test --only-testing VisualCoreExperienceHostTests/PresenterChecksWinTests`) → pass.
2. Earlier games unchanged: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03
   --filter <SEVEN>`, where `<SEVEN>` is one string without spaces joining `HarmonicHelixScenario`,
   `RippleClockworkScenario`, `PrismSymphonyScenario`, `HarmonicArchipelagoScenario`, `ColorAlchemySpiresScenario`,
   `GradientLocksmithScenario` and `BesselFountainScenario` with `|`; then `git diff --exit-code` on the seven
   `scenario-manifest.json` → no difference; Locksmith's and Fountain's presenter and fault suites pass on
   sim-27.2 and sim-26.5 with the same probes.
3. Phase Prism scenarios: `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismScenario` → 141
   scenarios replayed twice; the committed manifest equals a regeneration; the schema-one example restores to a fresh
   opening.
4. Package manifests: `python3 scripts/check_package_manifest.py --experience r03-g08.phase-prism` (and the seven
   earlier games) → PASS.
5. Device rows: `python3 scripts/check_device_rows.py --experience r03-g08.phase-prism` → PASS, 8 rows.
6. Presenter on simulators: `python3 scripts/phase_prism_regression.py --only sim27`, then `--only sim26` and
   `--only memory` → PASS.
7. App: `xcodegen generate`, then `scripts/xcodebuild_app.py --scheme VisualCore --runtime 27.2 --kind phone --action
   build-for-testing` and the `test-without-building` chunks `VisualCoreTests/PhasePrismCandidateTests
   VisualCoreTests/AppModelTests` and `VisualCoreUITests/PhasePrismUITests` → pass; the catalog suites with
   `swift test --package-path Packages/VisualCore --filter Catalog` → pass; `python3 scripts/build_catalog.py --check`
   last → pass.
8. Runner plan: `python3 scripts/verify_experiences.py --only r03-g08.phase-prism --dry-run` → 141 scenarios, no
   content shortfall.
9. Regression command: `python3 scripts/phase_prism_regression.py --only package` → PASS.
10. Expected non-results: a build without `-vcCandidates` lists the same experiences as before; the R03-G08 device
    gates stay pending; no file claims a device result.
