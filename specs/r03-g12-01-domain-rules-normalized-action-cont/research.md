# Research: R03-G12-01 — Neon Mosaic Route domain rules

All findings were read in committed code on 2026-12-22.

## S1 — Copy check: the number of distinct arrangements of a multiset

- **Decision:** lift `TileArrangements.count(of:limit:)` into `VisualCoreMath`.
- **Rationale:** a search of the eleven round-three cores (Bessel Fountain, Color Alchemy Spires, Gradient Locksmith,
  Harmonic Archipelago, Harmonic Helix, Phase Prism, Polar Waveglass, Prism Symphony, Ripple Clockwork, Sinewave
  Sculptor, Standing Wave Garden), the round-two cores and `Packages/VisualCore/Sources` on 2026-12-22 for
  `multinomial`, `factorial`, `arrangementCount` and `permutationCount` found nothing. Every later tile, token or bead
  game that bounds its state space by the arrangements of its pieces would otherwise copy the count; the owner's
  2026-12-03 ruling puts such logic in VisualCore.
- **Alternatives:** keep it in `NeonMosaicRouteLevel` (a later copy); compute n! directly (overflows `Int` at 21!,
  and a 6 × 6 board has 36 tiles); enumerate the arrangements (up to 10^6 at load, for a number).
- **Method:** sort the distinct items' multiplicities k₁ … k_m (any order gives the same product); the count is
  Π C(k₁ + … + kⱼ, kⱼ). Each binomial is built as C(n, i) = C(n, i − 1) · (n − i + 1) / i, which is exact at every
  step. Before each multiplication the running product is compared with `limit` (a product above `limit` returns nil
  at once), so no intermediate exceeds `limit` · 36.

## S2 — Copy check: whether a set of cells is one connected region

- **Decision:** lift `CellGrid.isConnected(_:)` into `VisualCoreMath`, as an extension in its own file
  (`CellGrid+Region.swift`).
- **Rationale:** the same search for `connected`, `flood` and `floodFill` found only Acoustic Constellator's private
  link-graph check (`AcousticConstellatorDynamics`, stars and links, not cells) and `GridGraph`, which builds a
  weighted `RouteGraph` for A* routing with blocked cells and has no region query. Walls that must not split a board
  are a level rule many grid games share (every walled mosaic, maze or flow board), so the test belongs with
  `CellGrid`, whose `neighbours(of:)` already fixes the 4-neighbourhood.
- **Alternatives:** `GridGraph(…).graph()` and a reachability search (a weighted graph for a yes/no question, and a
  second grid type in the game); a private flood in the level (a later copy).
- **Method:** false for an empty set or a set holding a cell outside the grid; otherwise a breadth-first flood from
  the smallest cell over `neighbours(of:)` restricted to the set, true when it reaches every cell.

## S3 — The wave and its order

- **Decision:** the wave is a loop over `CellGrid.neighbours(of:)` (east, south, west, north), keeping the lit
  squares in a `Set` and the route in an array; the qualifying neighbours are reported in that order.
- **Rationale:** decision 6 names the fork's candidates in `CellGrid` order; using the shared order makes the readout
  equal on every platform without a sort.

## S4 — Prefix order and the prefix bound for the search

- **Decision:** variables are the movable (unpinned) open squares in row-major order; each domain is the sorted list
  of distinct movable hues; constraint 0 is the multiset bound, constraint 1 the wave refuted while decided (plan
  §Fail-closed paths).
- **Rationale:** `ProductSearch.run` takes one domain per variable; a domain of distinct hues plus a multiset bound
  enumerates exactly the distinct arrangements (720 for the fixture), so the solver of R03-G12-02 counts solutions
  per arrangement as decision 8 requires. Row-major order puts the squares near the top-left source first on the
  fixture, so the wave is judged early (313 search nodes for the fixture against 720 complete arrangements).
- **Alternatives:** one variable per hue tile (counts equal-hue permutations as different solutions; rejected by
  decision 8); the wave's order as variable order (depends on the arrangement, which `ProductSearch` does not allow).

## S5 — Failure order of the judgement

- **Decision:** `impossible` first on a certified level; otherwise the wave is followed from the source and the first
  ending decides: a fork gives `forked(at:squares:)`, a stop with squares unlit gives `stalled(at:covered:)`, a stop
  with every open square lit gives `solved`.
- **Rationale:** decision 6; one judgement, one reason, as every round-three core reports.

## S6 — Pins predicted before the first build

- **Decision:** an independent Python model (outside the repository) computed: the fixture's 720 arrangements, all
  reachable from the start; the unique solution 0 5 10 / 1 8 3 / 6 11 4 reached by the swaps r2c0–r2c1, r2c1–r2c2,
  r1c2–r2c2, r0c2–r1c2, the only shortest sequence (4 swaps; the farthest arrangement is 15 swaps away); 5 swaps
  allowed at the start; the start judgement `stalled(at: 1, covered: 2)`; the outcome counts (solved 1; stalled with
  2 lit 600, 3 lit 96, 5 lit 12, 6 lit 6, 7 lit 4, 8 lit 1); and all three counterexamples as the spec writes them.
  The fingerprints, readout hash and judgement digest are predicted from the contract's canonical encoding before the
  first build and pinned after two agreeing host runs.
- **Rationale:** as at R03-G10-01 and R03-G11-01, a pin written before the first build is a prediction checked by the
  build, not a value copied from it.

## S7 — CI

- **Decision:** add `NeonMosaicRoute` to round-three host group c
  (`PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor`, ci.yml line 301).
- **Rationale:** the core-only targets live there; R03-G11-01's local mirror of group c (210 tests, 17 suites) passed.
- **Alternatives:** group a (carries four games with scene suites); a new group (one more runner for one small
  target).

## S8 — Undo, redo, restart and the judgement digest

- **Decision:** `SnapshotHistory` for undo and redo (restart pushes a snapshot like any swap, as in Sinewave
  Sculptor); `ReachableDigest.sha256(from:limit:line:successors:)` over the puzzle moves from the start arrangement,
  limit 4,096, the line being the arrangement and its judgement.
- **Rationale:** both are the committed shared pieces every round-three core since R03-G06/R03-G07 uses.
