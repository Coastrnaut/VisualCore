# Quickstart: R03-G15-01 validation

1. Shared pieces: `swift test --package-path Packages/VisualCore --filter
   'CyclicProfileWeightedSumTests|GridPointDistanceTests'` — the weighted sum equals a plain loop for fixed and
   seeded terms (negative indices included), refuses an empty table, unequal lists and an overflow, and gives 0 for
   no terms; the distance is symmetric, 0 only for equal points, equals |Δx| + |Δy| + |Δz| on fixed and seeded points
   and gives nil on overflow.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests` — fixed
   levels round-trip, at least one refusal per reason code, dial ids, the action script, readouts against the
   independent evaluation, undo and restart, certification of `r03-g15-fx-small` (2,304 settings, one solution
   [27, 30], shortest 4 steps), the constraint form against brute force and `ProductSearch` (2,353 units of work), and
   the three counterexamples reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing InterferenceOrchardCoreTests` and the same with `sim-26.5`: the pinned fingerprints, readout hash and
   judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only the `weightedSum` and
   `manhattanDistance` lines added.
