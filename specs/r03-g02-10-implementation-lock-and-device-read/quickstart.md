# Quickstart: validating R03-G02-10

1. Shared host: `swift test --package-path Packages/VisualCore --filter "ArchivedScenarioPlan|ScenarioScript"` → pass.
2. Helix unchanged: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03 --filter
   HarmonicHelixScenario`, then `git diff --exit-code Packages/ExperiencesRound03/HarmonicHelix/scenario-manifest.json`
   → no difference.
3. Ripple scenarios: `swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkScenario` → 141
   scenarios replayed twice; the committed manifest equals a regeneration.
4. Package manifests: `python3 scripts/check_package_manifest.py --experience r03-g02.ripple-clockwork` (and
   `r03-g01.harmonic-helix`) → PASS.
5. Device rows: `python3 scripts/check_device_rows.py --experience r03-g02.ripple-clockwork` → PASS, 8 rows.
6. Presenter on simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
   RippleClockworkExperienceTests/RippleClockworkPresenterTests` (and FaultTests; then sim-26.5) → pass.
7. App: `xcodegen generate`, then `scripts/xcodebuild_app.py` build-for-testing and the chunks
   `RippleClockworkCandidateTests`, `AppModelTests`, `RippleClockworkUITests` on sim-27.2 → pass.
8. Runner plan: `python3 scripts/verify_experiences.py --only r03-g02.ripple-clockwork --dry-run` → 141 scenarios,
   no content shortfall.
9. Expected non-results: a build without `-vcCandidates` lists the same experiences as before; DEV1/2/3-R03-G02 stay
   pending.
