# Quickstart: R03-G07-01 — Bessel Fountain domain rules

Prerequisites: Xcode with the iOS 27.2 and 26.5 simulator runtimes; the repository at `main`.

1. Shared table:
   `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` — `DrumModesTests` pass: every one of
   the 195 entries equals the power-series value after rounding; every row starts at 1,024 and ends at 0; `profile`
   sums signed terms and returns nil for an unknown ring count or mode.
2. Kernel:
   `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainCoreTests` — level round trips and
   refusals (one per impossible-state bullet), the 40-action script, 8 judged boards against plain loops, undo and
   restart, certification of `r03-g07-fx-small` (shortest 3, one rising setting) and counterexample 3 (shortest 4),
   counterexample 2's exhaustive refutation, the pinned fingerprints, readout hash and judgement digest (63 boards).
3. Simulators, each runtime:
   `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
   --destination sim-27.2 --action test --only-testing BesselFountainCoreTests` (and `sim-26.5`), and the VisualCore
   package with `--only-testing VisualCoreMathTests/DrumModesTests` — the same pins pass.
4. API: `python3 scripts/check_public_api.py` passes after `--update` adds only the `DrumModes` and `DrumTerm` lines;
   `check_documented_api.py` passes for the game directory.
5. CI mirror: `swift test --package-path Packages/ExperiencesRound03` unfiltered passes.
6. Reference regression in two chunks: 7 of 7.

Expected: every command exits 0; each is recorded with `migration_ledger.py run-check --gate R03-G07-01`.
