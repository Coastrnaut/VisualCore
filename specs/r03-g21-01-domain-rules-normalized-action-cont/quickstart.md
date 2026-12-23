# Quickstart: R03-G21-01 validation

1. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests` — ten fixed
   levels round-trip with their pinned fingerprints, at least one refusal per reason code, slot and flower ids, the
   action script, runs and judgements against the independent evaluation, undo and restart, certification of
   `r03-g21-fx-small` (4,096 loops, 68 syncing, the nearest 3 edits away by 6 sequences, the only one within 3), the
   constraint form against brute force and `ProductSearch`, and the three counterexamples reported exactly as the
   spec writes them.
2. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing PhaseGardenCoreTests` and the same with `sim-26.5`: the pins equal the host's.
3. API: `python3 scripts/check_public_api.py` passes unchanged (no VisualCore declaration added).
4. Documentation: `check_documented_api.py --sources Packages/ExperiencesRound03/PhaseGarden/Core` passes.
