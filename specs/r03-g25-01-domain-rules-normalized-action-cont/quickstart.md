# Quickstart: R03-G25-01 validation

1. Shared cell: `swift test --package-path Packages/VisualCore --filter HexCellTests` — text, row-major order, six
   sixth-turns give the cell back, distance, the six directions, rings of 1, 6, 12 and 18 cells; then
   `python3 scripts/check_public_api.py` passes with only the `HexCell` declarations added.
2. Snowflake Foundry on the alias: `swift test --package-path Packages/ExperiencesRound03 --filter
   SnowflakeFoundryCoreTests` — its 71 tests and 22 pins unchanged.
3. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` — ten fixed
   levels round-trip with their pinned fingerprints, at least one refusal per reason code, ring ids, the action
   script, keys and judgements against the independent placement, undo and restart, certification of
   `r03-g25-fx-small` (1,080 states, one solving, 4 edits away by 12 sequences), the constraint form against brute
   force and `ProductSearch`, and the three counterexamples reported exactly as the spec writes them.
4. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing GeodeLocksmithCoreTests` and the same with `sim-26.5`: the pins equal the host's.
5. Documentation: `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/GeodeLocksmith/Core
   Packages/VisualCore/Sources/VisualCoreMath/HexCell.swift` passes.
6. CI mirror: `swift test --package-path Packages/ExperiencesRound03 --filter` with the round-three group c filter
   ending `|SnowflakeFoundry|GeodeLocksmith` passes; the VisualCore host run (`baseline-host`) and the reference
   regression chunks (`reference-1`; `reference-2` after the owner step).
