# Quickstart: R03-G24-01 validation

1. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` — ten
   fixed levels round-trip with their pinned fingerprints, at least one refusal per reason code, dial ids, the action
   script, frames and judgements against the independent growth, undo and restart, certification of
   `r03-g24-fx-small` (729 rules, one solving, 4 edits away by 24 sequences), the constraint form against brute force
   and `ProductSearch`, and the three counterexamples reported exactly as the spec writes them.
2. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing SnowflakeFoundryCoreTests` and the same with `sim-26.5`: the pins equal the host's.
3. Documentation: `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SnowflakeFoundry/Core`
   passes.
4. CI mirror: `swift test --package-path Packages/ExperiencesRound03 --filter` with the round-three group c filter
   ending `|AuroraGeode|SnowflakeFoundry` passes.
