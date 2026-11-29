# Feature Specification: R02-G25-02 — Starlight Surveyors: level generator and solver witness

**Feature Branch**: `542-starlight-surveyors-level-generator-and-solver-witness` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G25-02 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2502-###,
SC-R02G2502-###, T-R02G2502-###

**Input**: User description: the archived R02-G25-02 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Generate solvable seeded levels with certificates and difficulty metrics" for Starlight Surveyors, with the canonical
overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/542-starlight-surveyors-level-generator-and-solver-witness`; FR-R02G2502-###,
  SC-R02G2502-###, T-R02G2502-###.
- **Packaging (ADR-0009):** experience R02-G25 (`r02-g25.starlight-surveyors`, free) in the one app; this feature
  extends the pure Starlight Surveyors Core of feature 541 (module `Packages/ExperiencesRound02/StarlightSurveyors`).
  No app target, bundle identifier, scheme or store listing.
- **Superseded parts of the source prompt:** price and "no IAP"; the Round 2 lock, the per-round device campaign and
  the prior-round device prerequisites (no device run before ImplementationLock-100). **Device-only items:** none
  (pure logic). **Owner-only items:** none.
- **Content count:** the canonical catalog is the 100-level manifest of the archived design (`python3
  scripts/planning_index.py levels --experience R02-G25`: 20 levels in each of bands 1 … 5, each with its planned seed
  and moves budget 8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by band; control emphases `inspect parallax`, `commit
  alignment`, `rotate observatory`, `align aperture` and `move sightline`, 20 each; required concepts `pinhole
  projection residual`, `three-axis rotation bounds`, `aperture intersection`, `near-plane positive depth` and `target
  ray uniqueness`, 20 each; one target goal and one state family, `perspective projection alignment`, for all 100).
  The prompt's "content count 82" (the catalog's "82 solver-certified stages") is a milestone figure inside that
  catalog, as for features 512, 522 and 532 and as feature 541 already recorded.
- **Kernel:** every manifest budget (8 … 19) lies inside feature 541's budget range 1 … 24; the pose space, the zoom
  list (at most 7 settings), the turnable gimbals (1 … 3), the checkpoints (1 … 6) and the puzzle contract's fixed move
  order (turn x −1, x +1, y −1, y +1, z −1, z +1, zoom −1, zoom +1, lock; at most 9) already bound the move space, and
  the kernel measures each checkpoint at its own pose, so no kernel extension is needed.
- **Search bound (feature 541, research R15):** the whole pose space, 72 · 35 · 72 · 7 = 1,270,080 poses, exceeds the
  shared fairness budget's node limit of 1,000,000, so the solver never enumerates it: it searches only the poses
  reachable from the start within the band's plan length (never beyond the level's budget), and its work bound is
  stated and counted (FR-R02G2502-002).
- **Model:** feature 532 (Crystal Quarry's content pipeline, itself after 522 and 512) for manifest, generator, solver,
  witness files, digest and progression, adapted to the sky rules of feature 541.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
532's answers where the games agree (manifest table, seeded candidates, breadth-first minimal solver with a counted work
bound, witness files, pinned digest, split certification) and feature 541's kernel as built. Facts checked read-only in
committed code on 2026-11-29: the kernel (`Packages/ExperiencesRound02/StarlightSurveyors/Core`, five files) bounds a
level to 2 … 24 stars (1 … 8 designated, 0 … 4 bright; components −1024 … 1024), 1 … 8 lenses of radius 4 … 128 wholly
inside the viewport, near 1 … 256, 1 … 7 zoom settings from the seven quarters 4, 5, 6, 8, 10, 12, 16, 1 … 3 turnable
gimbals, 1 … 6 checkpoints of 1 … 4 pairs and a budget of 1 … 24; it refuses a start pose that wins and judges each
locked checkpoint alone at its own pose (`StarlightSurveyorsSky.checkpointReport`: depth, edge, aperture, then glare);
`StarlightSurveyorsPuzzle` (rules id `r02-g25-starlight-surveyors`) has the position (pose, locks, actions spent) and
the moves turn x −1 … z +1, zoom −1, zoom +1, lock; `StarlightSurveyorsError` has the codes `level`, `action`,
`budget`, `stage`, `stale`, `newer-schema` and `malformed` only. VisualCoreSimulation: `FairnessBudget` caps nodes at
1,000,000 and branching at 1,024; `PuzzleValidator.certify` searches breadth-first to `maxLength`, counts every state
it discovers (no early stop) and reports the shortest solution; `ProgressionRule.standard` allows a drop of 1 and a
jump of 3; `PuzzleCatalog.digest(id:identities:)` digests a catalog. The manifest has 100 rows, 20 per band, budgets
8 … 11 up to 16 … 19; emphasis and concept repeat with period 5 in manifest order (level n: `inspect parallax`, `commit
alignment`, `rotate observatory`, `align aperture`, `move sightline` for n mod 5 = 1, 2, 3, 4, 0), 4 of each per band.
Crystal Quarry's `Core/Content` (manifest, generator with `candidateBound` 1,024 and `drawTries` 64, solver with
`workBound` 50,000, difficulty, witness schema 1, cached catalog) is the model.

- Q: How is a level built from its manifest entry? → A: the 100 entries are a table in `StarlightSurveyorsManifest`
  with their provenance. Candidate c of entry n draws from `SeededRandom(seed: SeedDerivation.derive(plannedSeed,
  index: c))`, in this order: the turnable gimbals (the band's count, distinct, ascending); the zoom list (the band's
  count of consecutive settings of the seven, the first one drawn); the start pose (x and z in 0 … 71, y in −10 … 10,
  the zoom one of the list); the plan of the band's length p, action by action, uniformly among the kinds (a turnable
  gimbal or the zoom) that have a legal move at the current pose, in the puzzle contract's order; at a kind's first use
  its direction is drawn uniformly among its legal directions (−1 before +1) and kept, a kind whose kept direction is
  no longer legal (the zoom at the end of the list) drops out, and no legal kind fails the draw; so the plan never
  turns back and is a shortest path between its poses; the emphasis fixes the first action (`rotate
  observatory` a turn of the lowest turnable gimbal, `move sightline` of the highest, `inspect parallax` a zoom, the
  others drawn); the checkpoint positions (the last after action p, the others distinct in 1 … p − 1, ascending), each
  checkpoint's pose the plan's pose there; per checkpoint and pair in order a new lens and a designated star by feature
  541's construction (research R18): a centre with max(|Lx|, |Ly|) ≥ 64 and |Lx| + r ≤ 252, |Ly| + r ≤ 252, a depth d*
  in 384 … 512, the camera point c* aimed at it, w = round(R·c*, S) at the checkpoint pose, c recomputed by the kernel
  and the centre moved to (round(256·u), round(256·v)); then the bright stars, each aimed inside a lens of a drawn
  checkpoint at a pose one turn or zoom off that checkpoint's pose and kept only when it glares at no locked pose of
  the plan (at most 64 draws); then the plain stars (components in −1024 … 1024, not all zero). `align aperture` gives
  the last checkpoint's lenses the band's radius minus 4 (the level's tightest); `commit alignment` gives the level one
  checkpoint more than the band's. A candidate is skipped when a draw fails, the kernel's initializer refuses it, the
  plan does not win through the play, the solver's minimal plan is not exactly p turns and zooms within its work bound,
  or its sky or fingerprint equals the previous level's; at most 1,024 candidates, then the refusal
  `r02-g25.generation`. Impact: FR-R02G2502-001, 007, 009.
- Q: What are the band profiles? → A: band 1: gimbals 2, zoom settings 2, 1 checkpoint of 1 pair, plan length p 3,
  1 bright and 4 plain stars, lens radius 16, near 16; band 2: gimbals 2, zooms 3, 2 checkpoints of 1 pair, p 4,
  1 bright, 5 plain, radius 14, near 32; band 3: gimbals 3, zooms 3, 2 checkpoints of 2 pairs, p 5, 2 bright, 6 plain,
  radius 12, near 48; band 4: gimbals 3, zooms 4, 3 checkpoints of 2 pairs, p 6, 2 bright, 7 plain, radius 10, near
  64; band 5: gimbals 3, zooms 5, 3 checkpoints of 2 pairs, p 7, 3 bright, 8 plain, radius 8, near 64. One designated
  star and one lens per pair (at most 4 · 2 = 8 with `commit alignment`, at most 19 stars). The budget is the
  manifest's, so the slack is at least 5, 6, 7, 8, 9 by band; the tutorial flag is set on levels 1 … 3. The witness
  length is p in every band (3, 4, 5, 6, 7), so band means never fall and neighbours differ by at most 1, inside
  `ProgressionRule.standard`. Impact: FR-R02G2502-001, 003, 005; SC-R02G2502-004.
- Q: How does the solver find a minimal plan, and what proves nothing shorter wins? → A: breadth-first by turns and
  zooms over states (pose, checkpoints locked), visited across all depths. Layer 0 holds the start with none locked; the
  states of a layer are settled in discovery order; settling a state counts one unit of work; a state with every
  checkpoint locked wins and the first one settled ends the search; otherwise, when the next checkpoint passes at the
  state's pose (the kernel's checkpoint report: every pair inside its lens, no glare), the state with one more lock
  joins the same layer (a lock is free), and the turns and zooms in the puzzle contract's order add unvisited states to
  the next layer (reachability, never pruning by outcome; the failing lock is never taken, as it cannot be repaired).
  The search stops at the band's p, never beyond the budget. The actions are the path's turns, zooms and locks, then
  `commit`, replayed through the play, whose report must win and agree. `workBound` is 486,031 (Assumptions; over it the
  candidate is skipped, counted, never timed); with the band profiles the work is at most 5 · 2,239 = 11,195 (the poses
  within 7 turns and zooms on three gimbals and seven settings, five lock counts). The minimality proof is the count of
  states settled at each depth below the witness length, none with every checkpoint locked. The nearest miss is the
  state settled below the witness length (start included) with the most checkpoints locked, then the fewest failing
  pairs and glare entries of its next checkpoint at its pose, then the least sum of their aperture errors (exact
  fractions summed over a common denominator in 128-bit integers and compared in 256 bits; the witness stores the error
  of each pair, not the sum), then the earliest settled; its failure is the kernel's first failure with its pose locked
  for that checkpoint, in words. Impact: FR-R02G2502-002; SC-R02G2502-001, 005.
- Q: What difficulty metrics are stored, and which levels are re-checked independently? → A:
  `StarlightSurveyorsDifficulty` holds the witness length, its turns and its zooms, the checkpoints, the required pairs,
  the stars by kind, the lenses and the smallest radius, the turnable gimbals, the zoom settings, the poses settled
  within the witness length, the passing poses per checkpoint among them, the budget slack, the states settled at each
  smaller depth, the solver work and the nearest miss; the catalog keeps `ProgressionRule.standard` on the witness
  length. SC-R02G2502-002's independent check runs on the two levels with the least solver work in each band: in bands 1
  and 2 `PuzzleValidator.certify` over the full position with the witness's moves, uniqueness none and
  `FairnessBudget(minLength: p + checkpoints, maxLength: p + checkpoints, maxBranching: 9, nodeBudget: 1_000_000)` must
  be valid with the shortest p + checkpoints; in bands 3 … 5, where that search would exceed the node budget (bands 4
  and 5) or the 10 s test bound (band 3, up to 613,486 positions), an enumeration of every sequence of exactly p − 1
  turns and zooms through the puzzle contract (no visited set; at most 8⁶ = 262,144), each judged with every checkpoint
  locked at its earliest passing visited pose, finds no win (a shorter winning plan extends to p − 1 by turns after its
  last lock, which the commit never judges). Impact: FR-R02G2502-003, 005, 008; SC-R02G2502-002, 004.
- Q: What is in a witness file, how is the catalog identified and how is certification split? → A:
  `docs/games/starlight-surveyors/levels/NNN.witness.json`, JSON schema 1, sorted keys, pretty-printed, one final
  newline: number, the level's stored form, the actions (turns, zooms and locks, then `commit`), the state digest after
  every action (16 hex characters of the SHA-256 of `pose=[x,y,z,q];locks=[x,y,z,q],…;spent=s`, locks in lock order),
  the play fingerprints after `begin` (and `dismissTutorial` when the level has one) and after each action, the terminal
  report (per locked checkpoint its pose and per pair the star, lens, camera coordinates, u, v, reprojection residual
  and aperture intersection error as reduced fractions; the outcome), the counterexample (the depth one below the plan,
  the states settled there and at each smaller depth, none winning, and the nearest miss: its loss, actions and failure
  in words), the difficulty and the candidates skipped. A test rebuilds every witness and compares bytes; it writes
  files only with `STARLIGHT_SURVEYORS_WRITE_WITNESSES=1`. Decoding refuses newer schemas (`r02-g25.newer-schema`),
  damaged files and levels the kernel refuses (`r02-g25.malformed`, a refused level mapped to `malformed("level")`), and
  witnesses that no longer replay or differ from their recomputation (`r02-g25.witness`). The digest is
  `PuzzleCatalog<StarlightSurveyorsPuzzle>.digest(id: "starlight-surveyors", identities:)` over the 100 fingerprints,
  pinned in a test. Certification runs in 20 groups of 5 levels, each under 10 s on a debug host build (measured
  locally, not asserted on CI); the catalog is cached per process. New refusals: `generation(Int)`
  (`r02-g25.generation`) and `witness(String)` (`r02-g25.witness`). Impact: FR-R02G2502-004, 005, 006; SC-R02G2502-003,
  005, 006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every shipped level can be solved (Priority: P1) 🎯

A player opening any of the 100 levels can always win: some turns of the turnable gimbals and some zoom changes, within
the moves budget, reach a pose for each checkpoint, locked in order, at which every required starlight ray lies beyond
the near depth, inside the viewport and inside its lens, with no bright star glaring through a lens in use. The game
has proof of it for every level, and proof that no fewer turns and zooms would do.

**Why this priority**: an unsolvable level breaks the game.

**Independent Test**: each level's stored witness actions, replayed from the start through the kernel's play, win on the
commit within the budget; every action's resulting state equals the stored digest; the proof that fewer turns and
zooms cannot win is re-checked.

**Acceptance Scenarios**:

1. **Given** any catalog level, **When** its witness is replayed and committed, **Then** the level is won within the
   budget.
2. **Given** any catalog level, **When** any sequence of moves with fewer turns and zooms than the witness locks every
   checkpoint and commits, **Then** none wins.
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

Each level carries difficulty metrics from the solver's actual result: the turns and zooms the witness needs, the
checkpoints and required rays, the stars by kind, the lenses and their sizes, the turnable gimbals and zoom settings,
how many poses within the witness length pass each checkpoint, the budget slack, the states searched and the solver's
work. Harder
bands mean more gimbals, more checkpoints and longer plans working together, never faster reactions.

**Independent Test**: band by band, the mean witness length does not fall; the catalog keeps the progression rule.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the witness lengths are averaged per band, **Then** no band's mean is below the
   previous band's.

### User Story 4 - Honest witness files (Priority: P2)

For each level a witness file records the level, the winning actions, a digest of the state after every action, the
terminal commit report (each required ray's reprojection residual and aperture intersection error at its checkpoint)
and the counterexample proof that fewer turns and zooms cannot win, with the nearest miss and why it fails. Any edited
or fake witness is caught.

**Independent Test**: all 100 witness files match what the generator and solver produce now, byte for byte; an edited
file is refused.

**Acceptance Scenarios**:

1. **Given** the 100 witness files, **When** the witnesses are regenerated, **Then** every file matches byte for byte.
2. **Given** a witness file with one changed character, a newer schema or a damaged body, **When** it is decoded,
   **Then** it is refused with a named reason.

### Edge Cases

- **A seed whose candidate is unsuitable for its band:** the generator moves to the next candidate deterministically
  (at most 1,024 candidates) and records how many it skipped; no candidate within the bound is the refusal
  `r02-g25.generation`.
- **A candidate whose start pose already wins:** never emitted (the kernel's initializer refuses it).
- **More than one minimal plan:** allowed; the witness is the one the solver finds in its fixed move order.
- **A shorter plan than the band intends:** the candidate is skipped (its minimal length must be the band's).
- **Adjacent levels with the same sky:** the later candidate is skipped.
- **A plan needing more turns and zooms than the budget, or a search over its work bound:** the candidate is skipped
  (counted work, never timed).
- **Wrapping gimbals:** x and z turn through 355° to 0° and back; distances and plans go the short way round and a pose
  reached both ways is one pose.
- **The middle gimbal at ±85°:** a further turn is refused by the kernel, never treated as a turn; the gimbal never
  reaches lock.
- **A lock at a pose where its checkpoint fails:** can never be repaired by later moves (unlock is not a puzzle move,
  and a sequence using unlock is never shorter, research R15), so such a branch can never win; the proof says so.
- **A required ray exactly on a viewport edge, the lens rim or the near depth:** decided exactly by the kernel's
  integer rules (boundaries count as inside; depth must exceed near); the generator and solver add no tolerance.
- **Damaged, newer or edited witness files:** refused with a named reason.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2502-001**: A generator MUST build each catalog level deterministically from its manifest number, seed, band
  and budget, from a winning plan of checkpoint poses drawn first; only levels the kernel accepts and the solver
  certifies within the budget MAY be emitted.
- **FR-R02G2502-002**: A solver MUST find a minimal winning plan — the fewest turns and zooms (the actions that spend
  budget) after which every checkpoint is locked in order and the commit wins; locks are free and every winning plan
  holds exactly one lock per checkpoint — by a breadth-first search over the poses reachable from the start within the
  band's plan length, never beyond the budget (finite camera-angle and zoom quantization: 5° gimbal steps, x and z
  wrapping in 0 … 71, y in −17 … 17, the level's zoom list), each lock judged by feature 541's exact checkpoint measure
  (analytic projective ray intersection), with reachability checks (never pruning by outcome, except the exact rule
  that a failing lock cannot be repaired), with its work counted and bounded by a stated limit no larger than the
  shared fairness budget's node limit, and MUST prove that no plan with fewer turns and zooms wins; every plan it
  reports MUST be replayed through the kernel's play.
- **FR-R02G2502-003**: Each level MUST carry difficulty metrics (witness length in turns and zooms, its turns and its
  zooms, checkpoints, required pairs, stars by kind, lenses and the smallest lens radius, turnable gimbals, zoom
  settings, poses settled within the witness length, passing poses per checkpoint among them, budget slack, states
  settled at each smaller depth, solver work, nearest miss) derived from the level and the solver.
- **FR-R02G2502-004**: Each level MUST have a versioned witness record (level, actions, per-action state digests,
  play fingerprints, terminal commit report with each required pair's reprojection residual and aperture intersection
  error, counterexample proof at the depth one below the plan with the nearest miss below the witness length and its
  failure); damaged, newer and edited files MUST be refused.
- **FR-R02G2502-005**: The catalog of 100 levels MUST have a digest pinned in tests and MUST satisfy the shared
  progression rule; band means of the witness length never fall.
- **FR-R02G2502-006**: Invalid requests MUST be refused with stable reason codes `r02-g25.*`; existing code MUST change
  only additively; every new public name is documented; the reference regression passes.
- **FR-R02G2502-007**: Each emitted level MUST differ from its neighbours in the manifest (its fingerprint differs and
  its sky is not the previous level's), so adjacent seeds give genuinely different puzzles.
- **FR-R02G2502-008**: The content invariant (every level has a replaying witness and its difficulty reflects the
  solver's actual work) and the novelty invariant (the mechanic is checked, not its name: every witness consists only
  of gimbal turns, zoom changes and locks judged by the commit, and removing any one turn or zoom of the witness makes
  the commit fail) MUST each have a named direct test and a seeded neighbouring-input check.
- **FR-R02G2502-009**: Each level MUST realise its manifest row: its band is its difficulty, its budget is the
  manifest's, its control emphasis shapes the drawn plan, and its required concept is exercised by the level's rules
  (see Assumptions); the nearest-miss failure or an edited-witness refusal demonstrates the row's named counterexample.

### Key Entities

- **Manifest entry**: number, planned seed, band, moves budget, control emphasis, required concept, keep-out phrase,
  witness path.
- **Band profile**: turnable gimbals, zoom settings, checkpoints, pairs per checkpoint, stars by kind, lenses and radii,
  near depth, plan length.
- **Minimality proof**: for each smaller number of turns and zooms, the states reached and judged, none of which wins.
- **Solver result**: the actions, the work counted, the proof, the nearest miss.
- **Difficulty**: the metrics of FR-R02G2502-003.
- **Witness**: schema, the level's stored form, actions, per-action state digests, play fingerprints, terminal commit
  report, counterexample, difficulty, skipped candidates.
- **Catalog**: the 100 levels in manifest order with a digest.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2502-001**: All 100 catalog levels are won by replaying their witness and committing, within the budget.
- **SC-R02G2502-002**: The minimality proof equals an independent check that does not use the solver's search (the
  shared puzzle validator over the full position, locks included, in bands 1 and 2, exhaustive enumeration in bands
  3 … 5) on the two catalog levels with the least solver work in each band.
- **SC-R02G2502-003**: Building the catalog twice gives identical levels and the pinned digest; each witness file
  matches the regenerated witness byte for byte.
- **SC-R02G2502-004**: The mean witness length does not fall from one band to the next; the catalog keeps its
  progression rule.
- **SC-R02G2502-005**: For every level, no plan with fewer turns and zooms than its witness wins, and the solver's
  counted work stays within its stated bound; edited, newer and damaged witness files are refused.
- **SC-R02G2502-006**: Existing tests pass unchanged; the reference regression passes 7 of 7; each unit test's own work
  finishes in under 10 seconds on a debug host build, the catalog certification split as needed; the catalog build, a
  shared per-process fixture paid once by the first test that touches it (as feature 532), is measured locally and
  recorded in research R4, never asserted on CI.
- **SC-R02G2502-007**: The content and novelty boundary tests pass on all 100 levels with their neighbouring-input
  checks.

## Assumptions

- **What "minimal" counts:** the witness length is the number of turns and zooms (the budget-spending actions); locks
  cost nothing and every winning plan holds exactly as many locks as checkpoints, so a plan minimal in turns and zooms
  is also minimal in all puzzle moves (length plus the checkpoint count), and the shared puzzle validator's shortest
  length minus the checkpoint count equals the witness length. Unlock and commit are not moves (feature 541, R15).
- **Search and work bound:** the kernel measures each checkpoint at its own locked pose, so a state that matters is a
  pose and the number of checkpoints locked; a lock is taken only where its checkpoint passes (a failing lock can never
  be repaired, edge case above). The solver searches breadth-first by turns and zooms from the start, a lock moving to
  the next lock count at no cost (within the same depth), up to the band's plan length and never beyond the budget.
  Work = states settled, counted, never timed. Its bound follows by arithmetic: the poses within 19 turns and zooms of
  a start are at most 7 zoom settings × 9,919 gimbal offsets (the three-dimensional L1 ball of radius 19; wrapping
  never folds it since 19 < 36), i.e. 69,433, and with at most 6 checkpoints the lock counts number 7, so at most
  486,031 states, below the fairness budget's 1,000,000; a per-candidate guard at that limit skips a candidate rather
  than timing out. With the band profiles (p ≤ 7, at most 4 checkpoints) the work is at most 5 · 2,239 = 11,195
  states.
- **Generator by band (clarifications):** candidate c of entry n draws from a seeded random source derived from the
  planned seed and c: the turnable gimbals, the zoom list and the start, a plan of the band's length that never turns
  back (turns and zooms in the puzzle contract's order of kinds, the emphasis fixing the first), the checkpoint poses
  along it, then for each pair a lens and a designated star placed by feature 541's construction (research R18: a
  camera point inside the lens, the world direction from the exact basis, the lens centred on the recomputed
  projection), bright decoy stars that glare one turn or zoom off a checkpoint pose but at no locked pose of the plan,
  and plain stars; the level must pass the kernel's initializer and the solver must find a minimal plan of exactly the
  band's length, its sky must differ from the previous level's and its fingerprint be new, else the next candidate (at
  most 1,024; beyond it the refusal `r02-g25.generation`). The band profile is fixed in the clarifications: plan
  lengths 3, 4, 5, 6, 7, each below the band's smallest budget of 8, 10, 12, 14, 16; gimbals 2, 2, 3, 3, 3;
  checkpoints 1, 2, 2, 3, 3; zoom settings 2, 3, 3, 4, 5; the tutorial flag on levels 1 … 3.
- **Control emphases:** quantized to legal values (5° steps, the level's zoom list): `rotate observatory` starts the
  plan with a turn of the lowest turnable gimbal, `move sightline` with a turn of the highest (every band has two or
  more), `inspect parallax` with a zoom, `align aperture` gives the last checkpoint's lenses the band's radius minus 4
  (the level's tightest), `commit alignment` gives the level one checkpoint more than the band's.
- **Required concepts and keep-out phrases:** `pinhole projection residual` by the exact lens residual,
  `three-axis rotation bounds` by the turnable gimbals, wrapping x and z and y in ±17, `aperture intersection` by the
  aperture failure, `near-plane positive depth` by the depth failure, `target ray uniqueness` by the kernel's
  one-star-per-ray and one-lens-per-pair rules. The keep-outs are met as follows: `bright rays obscure aperture` by the
  glare failure, `gimbal lock from Euler controls` by y never reaching ±90°, `negative depth projection` by a star at
  or before the near depth never being projected, `unreachable target ray` by certification within the budget, and
  `viewpoint affects win` by deciding the win only on the kernel's integers at the locked poses, never on a rendered
  view.
- **Counterexamples:** the manifest's "counterexample that violates" its concept is the nearest-miss proof (the state
  settled below the witness length that comes closest, with its first failure in words) plus a test that an edited
  witness is refused; "ambiguity" in the source's refusal list is read as a non-deterministic witness: ties go to the
  first plan in the fixed move order, and the source's "timeout" is replaced by the counted work bound.
- **Witness files:** `docs/games/starlight-surveyors/levels/NNN.witness.json` (the manifest's "Required artifact"),
  schema 1, sorted keys; regenerated only by a test run with `STARLIGHT_SURVEYORS_WRITE_WITNESSES=1` and checked byte
  for byte otherwise;
  the catalog digest is the shared puzzle catalog's digest (id `starlight-surveyors`) over the 100 level
  fingerprints, pinned in a test.
- Levels are presented, hinted and played through later features (R02-G25-03 … 07); this feature draws nothing.
- Accessibility and observability: every generated level is described in words by feature 541's kernel; the witness
  files and difficulty metrics are the content pipeline's observable record; skipped candidates are counted, not
  hidden.
- The manifest's numbers, seeds, bands and budgets are copied from the project's own archived design; every star,
  lens and pose is generated by code; no third-party content is used.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Solvable seeded levels | FR-R02G2502-001, 002 |
| Solver: finite camera-angle/target quantization search and analytic projective ray intersection | FR-R02G2502-002 |
| Truth metric: reprojection residual and aperture intersection errors | FR-R02G2502-004 |
| Certificates (witness, counterexample, per-tick state digests) | FR-R02G2502-004 |
| Difficulty metrics | FR-R02G2502-003, 005 |
| Different puzzle from adjacent seeds | FR-R02G2502-007 |
| Quantize controls to legal values; preserve reversible operations | FR-R02G2502-002, 009 |
| Required concepts and keep-out phrases of the manifest | FR-R02G2502-009 |
| Refuse release for timeout, ambiguity, skipped certification or fake hashes | FR-R02G2502-002, 004, 005 |
| Invariants INV-06 (content) and INV-12 (novelty) | FR-R02G2502-008; SC-R02G2502-007 |
| Schema migration, error handling | FR-R02G2502-004, 006 |
| Deterministic tests | SC-R02G2502-002, 003 |
| No Stage One breakage | FR-R02G2502-006 |

## Negative Requirements / Excluded scope

- No rendering, gestures, hints, adapter, catalog registration or persistence in this feature; no platform floating
  point or trigonometry in the generator or solver; no enumeration of the whole pose space; no timed search bound; no
  content beyond the 100 manifest entries; no kernel rule change; no device run before ImplementationLock-100.
- Host tests only: this feature's proof is `swift test` on a debug host build; the simulator runs in its gate evidence
  (`rendering-27`, `rendering-26`, `experiences`) are the standing regressions of other packages, not proof of this
  feature, and it adds no simulator, UI or device (D1, D2, D3) test.
