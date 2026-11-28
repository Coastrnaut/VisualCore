# Feature Specification: R02-G23-02 — Erosion Painter: level generator and solver witness

**Feature Branch**: `522-erosion-painter-level-generator-and-solver-witness` (spec directory only; work on `main`)

**Created**: 2026-11-28

**Status**: Clarified

**Ledger gate**: R02-G23-02 (migration ledger, game feature of experience R02-G23) · ID namespace FR-R02G2302-###,
SC-R02G2302-###, T-R02G2302-###

**Input**: User description: the archived R02-G23-02 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Generate solvable seeded levels with certificates and difficulty metrics" for Erosion Painter, with the canonical
overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/522-erosion-painter-level-generator-and-solver-witness`; FR-R02G2302-###,
  SC-R02G2302-###, T-R02G2302-###.
- **Packaging (ADR-0009):** experience R02-G23 (`r02-g23.erosion-painter`, free) in the one app; this feature extends the
  pure Erosion Painter Core of feature 521 (module `Packages/ExperiencesRound02/ErosionPainter`). No app target, bundle
  identifier, scheme or store listing.
- **Superseded parts of the source prompt:** price and "no IAP"; the Round 2 lock and per-round device campaign.
  **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Content count:** the canonical catalog is the 100-level manifest of the archived design (`python3
  scripts/planning_index.py levels --experience R02-G23`: 20 levels in each of bands 1 … 5, each with its planned seed
  and moves budget 8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by band, control emphases `raise terrain`, `lower
  terrain`, `place rain`, `dig spillway` and `simulate erosion`, 20 each; required concepts `terrain+sediment ledger`,
  `positive water volumes`, `flow downhill constraint`, `outlet graph reachability` and `protected ridge preservation`,
  20 each). The prompt's "content count 76" is a milestone figure inside that catalog, as for features 502 and 512.
- **Kernel extension (additive):** every manifest budget (8 … 19) lies inside feature 521's budget range 1 … 24. A level
  may declare rain sites, the only cells on which the player may place clouds, so the solver searches, and proves
  minimality over, a bounded move space ("quantize … to legal values" in every manifest row). A level without rain
  sites keeps feature 521's behaviour, stored form and fingerprint.
- **Model:** feature 512 (Mycelium Architect's content pipeline) and feature 502 (Binary Gardens') for manifest,
  generator, solver, witness files, digest and progression, adapted to the erosion rules of feature 521.

## Clarifications

### Session 2026-11-28

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following features
512 and 502 where the games agree. Facts checked (read-only, 2026-11-28): feature 521's specification, data model and
contract (`ErosionPainterLevel` with a 4 … 16 grid, heights floor … ceiling ≤ 60, 1 … 3 edge outlets, ridges with
guards, basin, canyon of 1 … 32 cells with target drains and heights, tolerances t_d 0 … 2 and t_h 0 … 4, editable
cells, reserve 0 … 64, up to 6 placed clouds besides 0 … 8 fixed rain cells, rain 1 … 8, rate k 1 … 4, capacity q
k … 8, epochs 1 … 32, budget 1 … 24; the judge flood → ridge → drainage → depth; `ErosionPainterPuzzle` whose moves are
the legal raises, lowers, spillways, rains and clearRains while actions are left); the kernel is installed with
R02-G23-01 (56 host tests); R02-F24's `PuzzleCatalog.digest(id:identities:)` and the standard `ProgressionRule` (drop at
most 1, jump at most 3); `SeedDerivation.derive(_:index:)` and `SeededRandom`; the canonical manifest's 100 entries
(bands 1 … 5 × 20, budgets as above, five control emphases and five required concepts, 20 each). The search sizes below
are arithmetic bounds, not measurements; the first implementation task runs the real generator and solver over the real
100 entries and records in research.md R4 the largest candidate index per band, the work per level and for the catalog,
the witness lengths by band and the slowest level and group of five; a profile value changed there is written back into
this section, research.md, data-model.md and plan.md in the same commit.

- Q: How does the kernel change, and what is a rain site? → A: the level gains optional rain sites, 2 … 12 distinct
  cells that are not outlets and carry no fixed rain, stored in ascending (row, column); with rain sites, `rain(cell)`
  on a cell that is not a rain site is refused `r02-g23.action` ("not a rain site") by the play and is not a move of the
  puzzle contract; without rain sites (the default, omitted from the stored form) a level encodes, fingerprints and
  plays exactly as in feature 521. The level refuses "rain site count", "rain site" (off the board) and "rain site
  taken" (an outlet or a fixed rain cell) after feature 521's range and overlap checks and before "nothing playable",
  "no rain" and "already won" (a level with rain sites counts them as rainable cells). Every catalog level declares rain
  sites. Impact: FR-R02G2302-009; SC-R02G2302-007.
- Q: How is a level built from its manifest entry? → A: the 100 entries are a table in `ErosionPainterManifest` with
  their provenance. Candidate c of entry n draws from `SeededRandom(seed: SeedDerivation.derive(plannedSeed, index:
  c))`, in this order: the grid (the band's side W = H), the floor 0 and the ceiling 40, one outlet on the bottom edge
  (column 1 … W − 2), the start heights (a table-land falling toward the outlet: 10 + 2 · (row distance to the bottom)
  + (column distance to the outlet), plus a seeded bump 0 … the band's relief per cell, clamped to the ceiling), the
  editable cells (the band's count, distinct, not the outlet), the rain sites (the band's count, distinct, not the
  outlet), one fixed rain cell (not the outlet, not a rain site), the rain amount, the erosion rate, the capacity and
  the epochs (the band's ranges), the reserve (the band's), the plan (the band's length p of actions, each a raise,
  lower or spillway on an editable cell or a rain on a free rain site, the emphasised kind first — `raise terrain` a
  raise, `lower terrain` a lower, `dig spillway` a spillway, `place rain` a rain, `simulate erosion` any kind — the
  rest drawn uniformly among the kinds still possible, never two edits that cancel). The winning arrangement is the
  plan. It is run on a probe level (no ridges, basin or canyon judged; a placeholder canyon) to get the final heights
  and drains. The canyon is the cells, other than the outlet, that drain toward a neighbour on the final heights and
  carried flow in the last epoch, in ascending (row, column), at most the band's canyon length, always including the
  cell whose height changed most (ties by cell order); each canyon cell's target drain and height are its final drain
  and height. The ridges (at most the band's count, fewer when fewer cells qualify) are the first cells, in ascending
  (row, column), other than the outlet, canyon and editable cells, whose height never fell in the run, with the guard
  their lowest height in the run; the basin (at most the band's count, likewise) is the first cells, other than the
  outlet, ridges, canyon and editable cells, that never were a pit receiving water. Tolerances t_d and t_h are the
  band's. Band profiles (side, relief, editable cells, rain sites, rain a, rate k, capacity q, epochs, reserve, canyon
  length, ridges, basin cells, t_d, t_h, plan p): band 1 (6, 1, 3, 2, 2 … 3, 1, 2 … 3, 4 … 6, 4, 6, 1, 1, 0, 1, 1),
  band 2 (7, 2, 4, 3, 2 … 3, 1 … 2, 2 … 4, 5 … 7, 6, 8, 1 … 2, 1 … 2, 0 … 1, 1, 2), band 3 (8, 2, 5, 3, 2 … 4, 1 … 2,
  2 … 4, 5 … 8, 8, 10, 2, 2, 0 … 1, 0 … 1, 3), band 4 (9, 3, 6, 4, 3 … 4, 1 … 2, 3 … 5, 2 … 4, 10, 12, 2 … 3, 2, 0 …
  1, 0 … 1, 3), band 5 (10, 3, 6, 4, 3 … 5, 1 … 2, 3 … 6, 1 … 3, 12, 12, 3, 2 … 3, 0, 0 … 1, 4). Cloud limit = the
  plan's rains plus 1 (at most 6); budget = the manifest's; ids `erosion-painter-NNN`; tutorial on levels 1 … 3;
  difficulty = band. A candidate is skipped when the level rules refuse it (including a start that already wins), its
  grid (start heights, outlet, editable cells, rain sites) equals the previous level's, the solver's minimal plan is
  not p actions long, or the plan does not win through the play; at most 4 096 candidates, then `generation(n)`.
  Impact: FR-R02G2302-001, 007; SC-R02G2302-001, 003, 004.
- Q: How does the solver find a minimal plan, and what proves nothing shorter wins? → A: breadth-first over
  arrangements by the number of actions from the start (the shortest path in the graph of arrangements). Depth 0 is
  the start. Depth d + 1 takes the arrangements of depth d in ascending order of their loss (ties keep their discovery
  order) and, from each, the puzzle contract's moves in its fixed order (research R14 of feature 521), skipping
  arrangements already reached at any depth (reachability, never pruning by outcome); each new arrangement is judged
  on discovery by the kernel's erosion. Loss = 16 × max(0, the canyon cells draining elsewhere than their target −
  t_d) + 4 × Σ over canyon cells of max(0, |h − target| − t_h) + 1 024 when the run fails `flood` or `ridge`. The
  first winning arrangement ends the search; the plan is its path of moves, then `run`, replayed through the play,
  whose report must agree. Work = arrangements judged, bounded at 20 000 per candidate as a guard (over it the
  candidate is skipped; counted, never timed). Search depth: at most the band's p. The minimality proof is the count
  of arrangements at each smaller depth, every one judged and none winning. Impact: FR-R02G2302-002; SC-R02G2302-001,
  002, 005.
- Q: What difficulty metrics are stored and what progression is required? → A: `ErosionPainterDifficulty` holds the
  witness length, the canyon cells, the board cells, the ridges, the basin cells, the editable cells, the rain sites, the
  move space (the number of moves from the start), the arrangements judged at smaller depths, the solver work and the
  nearest miss (the smallest loss among the arrangements judged at smaller depths, the start included). The catalog
  keeps R02-F24's standard `ProgressionRule` on the witness length; band means do not fall (by construction 1, 2, 3, 3,
  4). Impact: FR-R02G2302-003, 005; SC-R02G2302-004.
- Q: What is in a witness file, how is the catalog identified and how is certification split? → A:
  `docs/games/erosion-painter/levels/NNN.witness.json`, JSON schema 1 with sorted keys: number, the level's stored form,
  the actions (the plan, then `run`), the state digest after every action (16 hex characters of the SHA-256 of the
  arrangement and the actions spent), the play fingerprints after `begin` (and `dismissTutorial` when the level has one)
  and after each action, the terminal report (the truth metric: the material ledger — ground, reserve, exported, total —
  the outlet drainage graph of the final heights, the canyon depths against their targets, the ridge heights against
  their guards, the basin water, the outcome), the counterexample (the depth one below the plan, the number of
  arrangements at that depth, none winning, and the nearest miss: its loss, its arrangement and its first failure in
  words), the difficulty and the candidates skipped. A test rebuilds every witness and compares bytes; it writes the
  files only with `EROSION_PAINTER_WRITE_WITNESSES=1`. Decoding refuses newer schemas (`r02-g23.newer-schema`), damaged
  files, a ledger that does not balance and witnesses that no longer replay (`r02-g23.witness`). The digest is
  `PuzzleCatalog<ErosionPainterPuzzle>.digest(id: "erosion-painter", identities:)` over the 100 fingerprints, pinned in a
  test. Certification tests are split into 20 groups of 5 levels, each under 10 s on a debug host build (measured
  locally, not asserted on CI); generated levels are cached per process. New refusals: `generation(Int)`
  (`r02-g23.generation`) and `witness(String)` (`r02-g23.witness`). The independent check of SC-R02G2302-002 enumerates
  every action sequence shorter than the plan through the puzzle contract's moves, with no visited set and no loss
  ordering, on the two levels with the smallest move space in each band: none wins, and the arrangements first reached
  at each length equal the solver's count. INV-06 and INV-12 get `testErosionPainterContentBoundary` and
  `testErosionPainterNoveltyBoundary`, each with a seeded neighbouring-input check. Impact: FR-R02G2302-004, 005, 006,
  008; SC-R02G2302-002, 003, 005, 006, 007.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every shipped level can be solved (Priority: P1) 🎯

A player opening any of the 100 levels can always win: some raises, lowers, spillways and rain clouds, within the moves
budget, make the rain carve the target canyon within the tolerances without wearing away a protected ridge or flooding
the basin. The game has proof of it for every level, and proof that no fewer actions would do.

**Why this priority**: an unsolvable level breaks the game.

**Independent Test**: each level's stored witness actions, replayed from the start, win on the run within the budget;
every action's resulting state equals the stored digest; the proof that fewer actions cannot win is re-checked.

**Acceptance Scenarios**:

1. **Given** any catalog level, **When** its witness is replayed and the erosion is run, **Then** the level is won within
   the budget.
2. **Given** any catalog level, **When** any arrangement reachable with fewer actions than the witness is run, **Then**
   none wins.
3. **Given** a catalog level, **When** the solver runs again, **Then** it finds the same witness.

### User Story 2 - Levels come from their planned seeds (Priority: P1)

Each level is built from its manifest seed, band and budget the same way on every build; a changed rule or seed changes
the pinned fingerprints and fails the checks.

**Independent Test**: building the catalog twice gives identical levels; the catalog digest equals the pinned value.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** the catalog is built twice, **Then** every level and the digest are identical.
2. **Given** a manifest entry whose candidates are unsuitable, **When** the generator runs, **Then** it moves to the
   next candidate deterministically and records how many it skipped.

### User Story 3 - Difficulty that means something (Priority: P2)

Each level carries difficulty metrics from the solver's actual result: the actions the witness needs, the canyon cells,
the board size, the ridges and basin cells, the editable cells, rain sites and move space, the arrangements searched and
the solver's work. Harder bands mean longer canyons, tighter tolerances and more edits working together, never faster
reactions.

**Independent Test**: band by band, the mean witness length does not fall; the catalog keeps the progression rule.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the witness lengths are averaged per band, **Then** no band's mean is below the
   previous band's.

### User Story 4 - Honest witness files (Priority: P2)

For each level a witness file records the level, the winning actions, a digest of the state after every action, the
terminal erosion report (the material ledger of terrain and carried ground and the outlet drainage graph) and the
counterexample proof that fewer actions cannot win, with the nearest miss and why it fails. Any edited or fake witness
is caught.

**Independent Test**: all 100 witness files match what the generator and solver produce now, byte for byte; an edited
file is refused.

**Acceptance Scenarios**:

1. **Given** the 100 witness files, **When** the witnesses are regenerated, **Then** every file matches byte for byte.
2. **Given** a witness file with one changed character, a newer schema or a damaged body, **When** it is decoded,
   **Then** it is refused with a named reason.

### Edge Cases

- **A seed whose candidate is unsuitable for its band:** the generator moves to the next candidate deterministically
  (at most 4 096) and records how many it skipped; no candidate within the bound is a named refusal.
- **A candidate whose starting arrangement already wins:** never emitted (the kernel refuses it).
- **More than one minimal arrangement:** allowed; the witness is the one the solver finds in its fixed order.
- **Adjacent levels with the same board:** the later candidate is skipped.
- **A plan needing more actions than the budget, or a search over its work bound:** the candidate is skipped (counted
  work, never timed).
- **A cloud on a cell that is not a rain site, in a level with rain sites:** refused by the play and absent from the
  solver's moves.
- **A ridge exactly at its guard or a canyon depth exactly at its tolerance:** decided exactly by the kernel's integer
  rules; the generator and solver add no tolerance.
- **Damaged, newer or edited witness files:** refused with a named reason.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2302-001**: A generator MUST build each catalog level deterministically from its manifest number, seed, band
  and budget, from a winning arrangement drawn first; only levels the kernel accepts and the solver certifies within the
  budget MAY be emitted.
- **FR-R02G2302-002**: A solver MUST find a minimal sequence of actions after which running the erosion wins, by a bounded
  search over arrangements by the number of actions from the start (each arrangement judged by feature 521's iterative
  heightfield transport with its deterministic hydraulic rules and seed replay), with reachability checks (never pruning
  by outcome) and an erosion loss guiding the order, with its work bounded and counted, and MUST prove that
  no shorter sequence wins; every plan it reports MUST be replayed through the kernel's play.
- **FR-R02G2302-003**: Each level MUST carry difficulty metrics (witness length, canyon cells, board cells, ridges, basin
  cells, editable cells, rain sites, move space, arrangements searched, solver work, nearest miss) derived from the level and the solver.
- **FR-R02G2302-004**: Each level MUST have a versioned witness record (level, actions, per-action state digests,
  terminal erosion report with the material ledger and the outlet drainage graph, counterexample proof with the nearest
  miss and its failure); damaged, newer and edited files MUST be refused.
- **FR-R02G2302-005**: The catalog of 100 levels MUST have a digest pinned in tests and MUST satisfy the shared
  progression rule; band means of the witness length never fall.
- **FR-R02G2302-006**: Invalid requests MUST be refused with stable reason codes `r02-g23.*`; existing code MUST change
  only additively; every new public name is documented; the reference regression passes.
- **FR-R02G2302-007**: Each emitted level MUST differ from its neighbours in the manifest (its fingerprint differs and
  its board is not the previous level's), so adjacent seeds give genuinely different puzzles.
- **FR-R02G2302-008**: The content invariant (every level has a replaying witness and its difficulty reflects the
  solver's actual work) and the novelty invariant (the mechanic is checked, not its name: every witness consists only of
  height edits and clouds judged by the erosion, and removing any one action of the witness makes the run fail) MUST
  each have a named direct test and a seeded neighbouring-input check.
- **FR-R02G2302-009**: A level MAY declare rain sites; with them, clouds MUST be placed only on rain sites and clouds
  elsewhere MUST be refused; a level without rain sites MUST encode, fingerprint and play exactly as in feature 521.

### Key Entities

- **Manifest entry**: number, planned seed, band, moves budget, control emphasis, required concept.
- **Band profile**: board size, height relief, outlets, ridges, basin, canyon length, editable cells, rain sites,
  rain, rate and capacity ranges, epochs, tolerances, budget slack, plan length.
- **Minimality proof**: every arrangement reachable with fewer actions, none of which wins.
- **Solver result**: the actions, the work counted, the proof, the nearest miss.
- **Difficulty**: witness length, canyon cells, board cells, ridges, basin cells, editable cells, rain sites, move
  space, arrangements searched, work, nearest miss.
- **Witness**: schema, the level's stored form, actions, per-action state digests, terminal erosion report (ledger and
  outlet graph), counterexample, difficulty, skipped candidates.
- **Catalog**: the 100 levels in manifest order with a digest.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2302-001**: All 100 catalog levels are won by replaying their witness and running the erosion, within the
  budget.
- **SC-R02G2302-002**: The minimality proof equals an independent brute-force check on sampled catalog levels (at least
  two per band).
- **SC-R02G2302-003**: Building the catalog twice gives identical levels and the pinned digest; each witness file
  matches the regenerated witness byte for byte.
- **SC-R02G2302-004**: The mean witness length does not fall from one band to the next; the catalog keeps its
  progression rule.
- **SC-R02G2302-005**: For every level, no arrangement reachable with fewer actions than its witness wins; edited, newer
  and damaged witness files are refused.
- **SC-R02G2302-006**: Existing tests pass unchanged; the reference regression passes 7 of 7; each unit test finishes in
  under 10 seconds on a debug host build, the catalog certification split as needed.
- **SC-R02G2302-007**: The content and novelty boundary tests pass on all 100 levels with their neighbouring-input
  checks; a level with rain sites round-trips with its fingerprint and refuses an off-site cloud, and a level
  without them keeps its feature-521 fingerprint.

## Assumptions

- The 100 witness files live in `docs/games/erosion-painter/levels/NNN.witness.json` (the manifest's "Required
  artifact"); they are regenerated only by a test run with an explicit opt-in and checked byte for byte otherwise.
- "Iterative heightfield transport with deterministic hydraulic approximations and seed replay" is read as: the solver
  searches arrangements breadth-first by action count, judges each with the kernel's exact epoch-by-epoch erosion (the
  iterative transport) and accepts the first whose run wins; the level's seed and the recorded actions replay the
  certificate exactly; a loss built from the canyon's depth and drainage misses only orders the search.
- The manifest's required concepts are covered by the kernel's rules: `terrain+sediment ledger` by the conserved
  material ledger, `positive water volumes` by whole-number rain and flow that are never negative, `flow downhill
  constraint` by the strict-drop drainage, `outlet graph reachability` by the drainage graph judged against the target,
  `protected ridge preservation` by the ridge failure. The rows' "keep … outside the admissible zone" phrases (`terrain
  LOD alters scoring`, `material mass leaks`, `unbounded erosion`, `grid edge inflow bug`, `CPU-GPU visual discrepancy`)
  are met by the kernel judging only its integer heights (never a rendered level of detail), the exact ledger, the cut
  limit and capacity, the closed grid edge (water leaves only at outlets, none flows in) and later rendering features
  drawing the kernel's report.
- The manifest's "counterexample that violates `terrain+sediment ledger`" is the nearest-miss proof plus a test that an
  altered ledger is refused: the kernel can never violate its ledger, so the counterexample shows an edited witness whose
  ledger no longer balances being refused.
- Levels are presented, hinted and played through later features (R02-G23-03 … 07); this feature draws nothing.
- Accessibility and observability: every generated level is named in words by feature 521's kernel; the witness files
  and difficulty metrics are the content pipeline's observable record; skipped candidates are counted, not hidden.
- The manifest's numbers, seeds, bands and budgets are copied from the project's own archived design; no third-party
  content is used.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Solvable seeded levels | FR-R02G2302-001, 002 |
| Solver: iterative heightfield transport with deterministic hydraulics and seed replay | FR-R02G2302-002 |
| Truth metric: mass ledger terrain + sediment and outlet graph | FR-R02G2302-004 |
| Certificates (witness, counterexample, per-action digests) | FR-R02G2302-004 |
| Difficulty metrics | FR-R02G2302-003, 005 |
| Different puzzle from adjacent seeds | FR-R02G2302-007 |
| Quantize controls to legal values | FR-R02G2302-009 |
| Invariants INV-06 (content) and INV-12 (novelty) | FR-R02G2302-008; SC-R02G2302-007 |
| Schema migration, error handling | FR-R02G2302-004, 006, 009 |
| Deterministic tests | SC-R02G2302-002, 003 |
| No Stage One breakage | FR-R02G2302-006 |

## Negative Requirements / Excluded scope

- No rendering, gestures, hints, adapter, catalog registration or persistence in this feature; no platform floating
  point in the generator or solver; no timed search bound; no content beyond the 100 manifest entries; no device run
  before ImplementationLock-100.
