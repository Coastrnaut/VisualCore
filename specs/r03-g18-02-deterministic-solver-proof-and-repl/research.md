# Research: R03-G18-02 — Wavefront Weaver solver, proof and replay

## 0. Read-only audit (2026-12-25)

- `WavefrontWeaverCore` (R03-G18-01, pass 2026-12-24) holds `WavefrontWeaverLevel`, `WavefrontWeaverField`,
  `WavefrontWeaverPlay` and `WavefrontWeaverPuzzle`; no solver, replay or board rule exists.
- `WavefrontWeaverField.domainSizes(level)`: per source in order, the cell count if movable, then 12 if tunable.
  `state(_:values:)` builds the full state (nil unless every value is inside its domain). `firstViolation(_:prefix:)`
  is sound on prefixes and exact on full vectors; `violates(_:prefix:constraint:)` judges one named constraint.
- `WavefrontWeaverField.moves(level, state)`: per source in order, its free axis moves in `LatticeAxis` order (+x, +y,
  +z, −x, −y, −z) if movable, then turn +1 and −1 if tunable; `applied` is the one transition rule the play also uses.
- `WeaveJudgement.canonicalText`: `woven`, `unwoven:<missing>:<burning>` (indices joined by commas) or `impossible`.
- `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` stops before the node that would exceed the
  budget; `PuzzleShortestPath.search(_:from:budget:isGoal:)` tests the start first, discovers states in order and
  returns `found(moves:target:explored:)`, `exhausted(explored:)` or `unfinished(explored:)` (explored = budget);
  `PuzzleContrast.first(_:from:reason:)` returns the first move from the target whose state `reason` rejects.
- Neon Mosaic Route (R03-G12-02) composes exactly these two steps over a packed internal puzzle; its result shape
  (`stranded`, `searchWork + states`) is reused here by name and meaning.
- Public names `WeaveWitness`, `WeaveContrast`, `WeaveSolverError`, `WeaveSolverResult` are unused across `Packages/`.

## Decisions

- **S1 Enumeration.** Decision: `ProductSearch.run` over `domainSizes` with `firstViolation` at every prefix and
  `keepLimit` 65,536. Rationale: the shared prefix-sound judgement already exists; the certificate proves the count.
  Alternatives: a plain enumeration (exponentially more nodes; kept only in the tests as the oracle).
- **S2 Shortest moves.** Decision: `PuzzleShortestPath.search` with goal `physicalJudge == woven`. Rationale: lattice
  walks around rocks and other sources make the move count order-dependent, so ring arithmetic (`CheapestDialSearch`)
  does not apply. Alternatives: A* with a Manhattan estimate (needs a new shared step; rejected under the reuse rule).
- **S3 Board rule.** Decision: `WavefrontWeaverPuzzle.isBoard` as specified in clarify Q4; budget checked first.
- **S4 Packing.** Decision: an internal `PackedWeavePuzzle` with a `UInt64` state, 10 bits per source (cell index x
  fastest in 6 bits, phase in 4 bits), moves and apply delegated to the field. Rationale: about 40 bytes per discovered
  state instead of two heap arrays. Alternatives: `WeaveState` keys (several times the memory).
- **S5 Work and budget.** Decision: work = enumeration nodes + discovered states; the walk gets the rest of the budget.
  Rationale: one number to bound and report, as in R03-G12-02.
- **S6 Contrast.** Decision: `PuzzleContrast.first` with `physicalJudge`. Every move from a woven state un-weaves some
  target (a step shifts an arrival by 12 / λ ∈ 1 … 6, a turn by 1), so the contrast is the first listed move; the
  tests assert this on every solved level.
- **S7 Seeded table.** Decision: 20 levels drawn by the model with seed 1802 (three of every four from a hidden woven
  state, the rest at random), each built through the level initializer in the tests as literals; budget 30.
- **S8 Replay.** Decision: `PuzzleReplay.digest` over a fresh play; the 23-action list of the spec on fx-small,
  pinned by the RECORD rule; `anchoredSource` checked separately on `r03-g18-line`.
- **S9 Checker.** Decision: `RefutationChecker.verify` with `violates` per named constraint and `firstViolation` plus
  `state(_:values:)` for solutions; never the solver.

### Seeded small fixtures (model, seed 1802)

Level columns: size, wavelength, source cells, phases, anchored (a), locked (l), targets (T), forbidden (F), rocks
(R); budget 30 each. Result columns: verdict and moves; solutions; enumeration nodes + discovered states; certificate
entries; contrast.

| Id | Level | Result |
|---|---|---|
| sf-01 | 4×1×1 λ6 src (3,0,0) (2,0,0) ph 1,11 a0 l T (0,0,0) (2,0,0) F — R — | unsolvable; 13 nodes; 12 entries |
| sf-02 | 3×2×2 λ12 src (2,1,1) (1,1,0) ph 4,6 a1 l T (1,1,1) F — R — | solved 10; 11 sol; 301+1231; 276 entries; s0 x unwoven:0: |
| sf-03 | 3×2×2 λ3 src (2,1,1) ph 11 a l T (1,1,0) (0,1,0) F — R (0,0,0) | unsolvable; 157 nodes; 144 entries |
| sf-04 | 2×2×2 λ2 src (1,0,1) ph 0 a l T (0,0,0) (0,0,1) F — R (1,1,0) (0,1,1) | unsolvable; 105 nodes; 96 entries |
| sf-05 | 3×2×2 λ2 src (1,0,1) ph 0 a l T (1,1,1) F (2,0,1) R — | unsolvable; 157 nodes; 144 entries |
| sf-06 | 3×2×2 λ4 src (0,1,0) ph 8 a l0 T (1,1,1) (0,1,1) F — R — | unsolvable; 13 nodes; 12 entries |
| sf-07 | 3×2×2 λ12 src (2,0,0) ph 0 a l T (2,0,1) F — R — | solved 1; 12 sol; 157+3; 144 entries; s0 y unwoven:0: |
| sf-08 | 2×2×1 λ6 src (0,1,0) ph 11 a l T (1,0,0) (1,1,0) F (0,1,0) R — | unsolvable; 53 nodes; 48 entries |
| sf-09 | 3×2×1 λ12 src (1,1,0) ph 7 a0 l T (0,0,0) (0,1,0) F (2,0,0) R (2,1,0) (1,0,0) | unsolvable; 13 nodes; 12 entries |
| sf-10 | 3×2×1 λ2 src (0,1,0) (1,0,0) ph 5,2 a1 l0 T (2,1,0) F — R (1,1,0) | unsolvable; 7 nodes; 6 entries |
| sf-11 | 2×2×2 λ12 src (1,0,0) ph 3 a l T (0,1,0) F — R (0,0,1) (0,0,0) | solved 5; 6 sol; 105+42; 96 entries; s0 x unwoven:0: |
| sf-12 | 3×3×1 λ2 src (0,2,0) (0,1,0) ph 9,5 a0, 1 l T (2,0,0) F (2,1,0) R (1,0,0) (1,1,0) | solved 4; 1 sol; 25+27; 23 entries; s0 +1 unwoven:0: |
| sf-13 | 3×2×1 λ4 src (2,1,0) ph 1 a l T (2,1,0) F (1,0,0) R — | solved 1; 3 sol; 79+5; 72 entries; s0 X unwoven:0: |
| sf-14 | 3×3×1 λ4 src (1,1,0) ph 5 a l T (2,1,0) F — R — | solved 2; 9 sol; 118+13; 108 entries; s0 x unwoven:0: |
| sf-15 | 2×2×1 λ4 src (0,1,0) ph 9 a l0 T (0,1,0) F — R — | solved 1; 2 sol; 5+2; 4 entries; s0 X unwoven:0: |
| sf-16 | 2×2×2 λ2 src (1,0,0) ph 7 a l T (1,1,1) (1,0,0) F (1,1,0) R (0,0,1) (0,0,0) | solved 2; 6 sol; 105+9; 96 entries; s0 z unwoven:0,1:0 |
| sf-17 | 2×2×2 λ2 src (0,0,0) ph 8 a0 l T (1,1,1) (0,0,1) F (0,1,1) R (1,0,1) (1,1,0) | solved 2; 1 sol; 13+5; 12 entries; s0 +1 unwoven:0,1: |
| sf-18 | 3×2×2 λ12 src (2,0,1) ph 6 a0 l T (1,1,1) (0,0,1) F — R — | solved 4; 1 sol; 13+8; 12 entries; s0 +1 unwoven:0,1: |
| sf-19 | 3×2×2 λ12 src (0,1,1) ph 1 a0 l T (2,0,1) F (2,0,0) R (1,1,1) (2,1,1) | solved 4; 1 sol; 13+9; 12 entries; s0 +1 unwoven:0: |
| sf-20 | 2×2×2 λ6 src (0,0,1) ph 10 a0 l T (0,1,0) F (0,1,1) R — | solved 2; 1 sol; 13+5; 12 entries; s0 +1 unwoven:0: |

Totals: 8 unsolvable, 5 unique (sf-12, 17, 18, 19, 20), 7 with several placements (sf-02, 07, 11, 13, 14, 15, 16).

## Tuning

Filled in after implement round 1 (2026-12-25): nothing was tuned. Every value the model predicted held on the first
host run (`host-core`: 108 of 109 tests; the 109th was the RECORD pin of the replay digest, printed alike by
`host-core-r2` and pinned, then `host-core-r3` 109 of 109). The stale assumptions of the analyze step held: the
fx-small budget boundary is 479 / 480 with 227 discovered states (`explored` counts the start), and all 20 seeded
levels load through the Swift initializer. The whole suite takes under 3 s on the host. The largest walk of the
fixtures (`r03-g18-duo`) discovers 3,512 states; at about 40 bytes each that is about 140 KB, far inside the plan's
bound of about 160 MB at the default budget, so no memory measurement beyond this arithmetic was needed.
