# Research: R03-G13-01 — Spectrum Garden domain rules

All findings were read in committed code on 2026-12-22.

## S1 — Copy check: the neighbour pairs between two cell sets

- **Decision:** lift `CellGrid.pairs(between:and:)` into `VisualCoreMath`, as an extension in its own file
  (`CellGrid+Pairs.swift`).
- **Rationale:** a search of the twelve round-three cores and `Packages/VisualCore/Sources` on 2026-12-22 for
  `grid.pairs` found Color Alchemy Spires filtering `CellGrid.pairs` by hand (`ColorAlchemySpiresLevel.checkFixed`:
  pairs whose two cells are both fixed spires; `ColorAlchemySpiresField`, `…Replay` and `…Solver` walk every pair).
  Spectrum Garden needs the pairs with one cell among the lamps and the other among the flowers, in `pairs` order, for
  its panes. A pair filter over two cell sets serves both shapes (the same set twice gives Color Alchemy Spires'
  "inside one set"), so the third garden, circuit or tile game with two bed kinds does not write it again.
- **Alternatives:** a private filter in `SpectrumGardenLevel` (a second copy); a pair list stored in the level (data
  that must then be checked against the grid anyway).
- **Method:** walk `pairs` and keep a pair when (first ∈ a and second ∈ b) or (first ∈ b and second ∈ a); the pair
  keeps its (smaller, larger) order. Cells outside the grid never appear, because `pairs` holds only grid cells.

## S2 — Copy check: one step of an indexed dial

- **Decision:** lift `DialTurn` (`control`, `direction`, `init?(control:direction:)` refusing a direction other than
  ±1) into `VisualCoreMath` (`DialTurn.swift`) and use it as Spectrum Garden's `PuzzleRules.Move`.
- **Rationale:** the same search for `typealias Move` found four games that each define a two-integer dial move:
  Gradient Locksmith `LockMove(wheel, direction)`, Phase Prism `PrismMove(variable, direction)`, Prism Symphony
  `PrismMove(prism, delta)` and Ripple Clockwork `ClockMove(control, delta)`. Spectrum Garden's lamp turn would be the
  fifth copy. The four committed games keep their types: their stored witnesses, readout lines and pins encode their
  own field names, and changing them would reopen sealed gates.
- **Alternatives:** a game-local `LampTurn` (the fifth copy); `CellPair` (wrong meaning); a tuple (not Hashable).
- **Clarify note:** the plan prompt's override expected `pairs(between:and:)` to be the only lift; the copy check above
  found the dial move too, and the owner's 2026-12-03 ruling puts it in VisualCore.

## S3 — The mix and its order

- **Decision:** for each flower, start from `HueStep(0)` and, for every pane of the flower in `paneList` order, add
  the lamp's hue and then the pane's transfer with `HueStep.adding`. The flower's panes are found once per level
  (`feeds`, flower index → [(lamp index, pane index)]).
- **Rationale:** decision 1 and clarification 2: a sum on the ring, never leaving 0 … 11; addition order does not
  change a sum mod 12, so a fixed order only makes the code path equal on every platform.

## S4 — Prefix order and the prefix bound for the search

- **Decision:** variables are the turnable (unpinned) lamps in row-major order; each domain is the 12 hues 0 … 11
  (the domain index is the hue); constraint 0 refutes a decided marked flower that does not bloom, constraint 1 a
  decided unmarked flower that blooms (plan §Fail-closed paths).
- **Rationale:** a flower is decided when all its lamps are pinned or in the prefix, so a refutation never depends on
  an undecided lamp. The independent model (S6) found no unsound refutation over every prefix of the fixture and the
  three counterexamples; the search over the fixture does 169 units of work against 1,728 complete settings.
- **Alternatives:** a domain of the hues within reach of the budget (depends on the start, which a solver of every
  setting does not want); hue offsets from the start as domain values (the same search, a less readable prefix).

## S5 — Failure order of the judgement

- **Decision:** `impossible` first on a certified level; otherwise `solved` when no marked flower is closed and no
  unmarked flower blooms, else `mismatched(closed:stray:)` with both lists in flower (row-major) order.
- **Rationale:** decision 4; a judgement names every wrong flower, as the readout must for the renderer's marks.

## S6 — Pins predicted before the first build

- **Decision:** an independent Python model (outside the repository) computed: the fixture's 1,728 settings, all
  reachable from the start; the unique solution (lamp hues 1, 0, 1, 7, 5; mixes 1, 0, 4, 3); the shortest witness of
  5 steps reached by 10 shortest sequences, the farthest setting 18 steps away; the start judgement
  `mismatched(closed: [1, 5], stray: [])` with mixes 0, 9, 6, 3; the outcome counts (solved 1; one wrong flower 30,
  two 336, three 1,250, four 111); the prefix and search counts of plan §Fail-closed paths; and all three
  counterexamples as the spec writes them. The fingerprints, readout hash and judgement digest are predicted from the
  contract's canonical encoding before the first build and pinned after two agreeing host runs.
- **Rationale:** as at R03-G10-01 … R03-G12-01, a pin written before the first build is a prediction checked by the
  build, not a value copied from it.

## S7 — CI

- **Decision:** add `SpectrumGarden` to round-three host group c
  (`PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute`).
- **Rationale:** the core-only targets live there; R03-G12-01's local mirror of group c (210 XCTest and 59 Swift
  Testing tests) passed.
- **Alternatives:** group a or b (scene suites); a new group (one more runner for one small target).

## S8 — Undo, redo, restart and the judgement digest

- **Decision:** `SnapshotHistory` for undo and redo (restart pushes a snapshot like any turn, as in Neon Mosaic
  Route); `ReachableDigest.sha256(from:limit:line:successors:)` over the puzzle moves from the start setting, limit
  4,096, the line being the setting and its judgement.
- **Rationale:** both are the committed shared pieces every round-three core since R03-G06 uses.
