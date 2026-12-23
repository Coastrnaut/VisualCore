# Research: R03-G24-01 — Snowflake Foundry

All facts below were read in committed code on 2026-12-23; numbers come from the independent Python model of the
same day (S7). Decisions follow the spec's decisions 1 … 9 and its five clarifications.

## S1. Copy check: no lift; the mould reuses the R03-G23-01 half-space query

- **Decision:** no VisualCore change. The mould is six `HalfSpace` planes (c = 0) and a cell is in it when
  `HalfSpace.isStrictlyInside` holds for the planes n·(q, r) ≤ d + 1 (on integer cells, strictly below d + 1 is at
  most d), the query lifted into `HalfSpace+Ray.swift` at R03-G23-01 for this crystal family. The six-direction
  neighbour ring, the row-major order and the 60° rotation stay in the kernel.
- **Rationale:** `grep` for axial, hexagonal, HexCell, HexCoord and neighbour rings in `Packages/VisualCore/Sources`
  and the twenty-three `Packages/ExperiencesRound03/*/Core` directories finds the square four-neighbour `CellGrid`
  (`VisualCoreMath/CellGrid.swift`), the Double-valued `WallpaperLattice` of `Symmetry.swift` (`.hexagonal` is a float
  basis for tilings, unusable for exact cells) and Prism Symphony's `neighbourCounts` (a pair count, not a lattice);
  no exact hexagonal lattice exists. In the catalog (`docs/catalog/experience-catalog.json`) the only other game whose
  design mentions a hexagonal or six-fold lattice is Magnetic Snow (R08-G14, premium backlog), outside launch scope;
  the next crystal games (Geode Locksmith, Icy Polyhedron, Crystal Phase Shift) work on half-spaces, which are already
  shared. So nothing would be copied by a second launch game (owner ruling 2026-12-03); the ring is six constants.
  The R08-G14 spec re-checks this when the backlog opens.
- **Alternatives:** lift a `HexCell` lattice into VisualCoreMath now (rejected: one consumer, and it would add an API
  baseline update and a reference regression for six constants); reuse SimulationLab's `AutomatonRule` (rejected: a
  square Moore neighbourhood with wrap, birth/survival sets and float cells in a texture; no target, no mould).

## S2. Mould, growth and the judgement

- **Decision:** facets in ring order of their outward normals: (1, 0) q ≤ d0, (1, 1) q + r ≤ d1, (0, 1) r ≤ d2,
  (−1, 0) −q ≤ d3, (−1, −1) −q − r ≤ d4, (0, −1) −r ≤ d5. The mould cells are the cells q in −d3 … d0, r in −d5 … d2
  inside all six, row-major (by r, then q). Growth: ice starts as the seeds; each of T steps computes every mould
  cell's count k of ice neighbours (cells outside count as empty) from the ice before the step; k = 0 keeps the cell;
  else dial k − 1 decides (0 keep, 1 an empty cell freezes, 2 a non-seed ice cell thaws). The judgement scans mould
  cells row-major: the first target cell not iced gives `missing(cell)`; else the first ice cell outside the target
  gives `excess(cell)`; else `solved`.
- **Rationale:** the state holds only the six dials; everything else is recomputed (at most 8 × 127 cells).
- **Alternatives:** in-place updates, thawing seeds, walls as ice, two-valued dials, excess first (all rejected at
  clarify with the model's counts).

## S3. The readout

- **Decision:** the readout holds the mould cells, the frames (the ice after ticks 0 … T, row-major), the target and
  the physical judgement; the hash covers the mould, seeds, ticks, rule, every frame, the target and the judgement
  (contract §Texts).
- **Rationale:** the renderer animates every tick, not only the final form; the hash then fixes the whole growth.

## S4. Constraint form

- **Decision:** the variables are the free dials in order (domain 3 each); locked dials keep their stored values. A
  prefix sets the first free dials; the rest are unknown. Growth runs three-valued (ice, empty, unknown): seeds are
  ice; a cell's next state is the set of states it can take over every current state it may have, every count from
  its known-ice neighbours to its known-ice plus unknown neighbours, and every value of the dial at that count (all
  three when the dial is unknown); one state if the set has one member, else unknown. Constraint 0 (no target cell is
  missing) is violated when some target cell is surely empty after T steps; constraint 1 (no excess cell) when some
  cell outside the target is surely ice. `firstViolation` on a full assignment is 0 for `missing`, 1 for `excess`,
  nil for `solved`; `constraintCount` is 2.
- **Rationale:** a cell known ice or empty is so in every completion (by induction over the steps, each known state
  being the only one reachable), so a violation can never be repaired. The model checked agreement with brute force on
  every full assignment and soundness on every prefix of all ten fixed levels: on the fixture 1,084 of the 1,093
  prefixes are refuted. The `ProductSearch` work counts are read from the first host run, not predicted.

## S5. Certification

- **Decision:** `PuzzleLevel` uniqueness `.goal` with maxLength 4 on the fixture: exactly one rule (`112021`) solves,
  4 edits away by 24 shortest sequences, so the certificate is `valid` with shortest 4 and one solved state.
- **Rationale:** `PuzzleValidator` saturates its solved-state and shortest-path counts at 2, so it reports 1 solved
  state and 2 shortest paths; `.solution` (one shortest path) does not hold (24 sequences, the orders of four
  independent edits). Its explored count is read from the first host run. The largest move count is 12 (6 free dials
  × 2 other values), under the default branching bound of 64.

## S6. Shared pieces used (read in committed code)

`HalfSpace`, `HalfSpace.isStrictlyInside(_:planes:)` and `slack(at:)`, `GridPoint`, `RingTurns.wrapped(_:count:)`,
`StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)` (nil once more than `limit` boards are
seen), `CanonicalJSON`, `CurriculumText.isSlug`, `SnapshotHistory`, `PuzzleRules`, `PuzzleLevel`,
`PuzzleValidator.certify`, `ProductSearch.run`, `RefutationChecker.verify`, `ReasonCodedError` — the signatures
Aurora Geode (R03-G23-01) uses.

## S7. Independent model and pins

`.autonomy/private/lead-scripts/g2401/` (private, never committed): `model.py` (lattice, mould, growth, judgement,
three-valued growth), `levels.py` (the ten fixed levels) and `pins.py` (validation, canonical bytes, frames, readout,
digest, BFS counts, constraint soundness). Predicted before the first build:

| Pin | Value |
|---|---|
| fingerprint `r03-g24-fx-small` | `29b5a709c233b79670f511730c6c63a55b3c3e2da67f890ade14fa5cad67f387` |
| fingerprint `r03-g24-cx-symmetry` | `31a7398dfa45aaa19aca0a5a51ed8cfb43810b661cfab19a3cc2ccbadf01a8c1` |
| fingerprint `r03-g24-cx-reach` | `4cdb8734ded0f842f989a1e519d39530120d89721d2b7df6afac4302d07b8608` |
| fingerprint `r03-g24-cx-twins` | `d365516a067360d0192f779abe604bb44bf878d2f99f283c3b2dba698e5ee523` |
| fingerprint `r03-g24-solo` | `589e39336ff6097431175a7b3748a16eec4b00d9a46a95cb9fd1dca72f8f1863` |
| fingerprint `r03-g24-locked` | `1fb5f9a22c8736cc469af50bbbe751a2cdc74bde91f4897256af5602e9ce92e4` |
| fingerprint `r03-g24-plain` | `1341d3b368ee44e82fdedb401e1ba19e3719e6ee3e8769b40b4831348493930e` |
| fingerprint `r03-g24-thaw` | `65b9a92cfab840951efffcc5d6ef0140fd2e6c7cf94b593ee0de3659a02e3afd` |
| fingerprint `r03-g24-wide` | `655d35e69d35808a4b83f10c775164e29c502d1afae8ded365efb8781980dcad` |
| fingerprint `r03-g24-tight` | `2ce2570c4a9c13a1e4077757c1d60f796124b2fc42798eb345811780a7c41538` |
| readout hash, fixture start `100220` | `40487f8c109ad35128cc0a7444a35af32b53775ee0dbfd01a8ab901eab02e42f` |
| readout hash, fixture solution `112021` | `847bce93277ee72af6e6174f8c0990a8a857ad41f5a9b95441f4df86af0cc239` |
| judgement digest, `r03-g24-fx-small` | `608376ff7389023c798af8caff287b1768a043683e94fd9a1b1052a1c0037350` |
| judgement digest, `r03-g24-cx-symmetry` | `8c60b7e993f1e5cae3f8a6cd02837c85f1788c72c656a0019c2ece84aa3ec73e` |
| judgement digest, `r03-g24-cx-reach` | `7339d6e4c948c0a9797b1d9b4bc12c0b41487ae3350af30cdbf21536676b4490` |
| judgement digest, `r03-g24-cx-twins` | `d45c4d7d34cd2425cc9efbefc0162218f8b16b39b8989ae930744494445a8ebc` |
| judgement digest, `r03-g24-solo` | `a200d6f6169790bf6d3a77e9b9cbd5bfc3146f9d20f9d3d6f79dcf594f5bb35e` |
| judgement digest, `r03-g24-locked` | `353aab7725e258fc8e3fc510750cebaa9ce7882a35cfd09b62161872259315ba` |
| judgement digest, `r03-g24-plain` | `c2575b22ee9b632a87c17eace19cfda99b2aa2cc481d96113f27787534404d15` |
| judgement digest, `r03-g24-thaw` | `78d2c4b43ba26972e6a040a8c5b3618bed40d4cec2cc1887110fb6f6df8ab120` |
| judgement digest, `r03-g24-wide` | `22d662245c612f0d65971056046faf9715a0049c63aec675f8eda4ef57fe381d` |
| judgement digest, `r03-g24-tight` | `43bffb13b24e323d2688900ee4b78ab2e3a6f61e6322904b924f4ef56d44e415` |

The digest lines carry the physical judgement (`physicalJudge`), not `impossible`: with `judge`, the digests of
`cx-reach` and `cx-twins` (same start rule, both certified) would be equal and pin nothing about their growth. The
play chain hash is computed from the action script once the tests define it and pinned after two agreeing host runs.

## S8. CI

`SnowflakeFoundry` joins the round-three host group c filter in `.github/workflows/ci.yml` (group c holds the
core-only games and ends with `AuroraGeode` today; core suites take seconds); the run is mirrored locally as
`ci-mirror`. No VisualCore job changes.
