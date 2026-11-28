# Research: R02-G23-01

- **R1 Epochs, not seconds.** Decision: the kernel counts whole erosion epochs 1 … E; the catalog's 0.016667 s timestep
  is the presentation clock of later features. Rationale: an exact clock; no floating point decides a rule.
  Alternatives: a continuous hydraulic simulation with a real time step (rounding would change which cell erodes).
- **R2 A square grid with four neighbours.** Decision: cells (column, row) from (0, 0) at the top left; neighbours
  numbered clockwise from north, 0 N … 3 W. Rationale: single-direction drainage over four neighbours gives a drainage
  graph a player can read and name ("drains east"); drops are plain height differences, so no diagonal weighting is
  needed. Alternatives: eight neighbours (diagonal drops need a √2 weight, which is not whole); multiple-flow routing
  (water split between neighbours needs division and makes the drainage graph a fuzzy set).
- **R3 Steepest single-direction routing.** Decision: each non-outlet cell drains to the neighbour of greatest strict
  drop, ties to the lower direction number; no strictly lower neighbour is a pit; outlets drain off the land.
  Rationale: the source's "water flux obeys local downhill differences" as a total function of the heights; strict
  drops make the routing acyclic (every edge goes strictly downhill), so the descending-height order visits every donor
  before its receiver.
- **R4 Processing order.** Decision: descending height, ties ascending (row, column). Rationale: a topological order of
  the acyclic drainage graph that is fixed and explainable; equal heights are never donor and receiver of each other.
- **R5 Capacity-capped erosion.** Decision: Q = q · F, e = min(k · F, Q − L, u), deposit L − Q when over capacity, with
  the cut limit u the drop to the receiver (h − floor at an outlet, 0 at a pit). Rationale: the source's "erode min(k ·
  flow, sediment capacity); deposition restores sediment" in whole numbers; the cut limit keeps a cut from going below
  its receiver's starting height, so erosion never opens a new pit in the middle of a channel and the floor clamp holds.
  Alternatives: slope-proportional capacity (needs division); unlimited cutting (creates pits and oscillation).
- **R6 Simultaneous update.** Decision: all of an epoch's changes are applied together at its end. Rationale: routing
  never sees a half-cut cell; the result does not depend on the order beyond the fixed topological order of loads.
- **R7 Pits keep everything.** Decision: a pit deposits its whole load and passes nothing on; its water pools (counted
  for the flood rule only). Rationale: closed basins fill with sediment over epochs, the honest physical behaviour; a
  pit in the flood basin is exactly "the target region floods".
- **R8 The material ledger.** Decision: ledger = Σ heights + reserve left + exported; raises take from the reserve,
  lowers and spillways return to it; erosion moves ground along the drainage graph; outlets export it. Rationale: the
  source's "clamps conserve material ledger" as an exact invariant tested after every edit and epoch.
- **R9 Judge order.** Decision: during the epochs, after routing: `flood`; after the epoch's changes: `ridge`; after the
  last epoch: `drainage`, then `depth`; otherwise won. Rationale: the earliest failure is named; a drainage miss is
  reported before depths, as the graph is the larger shape.
- **R10 Drainage judged on the final heights.** Decision: the canyon's drains are recomputed from the heights after the
  last epoch and compared with the target directions; up to t_d mismatches pass. Rationale: the canyon the player sees
  at the end is the one judged.
- **R11 Run as the commitment.** Decision: arrangement actions cost one action each and keep the level playing; `run`
  costs nothing, is allowed with the budget spent, and ends the level won or failed; the predicted outcome is reported
  after every action; undo from failed returns to playing with the arrangement before the run; a won level is final.
  Rationale: as features 501 and 511.
- **R12 Where the tests run.** Decision: CI half b of `round02-host-tests` gains `ErosionPainter`; locally chunk 1
  (`VoxelOrigami|MyceliumArchitect`, 78 s at R02-G22-10, the lightest) becomes
  `VoxelOrigami|MyceliumArchitect|ErosionPainter`. Rationale: the new tests run in exactly one CI half and one local
  chunk.
- **R13 Fingerprints.** Decision: the level fingerprint is SHA-256 of a canonical text of every level field in a fixed
  order (cell lists in ascending (row, column), heights row by row); the play fingerprint is SHA-256 of schema, level
  fingerprint, arrangement, actions spent, stage and failure; every record carries the previous and next fingerprints.
  Decode re-runs the initializer's checks and passes `.level` through; a fingerprint mismatch or broken JSON is
  `.malformed`.
- **R14 Search space for R02-G23-02.** Decision: the puzzle position is the arrangement plus actions spent; moves in a
  fixed order: raises on editable cells in ascending (row, column), then lowers likewise, then spillways likewise, then
  rains on cells in ascending (row, column), then clearRains of placed clouds; each skipping refused moves. R02-G23-02's
  fairness budget passes a `maxBranching` covering 4 · W · H + 6. Rationale: "iterative heightfield transport with
  deterministic hydraulic approximations and seed replay" searches these arrangements; the goal test is the kernel's
  predicted win.
- **R15 Budget from the start at 1 … 24.** Decision: the action budget range is 1 … 24 (the R02-G23 manifest needs
  8 … 19), as features 501 and 511.
