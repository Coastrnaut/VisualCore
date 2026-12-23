# Quickstart: R03-G14-01 validation

1. Shared pieces: `swift test --package-path Packages/VisualCore --filter
   'CyclicProfileHarmonicSumTests|CyclicProfileDescentTests'` — the sum equals a plain loop for fixed and seeded
   random terms (negative offsets included) and refuses an empty table, unequal lists and an overflow; the descent
   equals a brute-force walk on fixed profiles and seeded random profiles of 3 … 48 samples, rests on flat
   neighbours, teeters on equal drops, wraps past both ends and refuses fewer than 3 values or a start outside.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter SurfaceSonataCoreTests` — fixed levels
   round-trip, at least one refusal per reason code, dial ids, the action script, readouts against the independent
   evaluation, undo and restart, certification of `r03-g14-fx-small` (2,304 settings, one solution, shortest 4 steps),
   the constraint form against brute force and `ProductSearch` (2,353 units of work, one solution [37, 26]), and the
   three counterexamples reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing SurfaceSonataCoreTests` and the same with `sim-26.5`: the pinned fingerprints, readout hash and
   judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only the `harmonicSum`, `descent` and
   `CyclicDescent` lines added.
