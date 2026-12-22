# Quickstart: R03-G10-01 validation

1. Shared sampling: `swift test --package-path Packages/VisualCore --filter IntervalModesTests` — the 48-entry table
   equals the spec's pinned list, its symmetries hold, phase indices equal plain arithmetic for every m ≤ 6 and
   L ≤ 96, and positions 0 and L sample 0.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests` — 10 fixed
   levels round-trip, at least 16 refusals, one or more per reason code, the 40-action script, 8 judged gardens
   against the independent evaluation, undo and restart, certification of `r03-g10-fx-small` (shortest 4), the
   refutation of counterexample 1, and counterexamples 2 and 3 reported exactly as the spec writes them.
3. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing StandingWaveGardenCoreTests` and the
   same with `sim-26.5`: the pinned fingerprints, readout hash and judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only `IntervalModes` lines added.
