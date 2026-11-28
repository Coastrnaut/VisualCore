# Feature Specification: R02-G23-02 — Erosion Painter: level generator and solver witness

**Feature Branch**: `522-erosion-painter-level-generator-and-solver-witness` (spec directory only; work on `main`)

**Created**: 2026-11-28

**Status**: Draft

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
  (at most 1 024) and records how many it skipped; no candidate within the bound is a named refusal.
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
  checks; a level with sites round-trips with its fingerprint and refuses an off-site placement, and a level without
  them keeps its feature-511 fingerprint.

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
