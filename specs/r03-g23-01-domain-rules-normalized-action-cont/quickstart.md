# Quickstart: R03-G23-01 validation

1. Shared ray query: `swift test --package-path Packages/VisualCore --filter HalfSpaceRayTests` — slack signs,
   corner and edge ties, planes facing away, fail-closed ranges and the brute-force comparison over a bevelled
   octagon.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` — ten fixed
   levels round-trip with their pinned fingerprints, at least one refusal per reason code, source ids, the action
   script, exits, auroras and judgements against the independent evaluation, undo and restart, certification of
   `r03-g23-fx-small` (5,760 settings, two solving, 4 edits away by 24 sequences each), the constraint form against
   brute force and `ProductSearch`, and the three counterexamples reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing AuroraGeodeCoreTests` and the same with `sim-26.5`: the pins equal the host's.
4. API: `python3 scripts/check_public_api.py --update`, then `python3 scripts/check_public_api.py` passes with the
   three new `HalfSpace` members and two limits; `python3 scripts/check_documented_api.py` passes.
5. VisualCore once on the changed sources: `swift test --package-path Packages/VisualCore`; the seven-step reference
   regression in two chunks (`python3 scripts/release_check.py --only reference-engine-xcframework
   reference-build-projectm-ios-sim reference-clean`, then after the owner step `--only
   reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
   projectm-reference-ios26`).
6. Documentation: `check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode/Core` passes.
