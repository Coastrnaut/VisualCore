# Quickstart: validating R03-G09-10 (2026-12-22)

Every command runs from the repository root, in its own foreground call (never a trailing `&`), under 540 s.

1. Shared lifts: `swift test --package-path Packages/VisualCore --filter
   'ScenarioScriptOpen|ArchivedScenarioChecksOpen|ArchivedScenarioChecks|ScenarioScriptOrder|ScenarioScriptPairs'`
   → pass.
2. Phase Prism adopts D1 … D3: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03
   --filter PhasePrismScenario`, then `git diff --exit-code --
   Packages/ExperiencesRound03/PhasePrism/scenario-manifest.json` → no difference; its presenter and fault suites pass
   on sim-27.2 and sim-26.5 with the same probes.
3. Earlier games unchanged: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03
   --filter <EIGHT>`, where `<EIGHT>` is one string without spaces joining `HarmonicHelixScenario`,
   `RippleClockworkScenario`, `PrismSymphonyScenario`, `HarmonicArchipelagoScenario`, `ColorAlchemySpiresScenario`,
   `GradientLocksmithScenario`, `BesselFountainScenario` and `PhasePrismScenario` with `|`; then `git diff
   --exit-code` on the eight `scenario-manifest.json` → no difference.
4. Polar Waveglass scenarios: `swift test --package-path Packages/ExperiencesRound03 --filter
   PolarWaveglassScenario` → 141 scenarios replayed twice; the committed manifest equals a regeneration; the
   schema-one example restores to a fresh opening.
5. Package manifests: `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` (and the eight
   earlier games) → PASS.
6. Device rows: `python3 scripts/check_device_rows.py --experience r03-g09.polar-waveglass` → PASS, 8 rows.
7. Presenter on simulators: `python3 scripts/polar_waveglass_regression.py --only sim27`, then `--only sim26` and
   `--only memory` → PASS.
8. App: `xcodegen generate`, then `python3 scripts/xcodebuild_app.py --scheme VisualCore --runtime 27.2 --kind phone
   --action build-for-testing` and the `test-without-building` chunks `VisualCoreTests/PolarWaveglassCandidateTests
   VisualCoreTests/AppModelTests` (plus the eight adopters' `<Game>CandidateTests`), `VisualCoreUITests/
   PolarWaveglassUITests` (chunk `n9`) and the adopters' UI chunks `k4`, `l4`, `m4`, `n4` … `n8` → pass; the
   catalog suites with `swift test --package-path Packages/VisualCore --filter Catalog` → pass;
   `python3 scripts/build_catalog.py --check` last → pass.
9. Runner plan: `python3 scripts/verify_experiences.py --only r03-g09.polar-waveglass --runtime 27 --dry-run` →
   exit 0 with Polar Waveglass planned; `python3 scripts/verify_experiences.py --audits` → no content shortfall.
10. Regression command: `python3 scripts/polar_waveglass_regression.py --only package` → PASS.
11. Expected non-results: a build without `-vcCandidates` lists the same experiences as before; the R03-G09 device
    gates stay pending; no file claims a device result.
