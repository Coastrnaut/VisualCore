# Quickstart: R03-G22-01 validation

1. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` — ten
   fixed levels round-trip with their pinned fingerprints, at least one refusal per reason code, layer ids, the action
   script, lit points, stars and judgements against the independent evaluation, undo and restart, certification of
   `r03-g22-fx-small` (768 settings, one solving, 4 edits away by 24 sequences), the constraint form against brute
   force and `ProductSearch`, and the three counterexamples reported exactly as the spec writes them.
2. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing MoireObservatoryCoreTests` and the same with `sim-26.5`: the pins equal the host's.
3. API: `python3 scripts/check_public_api.py` passes unchanged (no VisualCore declaration added).
4. Documentation: `check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory/Core` passes.
