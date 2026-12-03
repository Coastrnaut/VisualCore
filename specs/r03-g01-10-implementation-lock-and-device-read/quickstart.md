# Quickstart: validating R03-G01-10

1. Host scenarios: `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixScenario` → all pass,
   141 scenarios replayed twice; the committed manifest equals a regeneration.
2. Package manifest: `python3 scripts/check_package_manifest.py --experience r03-g01.harmonic-helix` → PASS.
3. Device rows: `python3 scripts/check_device_rows.py --experience r03-g01.harmonic-helix` → PASS, 8 rows.
4. Presenter on simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
   HarmonicHelixExperienceTests/HarmonicHelixPresenterTests` (and FaultTests; then sim-26.5) → pass.
5. App: `xcodegen generate`, then `scripts/xcodebuild_app.py` build-for-testing and the chunks
   `HarmonicHelixCandidateTests`, `AppModelTests`, `HarmonicHelixUITests` on sim-27.2 → pass.
6. Runner plan: `python3 scripts/verify_experiences.py --only r03-g01.harmonic-helix --dry-run` → 141 scenarios,
   no content shortfall.
7. Expected non-results: the launcher of a build without `-vcCandidates` shows 50 experiences; DEV1/2/3-R03-G01 stay
   pending.
