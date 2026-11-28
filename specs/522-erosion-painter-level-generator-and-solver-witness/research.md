# Research: R02-G23-02

- **R1 Rain sites bound the move space.** Decision: optional rain sites (2 … 12 cells, not outlets or fixed rain); with
  them only rain sites take clouds. Rationale: "quantize … to legal values"; a 10 × 10 grid would offer 100 rain moves
  per step, rain sites at most 12. Edits are already bounded by the level's editable cells. Alternatives: rain anywhere
  (the minimality proof would be out of reach).
- **R2 Winning plan first.** Decision: draw the winning plan, run it, and take the canyon from the final drainage (the
  wet cells draining toward a neighbour, always including the most-changed cell), the ridges from cells whose height
  never fell (guard = lowest height) and the basin from cells never a wet pit. Rationale: every candidate is solvable by
  construction and its canyon is what the plan carves; the solver then proves the plan minimal or the candidate is
  skipped.
- **R3 Breadth-first by action count.** Decision: the solver walks depths 0 … p; within a depth it expands arrangements
  in ascending loss (ties by discovery) and the puzzle contract's move order; reachability skips repeats; the first win
  ends the search. Rationale: the shortest path over the graph of arrangements, each judged by the kernel's iterative
  transport; the loss only orders, so the first win at depth d is minimal and the depths below form the proof.
  Alternatives: A* with an admissible heuristic (no simple admissible bound exists for erosion outcomes).
- **R4 Measurements.** Decision: the first implementation task measures the real catalog and records it here;
  adjustment ladder if an entry reaches `generation(n)` or a group of five exceeds 6 s: first the band's tolerances,
  then its relief and epochs, then its canyon length, never p or the manifest's budgets; the candidate bound may be
  raised (candidates are cheap). Measured 2026-11-28 (debug host build): with the clarified profiles and a bound of
  1 024, 26 entries reached `generation(n)` (2 in band 3, 11 in band 4, 13 in band 5); about 85 % of the rejected band 4
  and 5 candidates had no canyon cell, because long runs erode every wet path flat to its receiver. Tolerances made no
  difference and more relief made it worse; fewer epochs fixed it. Final profiles: band 4 epochs 2 … 4, band 5 epochs
  1 … 3, candidate bound 4 096, everything else as clarified. Then all 100 entries generate: largest accepted candidate
  index 133, 646, 1 838, 2 203, 1 199 by band; witness lengths exactly 1, 2, 3, 3, 4; largest work per level 12, 60,
  308, 788, 1 990; 47 382 arrangements judged for the catalog and 24 997 candidates skipped; slowest level 78 (1.42 s);
  slowest group of five 91 … 95 (2.54 s); whole catalog about 21 s. A lean judge on flat arrays
  (`ErosionPainterJudge`, internal, equal to the kernel report by test) speeds the solver and the generator's probe
  about threefold; every reported plan is still replayed through the play. These values are written back into spec
  clarification Q2, data-model.md and plan.md.
- **R5 Loss.** Decision: 16 × max(0, canyon cells draining elsewhere than their target − t_d) + 4 × Σ max(0, |h −
  target| − t_h) + 1 024 for `flood` or `ridge`. Rationale: whole numbers; zero exactly when won; closer canyons
  first.
- **R6 Witness layout.** Decision: as feature 512 (schema 1, sorted keys, per-action 16-hex state digests, play
  fingerprints, terminal erosion report with the material ledger and the outlet graph, counterexample with nearest miss,
  difficulty, skipped candidates); written only with `EROSION_PAINTER_WRITE_WITNESSES=1`, compared byte for byte
  otherwise; a ledger that does not balance is refused (the manifest's "counterexample that violates `terrain+sediment
  ledger`").
- **R7 Catalog identity and split.** Decision: `PuzzleCatalog<ErosionPainterPuzzle>.digest(id: "erosion-painter",
  identities:)` pinned; 20 certification groups of 5; levels cached per process.
- **R8 Source placement.** Decision: new sources in `Core/Content/` so feature 521's scans of `Core/` keep their lists.
