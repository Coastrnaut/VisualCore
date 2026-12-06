# Quickstart: validating R03-G06-10

1. Shared host (only if research.md R2 lifts a piece): `swift test --package-path Packages/VisualCore --filter
   <the lift suites>` and the VisualCoreRendering / VisualCoreUI runs of any lifted presenter piece → pass.
2. Earlier games unchanged: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03
   --filter "HarmonicHelixScenario|RippleClockworkScenario|PrismSymphonyScenario|HarmonicArchipelagoScenario|
   ColorAlchemySpiresScenario"`, then
   `git diff --exit-code` on the five games' `scenario-manifest.json` → no difference; their presenter suites pass on
   sim-27.2 and sim-26.5 when an adoption touches them.
3. Locksmith scenarios: `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithScenario` →
   141 scenarios replayed twice; the committed manifest equals a regeneration.
4. Package manifests: `python3 scripts/check_package_manifest.py --experience r03-g06.gradient-locksmith` (and the
   five earlier games) → PASS.
5. Device rows: `python3 scripts/check_device_rows.py --experience r03-g06.gradient-locksmith` → PASS, 8 rows.
6. Presenter on simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
   GradientLocksmithExperienceTests/GradientLocksmithPresenterTests` (and FaultTests; then sim-26.5) → pass.
7. App: `xcodegen generate`, then `scripts/xcodebuild_app.py` build-for-testing and the chunks
   `GradientLocksmithCandidateTests`, `AppModelTests`, `GradientLocksmithUITests` on sim-27.2 → pass.
8. Runner plan: `python3 scripts/verify_experiences.py --only r03-g06.gradient-locksmith --dry-run` → 141
   scenarios, no content shortfall.
9. Regression command: `python3 scripts/gradient_locksmith_regression.py --only package` → PASS.
10. Expected non-results: a build without `-vcCandidates` lists the same experiences as before; the R03-G06 device
    gates stay pending.
