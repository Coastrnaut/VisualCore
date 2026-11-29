# Feature Specification: R02-G24-02 — Crystal Quarry: level generator and solver witness

**Feature Branch**: `532-crystal-quarry-level-generator-and-solver-witness` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G24-02 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2402-###,
SC-R02G2402-###, T-R02G2402-###

**Input**: User description: the archived R02-G24-02 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Generate solvable seeded levels with certificates and difficulty metrics" for Crystal Quarry, with the canonical
overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/532-crystal-quarry-level-generator-and-solver-witness`; FR-R02G2402-###,
  SC-R02G2402-###, T-R02G2402-###.
- **Packaging (ADR-0009):** experience R02-G24 (`r02-g24.crystal-quarry`, free) in the one app; this feature extends the
  pure Crystal Quarry Core of feature 531 (module `Packages/ExperiencesRound02/CrystalQuarry`). No app target, bundle
  identifier, scheme or store listing.
- **Superseded parts of the source prompt:** price and "no IAP"; the Round 2 lock and per-round device campaign.
  **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Content count:** the canonical catalog is the 100-level manifest of the archived design (`python3
  scripts/planning_index.py levels --experience R02-G24`: 20 levels in each of bands 1 … 5, each with its planned seed
  and moves budget 8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by band, control emphases `expose gem`, `commit path`,
  `select fracture seam`, `rotate cleavage` and `split chunk`, 20 each; required concepts `Voronoi chunk adjacency`,
  `valid cut-set`, `gem survival`, `exposed seam connectivity` and `fracture action budget`, 20 each). The prompt's
  "content count 86" is a milestone figure inside that catalog, as for features 512 and 522.
- **Kernel:** every manifest budget (8 … 19) lies inside feature 531's budget range 1 … 24, and feature 531's cleavage
  set already bounds the move space (a split names a piece and a plane of the set, a lift names a piece), so no kernel
  extension is needed; the band profiles keep the lattice, seeds and planes small enough for the search's counted work
  bound.
- **Model:** feature 522 (Erosion Painter's content pipeline) and feature 512 (Mycelium Architect's) for manifest,
  generator, solver, witness files, digest and progression, adapted to the rock rules of feature 531.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
522's answers where the games agree (manifest table, seeded candidates, breadth-first minimal solver with a counted work
bound, witness files, pinned digest, split certification) and feature 531's kernel as built.

- Q: How is a level built from its manifest entry? → A: the 100 entries are a table in `CrystalQuarryManifest` with
  their provenance. Candidate c of entry n draws from `SeededRandom(seed: SeedDerivation.derive(plannedSeed, index:
  c))`, in this order: the lattice (the band's W × H), the seeds (the band's count, distinct cells), the bedrock (the
  seeds whose chunks hold a bottom-row cell, at most one, the lowest index), the cleavage planes (the band's count,
  distinct, each crossing at least one non-bedrock chunk), the plan (the band's length p: splits of non-bedrock pieces
  by planes of the set with both sides non-empty, then lifts of non-bedrock pieces after the splits, at least one lift,
  the emphasised kind first — `split chunk` and `select fracture seam` a split, `rotate cleavage` a split on a plane of
  a different direction from the first, `expose gem` a lift, `commit path` any kind). The plan's pieces, lifts, exposure
  and support are found with the kernel's own rock rules (a probe, since a level needs gems); a candidate whose lifts
  leave rock unsupported is skipped. The targets (the band's count) are cells the plan exposes below row 0, outside the
  bedrock chunk and lifted pieces, chosen by a seeded shuffle; the other gem nodes (the band's count) are cells in
  pieces the plan keeps; the seams are every pair of nodes within three cells, in ascending (a, b) order over the nodes
  in (row, column) order, at most 24; a seam the plan's splits cross is plain, the others critical with the band's
  chance; nodes outside lifted pieces are critical with the band's chance; the energy is the plan's cost plus the band's
  slack, at least 1 (an all-lift plan costs nothing); the budget is the manifest's. When fewer cells qualify than the
  band's count of targets or other nodes, or no pair of nodes lies within three cells, the candidate is skipped. The
  level must pass feature 531's initializer (else the candidate is skipped). Impact: FR-R02G2402-001, 007.
- Q: What are the band profiles? → A: band 1: lattice 5 × 4, 4 seeds, 3 planes, plan length 2, 1 target, 3 other nodes,
  energy slack 2; band 2: 6 × 5, 4 seeds, 3 planes, p 2, 2 targets, 3 others, slack 2; band 3: 6 × 5, 5 seeds, 4 planes,
  p 3, 2 targets, 4 others, slack 1; band 4: 7 × 6, 5 seeds, 4 planes, p 3, 3 targets, 4 others, slack 1; band 5: 8 × 6,
  6 seeds, 4 planes, p 4, 3 targets, 5 others, slack 0. Critical chance 1 in 2 for nodes and seams. The tutorial flag is
  set on levels 1 … 3. A candidate is emitted only when the solver's minimal plan has exactly p actions, its rock
  differs from the previous level's and its fingerprint is new; otherwise the next candidate (at most 1 024; beyond that
  the refusal `r02-g24.generation`). Impact: FR-R02G2402-001, 005, 007.
- Q: How does the solver find a minimal plan, and what proves nothing shorter wins? → A: breadth-first over plans by the
  number of actions from the start. Depth 0 is the empty plan. Depth d + 1 takes the plans of depth d in ascending order
  of their loss (ties keep their discovery order) and, from each, the puzzle contract's moves in their fixed order
  (feature 531, research R15), skipping plans already reached at any depth (a plan is its splits in order and its lifts
  as a set; reachability, never pruning by outcome); each new plan is judged on discovery by the kernel's commit report.
  Loss = 16 × the targets buried + 1 024 when the commit fails `energy`, `gem` or `collapse`. The first winning plan
  ends the search; the actions are its moves (with `select` before a split on another plane), then `commit`, replayed
  through the play, whose report must agree. Work = plans judged, bounded at 50 000 per candidate as a guard (over it
  the candidate is skipped; counted, never timed). Search depth: at most the band's p. The minimality proof is the count
  of plans at each smaller depth, every one judged and none winning. Impact: FR-R02G2402-002; SC-R02G2402-001, 002, 005.
- Q: What difficulty metrics are stored and what progression is required? → A: `CrystalQuarryDifficulty` holds the
  witness length (the plan's splits and lifts), the lattice cells, the chunks, the planes, the gem nodes, the targets,
  the critical nodes and seams, the energy slack, the move space (the number of moves from the start), the plans judged
  at smaller depths, the solver work and the nearest miss (the smallest loss among the plans judged at smaller depths,
  the start included). The catalog keeps R02-F24's standard `ProgressionRule` on the witness length; band means do not
  fall (by construction 2, 2, 3, 3, 4). Impact: FR-R02G2402-003, 005; SC-R02G2402-004.
- Q: What is in a witness file, how is the catalog identified and how is certification split? → A:
  `docs/games/crystal-quarry/levels/NNN.witness.json`, JSON schema 1 with sorted keys: number, the level's stored form,
  the actions (the plan's selects, splits and lifts, then `commit`), the state digest after every action (16 hex
  characters of the SHA-256 of the plan, the selected plane and the actions spent), the play fingerprints after `begin`
  (and `dismissTutorial` when the level has one) and after each action, the terminal report (the truth metric: the
  reachable exposed seam count, targets exposed of all, the pieces, supported pieces and support graph, the energy spent
  and left, the outcome), the counterexample (the depth one below the plan, the number of plans at that depth, none
  winning, and the nearest miss: its loss, its plan and its first failure in words), the difficulty and the candidates
  skipped. A test rebuilds every witness and compares bytes; it writes the files only with
  `CRYSTAL_QUARRY_WRITE_WITNESSES=1`. Decoding refuses newer schemas (`r02-g24.newer-schema`), damaged files, chunks
  that no longer match the seeds and witnesses that no longer replay (`r02-g24.witness`). The digest is
  `PuzzleCatalog<CrystalQuarryPuzzle>.digest(id: "crystal-quarry", identities:)` over the 100 fingerprints, pinned in a
  test. Certification tests are split into 20 groups of 5 levels, each under 10 s on a debug host build (measured
  locally, not asserted on CI); generated levels are cached per process. New refusals: `generation(Int)`
  (`r02-g24.generation`) and `witness(String)` (`r02-g24.witness`). The independent check of SC-R02G2402-002 enumerates
  every action sequence shorter than the plan through the puzzle contract's moves, with no visited set and no loss
  ordering, on the two levels with the smallest move space in each band: none wins. Impact: FR-R02G2402-004, 005, 006;
  SC-R02G2402-002, 003, 005, 006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every shipped level can be solved (Priority: P1) 🎯

A player opening any of the 100 levels can always win: some splits along the cleavage planes and some lifts, within the
moves budget and the energy, open every target gem to the air without breaking a critical seam, carrying a critical gem
away or leaving rock unsupported. The game has proof of it for every level, and proof that no fewer actions would do.

**Why this priority**: an unsolvable level breaks the game.

**Independent Test**: each level's stored witness actions, replayed from the start, win on the commit within the budget;
every action's resulting state equals the stored digest; the proof that fewer actions cannot win is re-checked.

**Acceptance Scenarios**:

1. **Given** any catalog level, **When** its witness is replayed and committed, **Then** the level is won within the
   budget.
2. **Given** any catalog level, **When** any plan reachable with fewer actions than the witness is committed, **Then**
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

Each level carries difficulty metrics from the solver's actual result: the actions the witness needs, the lattice size,
the chunks, the cleavage planes, the gem nodes, targets and critical parts, the energy slack, the plans searched and the
solver's work. Harder bands mean more chunks, more planes and longer plans working together, never faster reactions.

**Independent Test**: band by band, the mean witness length does not fall; the catalog keeps the progression rule.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the witness lengths are averaged per band, **Then** no band's mean is below the
   previous band's.

### User Story 4 - Honest witness files (Priority: P2)

For each level a witness file records the level, the winning actions, a digest of the state after every action, the
terminal commit report (the reachable exposed seam count and the stable chunk adjacency) and the counterexample proof
that fewer actions cannot win, with the nearest miss and why it fails. Any edited or fake witness is caught.

**Independent Test**: all 100 witness files match what the generator and solver produce now, byte for byte; an edited
file is refused.

**Acceptance Scenarios**:

1. **Given** the 100 witness files, **When** the witnesses are regenerated, **Then** every file matches byte for byte.
2. **Given** a witness file with one changed character, a newer schema or a damaged body, **When** it is decoded,
   **Then** it is refused with a named reason.

### Edge Cases

- **A seed whose candidate is unsuitable for its band:** the generator moves to the next candidate deterministically
  (at most 1 024) and records how many it skipped; no candidate within the bound is a named refusal.
- **A candidate whose start already exposes every target:** never emitted (the kernel refuses it).
- **More than one minimal plan:** allowed; the witness is the one the solver finds in its fixed order.
- **Adjacent levels with the same rock:** the later candidate is skipped.
- **A plan needing more actions than the budget, or a search over its work bound:** the candidate is skipped (counted
  work, never timed).
- **Splits in a different order:** distinct plans (the commit judges splits in order); lifts are a set, so lifts in a
  different order are one plan, judged once.
- **A split cost exactly at the energy left:** decided exactly by the kernel's integer rules; the generator and solver
  add no tolerance.
- **Damaged, newer or edited witness files:** refused with a named reason.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2402-001**: A generator MUST build each catalog level deterministically from its manifest number, seed, band
  and budget, from a winning plan drawn first; only levels the kernel accepts and the solver certifies within the budget
  MAY be emitted.
- **FR-R02G2402-002**: A solver MUST find a minimal sequence of actions after which committing wins, by a bounded search
  over plans by the number of actions from the start (the seeded lattice graph of pieces with cut-set path planning:
  each plan judged by feature 531's exact commit, with exposed-target constraints), with reachability checks (never
  pruning by outcome) and a loss built from the buried targets and failures guiding the order, with its work bounded
  and counted, and MUST prove that no shorter sequence wins; every plan it reports MUST be replayed through the kernel's
  play.
- **FR-R02G2402-003**: Each level MUST carry difficulty metrics (witness length, lattice cells, chunks, planes, gem
  nodes, targets, critical nodes and seams, energy slack, plans searched, solver work, nearest miss) derived from the
  level and the solver.
- **FR-R02G2402-004**: Each level MUST have a versioned witness record (level, actions, per-action state digests,
  terminal commit report with the reachable exposed seam count and the stable chunk adjacency, counterexample proof with
  the nearest miss and its failure); damaged, newer and edited files MUST be refused.
- **FR-R02G2402-005**: The catalog of 100 levels MUST have a digest pinned in tests and MUST satisfy the shared
  progression rule; band means of the witness length never fall.
- **FR-R02G2402-006**: Invalid requests MUST be refused with stable reason codes `r02-g24.*`; existing code MUST change
  only additively; every new public name is documented; the reference regression passes.
- **FR-R02G2402-007**: Each emitted level MUST differ from its neighbours in the manifest (its fingerprint differs and
  its rock is not the previous level's), so adjacent seeds give genuinely different puzzles.
- **FR-R02G2402-008**: The content invariant (every level has a replaying witness and its difficulty reflects the
  solver's actual work) and the novelty invariant (the mechanic is checked, not its name: every witness consists only of
  splits along cleavage planes and lifts judged by the commit, and removing any one action of the witness makes the
  commit fail) MUST each have a named direct test and a seeded neighbouring-input check.

### Key Entities

- **Manifest entry**: number, planned seed, band, moves budget, control emphasis, required concept.
- **Band profile**: lattice size, seeds, bedrock, planes, gem nodes, targets, critical parts, energy slack, budget
  slack, plan length.
- **Minimality proof**: every plan reachable with fewer actions, none of which wins.
- **Solver result**: the actions, the work counted, the proof, the nearest miss.
- **Difficulty**: witness length, lattice cells, chunks, planes, gem nodes, targets, critical parts, energy slack, plans
  searched, work, nearest miss.
- **Witness**: schema, the level's stored form, actions, per-action state digests, terminal commit report,
  counterexample, difficulty, skipped candidates.
- **Catalog**: the 100 levels in manifest order with a digest.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2402-001**: All 100 catalog levels are won by replaying their witness and committing, within the budget.
- **SC-R02G2402-002**: The minimality proof equals an independent brute-force check on sampled catalog levels (at least
  two per band).
- **SC-R02G2402-003**: Building the catalog twice gives identical levels and the pinned digest; each witness file
  matches the regenerated witness byte for byte.
- **SC-R02G2402-004**: The mean witness length does not fall from one band to the next; the catalog keeps its
  progression rule.
- **SC-R02G2402-005**: For every level, no plan reachable with fewer actions than its witness wins; edited, newer and
  damaged witness files are refused.
- **SC-R02G2402-006**: Existing tests pass unchanged; the reference regression passes 7 of 7; each unit test finishes in
  under 10 seconds on a debug host build, the catalog certification split as needed.
- **SC-R02G2402-007**: The content and novelty boundary tests pass on all 100 levels with their neighbouring-input
  checks.

## Assumptions

- The 100 witness files live in `docs/games/crystal-quarry/levels/NNN.witness.json` (the manifest's "Required
  artifact"); they are regenerated only by a test run with an explicit opt-in and checked byte for byte otherwise.
- "Seeded lattice graph with cut-set path planning and exposed target constraints" is read as: the pieces and their
  adjacency form the lattice graph; the solver searches plans breadth-first by action count, judges each with the
  kernel's exact commit (the cut set: the splits and their crossed seams; the exposed-target constraint: every target
  open) and accepts the first that wins; the level's seed and the recorded actions replay the certificate exactly; a
  loss built from buried targets only orders the search.
- The manifest's required concepts are covered by the kernel's rules: `Voronoi chunk adjacency` by the seed-nearest
  chunks and the support graph, `valid cut-set` by splits on cleavage planes with both sides non-empty and their crossed
  seams, `gem survival` by the gem failure, `exposed seam connectivity` by the exposed seam count, `fracture action
  budget` by the budget and the energy. The rows' "keep … outside the admissible zone" phrases (`inconsistent chunk
  identity`, `non-manifold shard`, `small chunk explosion`, `occluded seam`, `gem clipped away`) are met by canonical
  piece names, pieces made only of whole lattice cells, the bounded split count, exposure decided on the lattice (never
  on a rendered view) and the gem failure.
- The manifest's "counterexample that violates `Voronoi chunk adjacency`" is the nearest-miss proof plus a test that an
  edited witness whose chunks no longer match its seeds is refused.
- Levels are presented, hinted and played through later features (R02-G24-03 … 07); this feature draws nothing.
- Accessibility and observability: every generated level is named in words by feature 531's kernel; the witness files
  and difficulty metrics are the content pipeline's observable record; skipped candidates are counted, not hidden.
- The manifest's numbers, seeds, bands and budgets are copied from the project's own archived design; no third-party
  content is used.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Solvable seeded levels | FR-R02G2402-001, 002 |
| Solver: seeded lattice graph with cut-set path planning and exposed target constraints | FR-R02G2402-002 |
| Truth metric: reachable exposed seam count and stable chunk adjacency | FR-R02G2402-004 |
| Certificates (witness, counterexample, per-action digests) | FR-R02G2402-004 |
| Difficulty metrics | FR-R02G2402-003, 005 |
| Different puzzle from adjacent seeds | FR-R02G2402-007 |
| Quantize controls to legal values | FR-R02G2402-002 (moves are pieces and planes of the cleavage set) |
| Invariants INV-06 (content) and INV-12 (novelty) | FR-R02G2402-008; SC-R02G2402-007 |
| Schema migration, error handling | FR-R02G2402-004, 006 |
| Deterministic tests | SC-R02G2402-002, 003 |
| No Stage One breakage | FR-R02G2402-006 |

## Negative Requirements / Excluded scope

- No rendering, gestures, hints, adapter, catalog registration or persistence in this feature; no platform floating
  point in the generator or solver; no timed search bound; no content beyond the 100 manifest entries; no device run
  before ImplementationLock-100.
