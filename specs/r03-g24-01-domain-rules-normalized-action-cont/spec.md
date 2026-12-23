# Feature Specification: R03-G24-01 — Snowflake Foundry: domain rules and normalized action contract

**Feature Branch**: `r03-g24-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G24-01 (migration ledger, game feature of experience R03-G24) · FR-R03G2401-###,
SC-R03G2401-###, T-R03G2401-###

**Input**: the archived R03-G24-01 `/speckit-specify` prompt (round3.md 5.24.7, line 25679), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Snowflake Foundry ("Configure six symmetric branching
rules to make a target ice form").

Canonical overrides:

- **Packaging (ADR-0009).** Snowflake Foundry is experience R03-G24 (`r03-g24.snowflake-foundry`, premium) inside the
  one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/SnowflakeFoundry` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `SnowflakeFoundryCore` (the twenty-fourth round-three core target)
    with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G24 and its gate X-R03-G24.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G24`): 100 levels with tiers and seeds. The levels, their
  compiler and their solver are R03-G24-02 and R03-G24-03; this feature defines the state, actions and predicates
  those levels use.
- **The source's generic predicate is made concrete by the pitch's own words.** The archived design shares the family
  template of the crystal games (state model "vertex planes n·x ≤ d; polytope clipping"; win "place, cleave or rotate
  pieces until target mass/volume and adjacency topology match"; controls "Rotate/cut/exchange crystal solids"). The
  pitch says what is configured here: six symmetric branching rules, until the ice they grow is the target form. Ice
  grows on a hexagonal lattice inside a mould bounded by six half-planes n·x ≤ d (the source's vertex planes); every
  candidate cell is checked against them (the source's "convex clipping check on candidate action"); the target ice
  form is the source's target mass and adjacency topology, matched cell for cell. The source's "exact discrete state
  BFS" is the breadth-first search over dial settings. Nothing is cleaved here; the mould is level data.
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G23-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **The half-space query lifted at R03-G23-01** (`Packages/VisualCore/Sources/VisualCoreMath/HalfSpace+Ray.swift`):
    `HalfSpace.isStrictlyInside` decides which lattice cells lie in the mould (decision 2), so this game is the lift's
    second consumer, as its research S1 planned.
  - **Ring arithmetic** (`VisualCoreMath/RingTurns.swift`): `RingTurns.wrapped` for the six-direction neighbour ring.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules` (with
    `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G24-02 and R03-G24-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`; the kernel's constraint form (decision 9)
    feeds them.
  - **Encoding, hashing and history:** `CanonicalJSON` (sorted keys, LF, integers only) and its `fingerprint`,
    `StableHash` (SHA-256), `ReachableDigest` (a breadth-first digest of reachable settings), `SnapshotHistory` (undo
    and redo), `CurriculumText.isSlug` (ids) and `ReasonCodedError` (typed errors with a stable reason code).
  - **No lift (plan research S1).** VisualCore has no exact hexagonal lattice, but no other launch experience uses
    one (the catalog's only other hexagonal design is the backlog's Magnetic Snow, R08-G14); the six-direction ring
    and the three-valued growth of decision 9 stay in the kernel, and VisualCore is not changed.

## Product meaning

The player looks into a mould of clear crystal: a hexagon whose six walls may stand at different distances, holding
a grid of hexagonal cells. One to three seed crystals sit inside it. Six dials stand beside the mould, one for each
number of frozen neighbours a cell can have (one to six). Each dial says what happens to a cell with exactly that many
frozen neighbours: nothing, it freezes, or (if it is not a seed) it thaws. The player sets the dials and watches the
ice grow for a fixed number of ticks, branch by branch, into dendrites and spires; it must end exactly as the target
form. Because a dial looks only at the count, the rules are the same in all six directions; the asymmetry comes from
the seeds and the walls, which clip the growth.

### Decisions recorded at specify (autonomous, owner delegation)

1. **Hexagonal lattice.** A cell is an axial pair (q, r) of integers, written `q.r`. Its six neighbours, in ring order
   60° apart, are (q + 1, r), (q, r + 1), (q − 1, r + 1), (q − 1, r), (q, r − 1), (q + 1, r − 1). Cells are ordered
   row-major: by r, then by q.
2. **Mould.** A mould has six bounds d0 … d5 (each 1 … 6) for the six facets q ≤ d0, q + r ≤ d1, r ≤ d2, −q ≤ d3,
   −q − r ≤ d4, −r ≤ d5 (in ring order of their outward normals). A cell is in the mould when it satisfies all six;
   every facet must touch at least one mould cell (no bound is slack), so each mould has one canonical form. The
   regular hexagon of bound d holds 3d² + 3d + 1 cells (19 for 2, 127 for 6).
3. **Seeds.** A level has 1 … 3 distinct seed cells in the mould. A seed is ice at the start and stays ice.
4. **Growth.** Growth runs the level's tick count T (1 … 8) of synchronous steps from the seeds. In one step, every
   mould cell counts its frozen neighbours k (cells outside the mould count as empty and never freeze). If k = 0 the
   cell keeps its state. Otherwise dial k decides: 0 (inert) keeps the state, 1 (freeze) makes an empty cell ice and
   keeps an ice cell, 2 (thaw) makes a non-seed ice cell empty and keeps an empty cell. The ice after T steps is the
   final ice.
5. **Dials.** A rule is six dials k1 … k6, each 0 … 2, written as six digits (`112021`). Dials may be locked; at least
   one is free.
6. **Target.** The level fixes a target ice form: a set of mould cells that contains every seed (1 … 127 cells).
7. **Judgement.** In this order: the first target cell (row-major) that is not in the final ice gives
   `missing(cell)`; else the first ice cell outside the target gives `excess(cell)`; else `solved`. A level with
   `certifiedImpossible` judges `impossible` at commit.
8. **Edits.** The player sets a free dial to another value 0 … 2; each accepted edit costs one of the budget
   (1 … 40). Locked dials never change. The start rule must not be solved.
9. **Constraint form (for `ProductSearch`).** The variables are the free dials in order (domain 3 each). A prefix
   fixes those dials; the others (and the locked ones, which are always fixed) are as stored or unknown. Growth is run
   three-valued: a cell is ice, empty or unknown; a step's outcome for a cell is known exactly when every count k its
   known and unknown neighbours allow, with every value an unknown dial allows, gives the same state. A prefix
   violates constraint 0 when some target cell is surely empty, and constraint 1 when some cell outside the target is
   surely ice. A full assignment is exact (no unknown), so it violates nothing exactly when it solves. A prefix that
   is too long or holds a value outside its domain violates nothing.

## Clarifications

### Session 2026-12-23

Five questions, each resolved autonomously with the recommended option under the owner's standing delegation and
checked by the independent Python model where it changes counts.

- Q: Is growth synchronous (every cell reads the ice before the step) or does it update cells in place row by row?
  → A: Synchronous (decision 4). In place, the order of cells decides the outcome: in counterexample 1's regular
  mould, 202 of the 729 rules then grow a form that is not six-fold symmetric, so the dials would no longer be
  "symmetric branching rules", and the fixture would have no solving rule at all.
- Q: Are seeds permanent ice, or may a thaw dial melt them? → A: Permanent (decision 3). With thawing seeds the
  fixture has no solving rule (its solution `112021` thaws three-neighbour cells, which would melt the seeds), and a
  form could vanish entirely, leaving nothing to grow from.
- Q: Do cells outside the mould count as empty or as ice for their neighbours? → A: As empty (decision 4). Counting
  walls as ice nearly doubles the fixture's distinct forms (122 to 250) but leaves its target with no solving rule,
  and makes the walls grow ice of their own; empty walls clip the growth, which is what the mould is for.
- Q: Does each dial have three values (inert, freeze, thaw) or two (inert, freeze)? → A: Three (decision 5). With two
  values the fixture's 64 rules grow only 16 distinct forms and its target none; with three, 729 rules grow 122
  forms, 57 of them by exactly one rule, which gives certifiable unique solutions.
- Q: When a rule both misses a target cell and grows an extra one, which is reported, missing or excess? → A:
  Missing, then excess (decision 7). 377 of the fixture's rules do both; missing first names the cell the player
  still has to reach (706 missing, 22 excess), while excess first would report 399 excess and only 329 missing.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned mould that loads the same everywhere (Priority: P1)

A level designer stores a mould, its seeds, the tick count, the start dials, the target form and the budget as data;
the same bytes load to the same level on every platform, and any invalid level is refused with a precise reason.

**Why this priority**: every other story reads levels.

**Independent Test**: the 10 fixed levels round-trip byte for byte and their fingerprints are pinned; one invalid
level per reason code is refused with that code.

**Acceptance Scenarios**:

1. **Given** the fixture `r03-g24-fx-small`, **When** it is encoded and decoded, **Then** the bytes are identical and
   the fingerprint equals its pinned value.
2. **Given** a level with a slack mould bound, a seed outside the mould, a target that omits a seed or a target cell
   outside the mould, **When** it is loaded, **Then** it is refused with the code for that rule and nothing is
   created.
3. **Given** a level whose start rule already solves it, **When** it is loaded, **Then** it is refused
   (`startSolved`).

---

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

The player turns dials; each gesture becomes one normalized action; an illegal one is refused with a reason and a cue
and leaves the state unchanged.

**Why this priority**: play must never corrupt state.

**Independent Test**: a fixed script of at least 40 actions yields exact rules and rejections and a pinned chain of
fingerprints.

**Acceptance Scenarios**:

1. **Given** the fixture at its start (`100220`), **When** dial `k2` is set to 1, **Then** one edit is spent, the
   rule is `110220` and the judgement stays `missing(1.-2)`.
2. **Given** the fixture, **When** an action names dial `k7`, value 3, or sets `k1` to its current value 1, **Then**
   the refusals are `unknownDial`, `valueOutOfRange` and `unchanged` respectively, and the fingerprint is unchanged;
   on `r03-g24-locked` a change of `k1` is refused (`lockedDial`).
3. **Given** a spent budget, **When** another edit is tried, **Then** it is refused (`budgetExhausted`) while undo
   still works.

---

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

Whether the ice matches is decided by integer arithmetic on the CPU; the readout lists the ice after every tick, the
final ice and the judgement.

**Why this priority**: the renderer only portrays this truth.

**Independent Test**: at least 8 fixed rules are judged equal to an independent evaluation in the tests, covering
every judgement kind.

**Acceptance Scenarios**:

1. **Given** the fixture's solving rule `112021`, **When** it is judged, **Then** the final ice is the 12 target cells
   and the judgement is `solved`.
2. **Given** the fixture's start `100220`, **When** it is judged, **Then** the final ice holds 18 cells and the
   judgement is `missing(1.-2)`.
3. **Given** the fixture at `101110`, **When** it is judged, **Then** the judgement is `excess(0.-3)`.

---

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A commit reports the judgement; a failed commit leaves play open; undo, redo and restart restore exact earlier states.

**Why this priority**: recovery is needed for play but builds on stories 1–3.

**Independent Test**: at least 10 undo, redo and restart cases restore exact fingerprints.

**Acceptance Scenarios**:

1. **Given** the fixture after two edits, **When** the player undoes twice, **Then** the fingerprint equals the
   start's.
2. **Given** a failed commit, **When** it is reported, **Then** the rule, edits and history are unchanged and play
   stays open.

---

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract so that the level pipeline and the product search can certify
levels, witnesses and impossibility.

**Why this priority**: the compiler and solver features (R03-G24-02, R03-G24-03) depend on it.

**Independent Test**: `PuzzleValidator.certify` reports the fixture `valid` with shortest 4; the product search
refutes counterexample 1 with 0 solutions.

**Acceptance Scenarios**:

1. **Given** the fixture and a 4-edit witness (`k2` to 1, `k3` to 2, `k4` to 0, `k6` to 1), **When** it is certified
   with uniqueness `.goal` and maxLength 4, **Then** the certificate is `valid` with shortest 4 and one solved state.
2. **Given** counterexample 1, **When** an exhaustive product search runs, **Then** it reports 0 solutions and the
   refutation is accepted by `RefutationChecker`.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g24-fx-small`: a mould with bounds 2, 3, 3, 2, 3, 3 (29 cells); seeds `0.0` and `1.1`; 4 ticks; all six dials
free, start `100220`; target the 12 cells `1.-3`, `-1.-2`, `1.-2`, `-1.-1`, `0.0`, `2.0`, `-2.1`, `0.1`, `1.1`,
`-1.2`, `0.2`, `0.3`; budget 6.

- The start `100220` grows 18 cells and reads `missing(1.-2)`; it has 12 moves (two other values for each dial).
- All 729 rules are reachable; 13, 73, 233, 473 and 665 lie within 1 … 5 edits (counting the start), all within 6.
- Exactly one rule solves, `112021`, 4 edits away by 24 shortest sequences. Of the others, 706 read `missing` and
  22 `excess`.

### Edge Cases

- A cell with no frozen neighbour never changes (k = 0 has no dial).
- A seed never thaws, whatever its dial says; a seed's neighbours may.
- A cell outside the mould is never ice and counts as empty for its neighbours: the walls clip the growth.
- Growth is synchronous: every cell's count is taken from the ice before the step, never from cells already changed
  in the same step.
- Setting a dial to its current value is refused as `unchanged`, never charged.
- A rule may freeze and thaw the same cell repeatedly; only the ice after the last tick is judged.
- When a rule both misses a target cell and grows an extra one, it reads `missing` (decision 7; 377 of the
  fixture's rules do both).
- A seed with a thaw dial at its count stays ice (clarification 2); only non-seed cells thaw.
- In a regular mould with one central seed every rule grows a six-fold symmetric form (counterexample 1).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2401-001**: A level MUST be versioned, integer-only data holding the six mould bounds (1 … 6 each, every
  facet touching a mould cell), 1 … 3 seeds (in the mould, distinct, row-major sorted), the tick count (1 … 8), the
  six start dials (0 … 2), the locked dials (sorted, distinct, at most 5), the target cells (in the mould, distinct,
  row-major sorted, containing every seed), the edit budget (1 … 40) and `certifiedImpossible`.
- **FR-R03G2401-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) and its
  fingerprint the SHA-256 of that encoding; decoding MUST accept only canonical bytes.
- **FR-R03G2401-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError`, one stable
  code per rule (`r3-g24.*`), checked in a fixed order, including a start rule that already solves (`startSolved`).
- **FR-R03G2401-004**: The lattice, mould and growth MUST follow decisions 1 … 4 exactly, synchronous and with the
  mould decided by its six half-planes.
- **FR-R03G2401-005**: The judgement MUST follow decision 7 in its order.
- **FR-R03G2401-006**: The readout MUST give the ice after every tick (0 … T), the final ice and the judgement, with a
  stable hash of that readout.
- **FR-R03G2401-007**: The win predicate MUST be `solved` exactly by decision 7; the failure judgements MUST be
  `missing(cell)`, `excess(cell)` and, on a certified level at commit, `impossible`.
- **FR-R03G2401-008**: Actions MUST be normalized into `SnowflakeFoundryAction` (set dial, undo, redo, restart,
  commit) with a tick; an illegal action MUST return `ActionRejected(reason, cue)` and change nothing.
- **FR-R03G2401-009**: Play MUST provide undo and redo by snapshot (rule and edits spent) and restart to the start
  rule as an undoable step.
- **FR-R03G2401-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g24-snowflake-foundry`, moves in a
  fixed order (free dials in order; for each, values 0 … 2 except the current one) and `isSolved` exactly when the
  judgement is solved, and MUST provide the prefix-sound constraint form of decision 9 for `ProductSearch`.
- **FR-R03G2401-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  judgement digest over every reachable rule MUST be defined (at most 3⁶ = 729 rules).
- **FR-R03G2401-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or app
  dependency, and every public declaration MUST carry `///` documentation.

### Input schema (the stored level, proposal)

| Field | Meaning |
|---|---|
| `version` | schema version, 1 |
| `id` | slug of at most 32 characters |
| `mould` | 6 bounds d0 … d5 for q, q + r, r, −q, −q − r, −r; each 1 … 6; every facet touching a cell |
| `seedQ`, `seedR` | 1 … 3 seed cells (equal lengths): in the mould, distinct, row-major sorted |
| `ticks` | growth steps, 1 … 8 |
| `dials` | 6 start dials k1 … k6, each 0 … 2 |
| `locked` | sorted distinct dial indices 0 … 5 that never change; at least one dial stays free |
| `targetQ`, `targetR` | target cells (equal lengths): in the mould, distinct, row-major sorted, every seed included |
| `budget` | edit budget, 1 … 40 |
| `certifiedImpossible` | true when no rule solves |

### Key Entities

- **Level**: the stored mould above; immutable.
- **Rule**: the six dial values; the puzzle's state.
- **Readout**: the ice after every tick, the final ice and the judgement.
- **Judgement**: `solved`, `missing(cell)`, `excess(cell)` or `impossible`.
- **Action, rejection and play**: the normalized actions, their refusals with cues, and the play state with its
  history.

## Success Criteria *(mandatory)*

- **SC-R03G2401-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on the host
  and on both simulator runtimes.
- **SC-R03G2401-002**: At least one invalid-level case per reason code is refused with that code.
- **SC-R03G2401-003**: A fixed script of at least 40 actions gives exactly the expected rules and rejections, and its
  chain of fingerprints is pinned.
- **SC-R03G2401-004**: The readouts and judgements of at least 8 fixed rules equal an independent evaluation written
  in the tests, covering every judgement kind (solved, missing, excess, impossible) and at least one thawed cell.
- **SC-R03G2401-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G2401-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 on the fixture.
- **SC-R03G2401-007**: On counterexample 1, an exhaustive `ProductSearch` finishes with 0 solutions and
  `RefutationChecker` accepts the refutation.
- **SC-R03G2401-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms (host,
  iOS 27.2 and iOS 26.5 simulators).

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. The fingerprint of play covers the rule, the edits spent and the outcome but not the last tick,
  so the same accepted actions on different ticks give the same fingerprints. The readout needs no snapshot: it is
  recomputed from the level and the rule (at most 8 steps over at most 127 cells).
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  dial, value out of range, locked dial, unchanged value, budget exhausted; undo and redo with an empty list are
  refused as nothing to undo or redo.
  - `shakeDial`: an unknown dial (`unknownDial`: an id that is not a canonical `k<n>` for n 1 … 6) or a value outside
    0 … 2 (`valueOutOfRange`);
  - `lockDial`: a locked dial (`lockedDial`);
  - `flashBudget`: an edit over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), an unchanged value (`unchanged`), nothing to undo, nothing
    to redo.
- **UI behaviour:** none in this feature. The mould, the growing dendrites and the target form are presented from
  R03-G24-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never
  mockups, and all of it is code-only procedural art (no image, model or generated asset). Every dial value, cell
  coordinate and target cell is also shown by a number or symbol, so colour is never required.
- **Limits:** a mould of bounds 6 (127 cells), 3 seeds, 8 ticks, 6 dials of 3 values (729 rules), a budget of 40. A
  readout runs at most 8 steps over 127 cells with 6 neighbours each; the judgement digest covers at most 729 rules.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every rule on 2026-12-23; the tests repeat that check. Each
is a certified impossibility whose reason is the growth itself.

1. **Symmetry (the rules cannot break the hexagon).** `r03-g24-cx-symmetry`: the regular mould of bound 2 (19 cells),
   one seed `0.0`, 3 ticks; target `0.0` and `1.0`; budget 4. A dial sees only a count, so in a regular mould from a
   central seed every rule grows a six-fold symmetric form: `1.0` never freezes without its five rotations. All 729
   rules fail: 612 `missing(1.0)` and 117 `excess(0.-2)`; the level must carry `certifiedImpossible: true`.
2. **Reach (ice grows one cell per tick).** `r03-g24-cx-reach`: the fixture's mould and seeds with 2 ticks; target the
   seeds and `0.-3`, three steps from the nearest seed; budget 4. All 729 rules read `missing(0.-3)`; the level must
   carry `certifiedImpossible: true`.
3. **Twins (two cells that always share a fate).** `r03-g24-cx-twins`: the fixture with target the seeds and `-1.0`;
   budget 6. The cells `-1.0` and `0.-1` are ice after the 4 ticks under exactly the same rules (all 729), although
   the mould has no symmetry exchanging them, so no rule freezes one without the other: 476 rules read `missing` and
   253 `excess`; the level must carry `certifiedImpossible: true`.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Snowflake Foundry rules. None exists. It
never adds a second half-space, ring arithmetic, puzzle contract, product search, canonical encoding or fingerprint.
It is also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the
differences that make that impossible are (only here does a count-only rule grow ice on a hexagonal lattice inside a
half-plane mould to an exact target form):

- **Simulation Lab (A16, `ExperiencesCreative/SimulationLab`, `AutomatonRule`):** free-play Life-like automata on a
  square grid (eight neighbours, wrapping edges) with birth and survival sets; no target, no budget, no mould, no
  judgement.
- **Aurora Geode (R03-G23):** rays leaving a crystal through the first facet they meet. Nothing grows; no lattice
  neighbours are counted.
- **Phase Garden (R03-G21):** 2 … 4 flowers' bloom cycles pushed along fixed pollen links by a loop of gusts; growth
  there is a phase count per flower. No lattice, no neighbour counts, no mould, no target form.
- **Round two:** no game grows a form by a neighbour-count rule.

`SnowflakeFoundryCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `SnowflakeFoundry`).
- VisualCore is not changed, so no API baseline update and no reference regression are due; the documented-API checks
  pass on the game's sources.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `SnowflakeFoundryCore` and `SnowflakeFoundryCoreTests` added.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryMould.swift`: the lattice, the mould, growth,
  the readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/` (level, mould, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: round-three host group c gains `SnowflakeFoundry`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G24 joins the twenty-three
  round-three games there. It is linked into the app only from R03-G24-10 as a candidate and integrated at X-R03-G24.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Cells, dial values and judgements are readable as numbers and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used, all committed and tested: Aurora
  Geode (R03-G23-01, its core committed with 70 host tests passing and the half-space lift this game uses) and Moire
  Observatory (R03-G22-01, 69 host tests); both records wait on the simulator checks. Their play, rejection,
  constraint and pinning shapes this kernel follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` section 5.24 (the prompts from line 25679) and the level manifest,
    acceptance scenarios and fault matrix that follow.
  - `docs/catalog/experience-catalog.json`: R03-G24 (golden seed `6d98f43a3216`).
  - Auto-Creator.md section 9.1, the R03-G24 card.
