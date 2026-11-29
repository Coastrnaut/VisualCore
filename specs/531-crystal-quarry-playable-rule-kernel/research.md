# Research: R02-G24-01

- **R1 Actions, not seconds.** Decision: the kernel counts planning actions and one commit; the catalog's 0.008333 s
  timestep is the presentation clock of later features. Rationale: an exact rule; no clock and no floating point
  decides a split, an exposure or an outcome. Alternatives: a timed brittle-fracture simulation (rounding and step
  size would change where the rock breaks).
- **R2 A square lattice cross-section with four neighbours.** Decision: cells (column, row) from (0, 0) at the top left,
  W 4 … 12 by H 4 … 10; neighbours numbered clockwise from north, 0 N … 3 W; the open face lies above row 0, the bed
  below row H − 1, the sides are quarry walls. Rationale: the source's "bounded convex chunks" judged on one exact
  section; four neighbours make cut length, exposure and support plain edge counts. Alternatives: a voxel volume (the
  depth is an extrusion of later features and never changes the judged state); eight neighbours (diagonal contacts make
  "touching" ambiguous for support).
- **R3 Voronoi chunks on the lattice.** Decision: 3 … 12 seeds at distinct cells, kept in level order; a cell belongs to
  the seed of least squared distance Δc² + Δr², ties to the lower seed index; every chunk must be edge-connected, else
  the level is refused `r02-g24.level`; 0 … 3 seeds are bedrock and every bedrock chunk must hold a cell of row H − 1.
  Rationale: the source's "deterministic Voronoi seeds" as a total function in whole numbers; the fixed tie-break means
  chunks never overlap; requiring bedrock on the bed makes FR-R02G2401-004's "touches the bedrock" and the
  clarification's "holds a row H − 1 cell" the same rule. Alternatives: Euclidean distance (√ is not whole); ties to the
  nearer seed by angle (needs trigonometry).
- **R4 Planes as (direction, offset) half-lattices.** Decision: a plane's low side is the cells with r < k
  (horizontal, k 1 … H − 1), c < k (vertical, k 1 … W − 1), c + r < k (rising, k 1 … W + H − 2) or c − r < k (falling,
  k −(H − 2) … W − 1); planes run between cell centres, so every cell lies on exactly one side; the cleavage set is 2 …
  16 distinct planes stored in ascending (direction, offset). Rationale: "split along known planes, not dynamic brittle
  simulation" in exact integer predicates; every offset in range crosses the lattice. Alternatives: arbitrary rational
  lines (cells on a line need a rule; offsets are unbounded).
- **R5 Cut cost by separated edges.** Decision: a split's energy cost is the number of edge-adjacent cell pairs of the
  split piece lying on different sides (1 … W · H). Rationale: the length of rock broken, counted exactly; a straight
  plane separates at most 2 · min(W, H) pairs, so the cost is well inside the energy range 1 … 99. Alternatives: the
  number of cells on the smaller side (rewards long thin cuts that break as much rock).
- **R6 Pieces named by their first cell.** Decision: a piece is a set of cells of one chunk (pieces never cross chunks,
  as splits only divide); its name is its first cell in ascending (row, column) order; a split is stored as (piece name,
  plane), a lift as the piece name, so plans need no ids. A split side need not be edge-connected: it is one piece (the
  rock behind the section holds it together). Rationale: names are stable under every action the play accepts (R7) and
  equal plans have equal stored text.
- **R7 Name stability.** Decision: `split(cell)` is refused `.action` on a lifted piece and `unsplit` is refused while a
  lifted piece holds a cell of the piece its split divided; lifts are kept in ascending name order, which is their plan
  order. Rationale: a lift always names a current piece, so no action silently retargets a lift; one canonical order
  keeps the puzzle's positions free of permutations. Alternatives: re-resolving lifts after each change (two lifts could
  fall onto one piece).
- **R8 Exposure and support.** Decision: a cell is exposed when it is in row 0 or a neighbour lies in a lifted piece; a
  node inside a lifted piece is removed (neither exposed nor buried) and a seam with a removed node is not exposed.
  Support is the least fixed point: a remaining piece holding a row H − 1 cell is supported, and a remaining piece
  sharing an edge with a supported piece is supported; the support graph is the edge adjacency of remaining pieces.
  Rationale: the source's truth metric "reachable exposed seam count and stable chunk adjacency" as exact predicates;
  with an empty plan every piece is supported (the lattice is edge-connected), so a level can only fail at load by
  exposing every target.
- **R9 Commit order.** Decision: splits in plan order: a cost above the energy left fails `energy` (equal is allowed),
  then a split crossing a critical seam fails `gem`; then lifts in ascending piece-name order: a lift holding a critical
  node fails `gem`; then the first unsupported remaining piece by name fails `collapse`; then the first target node not
  exposed in ascending (row, column) fails `buried`; otherwise won. Rationale: the order the planned work happens; the
  earliest failure is named with its step, place and value.
- **R10 The report shows the whole plan.** Decision: the report applies every planned split (energy spent = Σ costs,
  energy left = energy − spent, negative only when a step failed `energy`) and every lift, and names the first failure.
  Rationale: the player sees the rock the plan would leave, and the predicted outcome is exactly the commit's.
- **R11 Commit as the commitment.** Decision: `split` and `lift` cost one action each; `select`, `rotate`, `unsplit`,
  `unlift` spend nothing and never refund an action; `commit` spends nothing, is allowed with the budget spent and ends
  the level won or failed; every accepted action is recorded and undoable; undo from failed returns to playing with the
  plan before the commit; a won level is final. An action that changes nothing (selecting the selected plane, rotating
  with one direction in the set) is refused `.action`. Rationale: as features 511 and 521; FR-R02G2401-006 validates
  "change".
- **R12 Selection.** Decision: the play starts with the first plane of the cleavage set selected; `rotate` moves to the
  first plane of the next direction present (horizontal → vertical → rising → falling → horizontal); the selection is
  part of the play's fingerprint but not of the plan. Rationale: the manifest's `rotate cleavage` and `select fracture
  seam` as exact, stored state.
- **R13 Where the tests run.** Decision: CI half b of `round02-host-tests` gains `|CrystalQuarry` after
  `ErosionPainter`; locally chunk 1 (`VoxelOrigami|MyceliumArchitect|ErosionPainter`, 117 s at R02-G23-10) becomes
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`. The filter word `CrystalQuarry` matches no other
  game's type or test names (Amethyst Escape's and Faceted Forge's `…Crystal…` names do not contain it). Rationale: the
  new tests run in exactly one CI half and one local chunk.
- **R14 Fingerprints.** Decision: the level fingerprint is SHA-256 (`StableHash`) of a canonical text of every level
  field in a fixed order (seeds in level order, nodes and planes ascending, seams by node indices); the play fingerprint
  is SHA-256 of schema, level fingerprint, plan, selected plane, actions spent, stage and failure; every record carries
  the previous and next fingerprints. Decode re-runs the initializer's checks and passes `.level` through; a fingerprint
  mismatch or broken JSON is `.malformed`.
- **R15 Search space for R02-G24-02.** Decision: the puzzle position is the plan plus actions spent; moves in a fixed
  order: `split(piece, plane)` for each plane of the cleavage set in ascending order and each piece in ascending name,
  then `lift(piece)` for each piece in ascending name; each skipping refused moves. `unsplit` and `unlift` are not moves
  (a plan they reach is reachable with fewer actions without them). Pieces are at most 12 + 24 = 36, so a move list
  holds at most 16 · 36 + 36 = 612 moves and R02-G24-02's fairness budget passes a `maxBranching` of at least 612.
  Rationale: "seeded lattice graph with cut-set path planning" searches these plans; the goal test is the kernel's
  predicted win.
- **R16 Budget from the start at 1 … 24.** Decision: the action budget range is 1 … 24 (the R02-G24 manifest needs
  8 … 19), as features 511 and 521; energy 1 … 99.
- **R17 Reference implementation and seeds.** Decision: the tests carry an independent reimplementation (chunks by
  brute-force nearest seed, splits by side predicate, cost by edge scan, support by repeated sweeps) compared on 500
  seeded runs; fixtures use `SeededRandom(seed: 2_531)`, neighbouring-input checks seed 2_536. Rationale: as feature
  521 (2_521, 2_526).
