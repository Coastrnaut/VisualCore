# Quickstart: R03-G09-01 validation

1. Shared profile: `swift test --package-path Packages/VisualCore --filter CyclicProfileTests` — the 24-entry table
   equals the spec's pinned list, its symmetries hold, and crests and sweeps equal plain loops on a fixed seeded set.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests` — 10 fixed
   levels round-trip, at least 17 refusals, one or more per reason code, the 40-action script, 8 judged boards against
   the independent evaluation, undo and restart, certification of `r03-g09-fx-small` (shortest 3), the refutation of
   counterexample 1, and counterexamples 2 and 3 reported exactly as the spec writes them.
3. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PolarWaveglassCoreTests` and the
   same with `sim-26.5`: the pinned fingerprints, readout hash and judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only `CyclicProfile` lines added.
