# Quickstart: R03-G11-01 validation

1. Shared geometry: `swift test --package-path Packages/VisualCore --filter 'GridBox2Tests|CyclicOrderTests'` — the
   segment test equals a brute-force check over every segment between points of a small grid against fixed boxes
   (corner and edge touches meet; a degenerate segment is point containment), coordinates beyond ±2^30 are refused,
   and the cyclic match equals brute force over every cyclic shift and every target list of small sizes.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorCoreTests` — fixed
   levels round-trip, at least one refusal per reason code, the 24-entry table, the action script, judged settings
   against the independent evaluation, undo and restart, certification of `r03-g11-fx-small` (576 settings, one
   solution, shortest 4 with 12 orderings), the prefix form against brute force, the refutation of counterexample 1,
   and counterexamples 2 and 3 reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing SinewaveSculptorCoreTests` and the same with `sim-26.5`: the pinned fingerprints, readout hash and
   judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only `GridBox2` and `CyclicOrder` lines
   added.
