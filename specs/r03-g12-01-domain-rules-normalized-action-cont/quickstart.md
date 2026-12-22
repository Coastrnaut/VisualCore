# Quickstart: R03-G12-01 validation

1. Shared pieces: `swift test --package-path Packages/VisualCore --filter 'TileArrangementsTests|CellGridRegionTests'`
   — the count equals brute-force enumeration of distinct permutations for every multiset of up to 8 items over 3
   values, nil exactly above the limit (including counts beyond `Int` range such as 36 distinct items), and region
   connectivity equals a brute-force flood over every subset of the 2 × 2, 2 × 3 and 3 × 3 grids (empty and
   outside-grid sets are not connected).
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests` — fixed
   levels round-trip, at least one refusal per reason code, square ids, the action script, waves against the
   independent evaluation, undo and restart, certification of `r03-g12-fx-small` (720 arrangements, one solution,
   the only shortest witness of 4 swaps), the prefix form against brute force, the refutation of counterexample 1,
   and counterexamples 2 and 3 reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing NeonMosaicRouteCoreTests` and the same with `sim-26.5`: the pinned fingerprints, readout hash and
   judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only `TileArrangements` and
   `CellGrid.isConnected` lines added.
