# Quickstart: R03-G17-01 validation

1. Shared pieces: `swift test --package-path Packages/VisualCore --filter 'LatticeAxisTests|GridPointLatticeTests'` —
   the six axes' units, opposites, names and ±1 turns equal a literal table (wrapping −z ↔ +x); `stepped(along:)`
   equals adding the unit and is nil at `Int.max`/`Int.min` edges; `isInside(size:)` equals the plain comparison for
   every point of −1 … 5 cubed and sizes 0 … 5.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests` — fixed levels
   round-trip, at least one refusal per reason code, prism ids, the action script, traces and readouts against the
   independent evaluation, undo and restart, certification of `r03-g17-fx-small` (216 settings, one solution
   [1, 2, 5], shortest 5 steps by 30 sequences), the constraint form against brute force and `ProductSearch` (19 units
   of work), and the three counterexamples reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing PhotonOrchardCoreTests` and the same with `sim-26.5`: the pinned fingerprints, readout hash and
   judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only the `LatticeAxis` and `GridPoint`
   lattice lines added.
