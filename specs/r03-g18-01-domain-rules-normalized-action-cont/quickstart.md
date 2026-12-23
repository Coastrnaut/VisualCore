# Quickstart: R03-G18-01 validation

1. Shared piece: `swift test --package-path Packages/VisualCore --filter CyclicProfileTravelTests` —
   `travelIndex(waveNumber:distance:offset:)` equals k · d + o on a literal grid of small values and is nil exactly
   where the product or the sum overflows (`Int.max`, `Int.min` edges).
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests` — fixed
   levels round-trip, at least one refusal per reason code, source ids, the action script, readouts against the
   independent evaluation, undo and restart, certification of `r03-g18-fx-small` (3,264 reachable states, one woven
   state, shortest 4 steps by 6 sequences), the constraint form against brute force and `ProductSearch` (253 units of
   work, one solution [9, 8, 0]), and the three counterexamples reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing WavefrontWeaverCoreTests` and the same with `sim-26.5`: the pinned fingerprints, readout hash and
   judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only the `CyclicProfile.travelIndex` line
   added.
