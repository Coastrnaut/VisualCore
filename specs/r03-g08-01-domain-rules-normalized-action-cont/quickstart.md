# Quickstart: R03-G08-01 validation

1. Shared optics: `swift test --package-path Packages/VisualCore --filter QuarterTurnOpticsTests` — unitarity,
   identity, swap and the composition law pass.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests` — 10 fixed levels
   round-trip, at least 20 refusals, one or more per reason code, the 40-action script, 8 judged boards against the independent
   evaluation, undo and restart, certification of `r03-g08-fx-small` (shortest 3), the refutation of counterexample 1,
   and counterexamples 2 and 3 reported exactly as the spec writes them.
3. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhasePrismCoreTests` and the same
   with `sim-26.5`: the pinned fingerprints, readout hash and judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only `QuarterTurnOptics` lines added.
