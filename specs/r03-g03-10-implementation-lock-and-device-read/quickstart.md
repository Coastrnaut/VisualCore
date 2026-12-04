# Quickstart: validating R03-G03-10

1. Shared host: `swift test --package-path Packages/VisualCore --filter ArchivedScenarioBuilder` → pass.
2. Earlier games unchanged: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03
   --filter "HarmonicHelixScenario|RippleClockworkScenario"`, then `git diff --exit-code` on both games'
   `scenario-manifest.json` → no difference.
3. Prism scenarios: `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyScenario` → 141
   scenarios replayed twice; the committed manifest equals a regeneration.
4. Package manifests: `python3 scripts/check_package_manifest.py --experience r03-g03.prism-symphony` (and the two
   earlier games) → PASS.
5. Device rows: `python3 scripts/check_device_rows.py --experience r03-g03.prism-symphony` → PASS, 8 rows.
6. Presenter on simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
   PrismSymphonyExperienceTests/PrismSymphonyPresenterTests` (and FaultTests; then sim-26.5) → pass.
7. App: `xcodegen generate`, then `scripts/xcodebuild_app.py` build-for-testing and the chunks
   `PrismSymphonyCandidateTests`, `AppModelTests`, `PrismSymphonyUITests` on sim-27.2 → pass.
8. Runner plan: `python3 scripts/verify_experiences.py --only r03-g03.prism-symphony --dry-run` → 141 scenarios, no
   content shortfall.
9. Expected non-results: a build without `-vcCandidates` lists the same experiences as before; DEV1/2/3-R03-G03 stay
   pending.
