# Feature Specification: R03-G25-01 — Geode Locksmith: domain rules and normalized action contract

**Feature Branch**: `r03-g25-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G25-01 (migration ledger, game feature of experience R03-G25) · FR-R03G2501-###,
SC-R03G2501-###, T-R03G2501-###

**Input**: the archived R03-G25-01 `/speckit-specify` prompt (round3.md 5.25.7, line 26744), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Geode Locksmith ("Cut and rotate nested geode rings to
align hidden crystalline keys").

Canonical overrides:

- **Packaging (ADR-0009).** Geode Locksmith is experience R03-G25 (`r03-g25.geode-locksmith`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/GeodeLocksmith` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `GeodeLocksmithCore` (the twenty-fifth round-three core target)
    with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G25 and its gate X-R03-G25.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G25`): 100 levels with tiers and seeds. The levels, their
  compiler and their solver are R03-G25-02 and R03-G25-03; this feature defines the state, actions and predicates
  those levels use.
- **The source's generic predicate is made concrete by the pitch's own words.** The archived design shares the family
  template of the crystal games (state model "vertex planes n·x ≤ d; polytope clipping"; win "place, cleave or rotate
  pieces until target mass/volume and adjacency topology match"; controls "Rotate/cut/exchange crystal solids"). The
  pitch says what is done here: nested geode rings are rotated and the geode is cut, until the crystals the cut lays
  open form the hidden key. The rings rotate about the core in 60° steps; the cut is a lattice half-plane n·x ≤ d
  (the source's vertex plane), and every crystal is checked against it (the source's "convex clipping check on
  candidate action"); the key is the source's target mass and adjacency topology, matched cell for cell. The source's
  "exact discrete state BFS" is the breadth-first search over ring turns and cuts.
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G24-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **The half-space query lifted at R03-G23-01** (`Packages/VisualCore/Sources/VisualCoreMath/HalfSpace+Ray.swift`):
    `HalfSpace.isStrictlyInside` decides which cells lie on the cut's side (decision 4), so this game is the lift's
    third consumer after Aurora Geode and Snowflake Foundry.
  - **Ring arithmetic** (`VisualCoreMath/RingTurns.swift`): `RingTurns.wrapped` for the ring turns and the cut's
    normal (both wrap modulo 6).
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules` (with
    `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G25-02 and R03-G25-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`; the kernel's constraint form (decision 9)
    feeds them.
  - **Encoding, hashing and history:** `CanonicalJSON` (sorted keys, LF, integers only) and its `fingerprint`,
    `StableHash` (SHA-256), `ReachableDigest` (a breadth-first digest of reachable states), `SnapshotHistory` (undo
    and redo), `CurriculumText.isSlug` (ids) and `ReasonCodedError` (typed errors with a stable reason code).
  - **One lift (plan research S1).** Snowflake Foundry (R03-G24-01) already holds an axial cell with its text,
    row-major order and sixth-turn (`SnowflakeFoundryCell`) and the six directions; this game needs the same plus the
    distance and the rings. The cell is lifted into VisualCoreMath as `HexCell`, Snowflake Foundry's cell becomes an
    alias of it with unchanged behaviour (its 71 host tests and 22 pins re-run), and this kernel uses it directly. So
    the API baseline is updated and the VisualCore host tests and the seven-step reference regression run.

## Product meaning

The player holds a cut geode: a hexagonal disc of crystal shells nested about a core. Each shell (ring) carries a few
crystal points and can be turned about the core in sixth-turn steps. A straight cleavage plane splits the geode; the
crystals on its near side are the key. The lock is open when the key the player lays open is exactly the hidden key:
every key cell holds a crystal, and no other crystal lies on the cut's side. The player turns rings and moves the cut
(turning it to another of six directions or sliding it one row), within an edit budget.

### Decisions recorded at specify (autonomous, owner delegation)

1. **Hexagonal lattice.** A cell is an axial pair (q, r) of integers, written `q.r`. Its distance from the core
   `0.0` is max(|q|, |r|, |q + r|). Cells are ordered row-major: by r, then by q.
2. **Geode and rings.** A geode has R rings (2 or 3). Ring k (1 … R) is the 6k cells at distance k. The core `0.0`
   belongs to no ring and never holds a crystal. Ring k holds 1 … 6k distinct crystal cells, stored at turn 0.
3. **Turns.** Each ring has a turn 0 … 5. Turn t places each of the ring's crystals t sixth-turns counter-clockwise
   about the core, one sixth-turn being (q, r) → (−r, q + r). A ring's turn wraps (5 + 1 = 0).
4. **Cut.** The cut is a normal index n (0 … 5, for the normals (1, 0), (1, 1), (0, 1), (−1, 0), (−1, −1), (0, −1))
   and an offset d (−R … R). A cell lies on the cut's side when n·(q, r) ≤ d. The normal wraps; the offset stops at
   −R and R.
5. **Key.** The key is the set of placed crystals (all rings at their turns) that lie on the cut's side.
6. **Target.** The level fixes the hidden key: 1 or more ring cells (distance 1 … R), distinct, row-major sorted.
7. **Judgement.** In this order: the first target cell (row-major) that is not in the key gives `missing(cell)`;
   else the first key cell (row-major) outside the target gives `excess(cell)`; else `solved`. A level with
   `certifiedImpossible` judges `impossible` at commit.
8. **Edits.** The player turns a free ring by +1 or −1 (wrapping), turns the cut's normal by +1 or −1 (wrapping) or
   shifts its offset by +1 or −1 (refused beyond −R or R); each accepted edit costs one of the budget (1 … 40).
   Locked rings never turn; the cut is always free. The start state must not be solved.
9. **Constraint form (for `ProductSearch`).** The variables, in order, are the cut's normal (domain 6), its offset
   (domain 2R + 1, value i meaning d = i − R) and the free rings from the inside out (domain 6 each). A prefix that
   fixes the cut decides every cell's side; it violates constraint 0 when a target cell lies off the cut's side, or on
   a fixed ring (locked or assigned) holds no crystal; and constraint 1 when a fixed ring places a crystal on the
   cut's side outside the target. A prefix that leaves the cut open violates nothing. A full assignment violates
   nothing exactly when it solves. A prefix that is too long or holds a value outside its domain violates nothing.

## Clarifications

### Session 2026-12-23

Five questions, each resolved autonomously with the recommended option under the owner's standing delegation and
checked by the independent Python model where it changes counts.

- Q: Does the cut's offset stop at −R and R, or wrap from one end to the other? → A: It stops (decisions 4 and 8;
  a shift beyond is refused as `cutOutOfRange`). Wrapping would let one edit jump from laying open the whole geode
  to laying open a single corner row, which no physical cut does; on the fixture it changes little (the farthest
  state drops from 12 to 11 edits, the solution stays 4 edits away by 12 sequences), so the plainer rule is kept.
- Q: Does an edit step a ring, the normal or the offset by ±1, or set it to any value at once? → A: By ±1
  (decision 8). With free setting the fixture's start has 19 moves instead of 8, every state lies within 4 edits
  instead of 12, and 155 of the 1,080 states lie within 2 edits; the solution drops to 3 edits by 6 sequences, so
  the budget would no longer measure the search the puzzle asks for.
- Q: When a key both misses a target cell and holds an extra one, which is reported, missing or excess? → A:
  Missing, then excess (decision 7). 958 of the fixture's 1,080 states do both; missing first names the cell the
  player still has to lay open (1,071 missing, 8 excess), while excess first would report 966 excess and only 113
  missing, hiding which key cell is still absent.
- Q: Does the cut turn as its own control, or does the whole geode turn under a fixed cut? → A: The cut turns
  (decision 4). Turning the cut's normal by +1 lays open exactly the cells that turning every ring by −1 would, seen
  one sixth-turn round (checked on the fixture's start), so a whole-geode turn adds no new key; keeping the geode
  fixed keeps the hidden key in one frame, so a target cell always names the same place.
- Q: May the core `0.0` hold a crystal? → A: No (decision 2). A core crystal never moves under any turn and lies on
  the cut's side exactly when d ≥ 0, so it would only add a fixed condition on the offset; excluding it keeps every
  crystal on a ring, every key cell a ring cell, and the target's cells at distance 1 … R.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned geode that loads the same everywhere (Priority: P1)

A level designer stores the rings and their crystals, the start turns and cut, the locked rings, the hidden key and
the budget as data; the same bytes load to the same level on every platform, and any invalid level is refused with a
precise reason.

**Why this priority**: every other story reads levels.

**Independent Test**: the 10 fixed levels round-trip byte for byte and their fingerprints are pinned; one invalid
level per reason code is refused with that code.

**Acceptance Scenarios**:

1. **Given** the fixture `r03-g25-fx-small`, **When** it is encoded and decoded, **Then** the bytes are identical and
   the fingerprint equals its pinned value.
2. **Given** a level with a crystal on the core or outside the geode, a turn 6, a cut offset beyond R, or a target
   cell on the core, **When** it is loaded, **Then** it is refused with the code for that rule and nothing is created.
3. **Given** a level whose start state already solves it, **When** it is loaded, **Then** it is refused
   (`startSolved`).

---

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

The player turns rings and moves the cut; each gesture becomes one normalized action; an illegal one is refused with
a reason and a cue and leaves the state unchanged.

**Why this priority**: play must never corrupt state.

**Independent Test**: a fixed script of at least 40 actions yields exact states and rejections and a pinned chain of
fingerprints.

**Acceptance Scenarios**:

1. **Given** the fixture at its start (`51/1/1`: ring turns 5 and 1, cut normal 1, offset 1), **When** ring 1 is
   turned by −1, **Then** one edit is spent, the state is `41/1/1` and the judgement stays `missing(2.-1)`.
2. **Given** the fixture, **When** an action names ring `g3`, turns a ring by 2, or shifts the offset by +1 twice
   (the second from offset 2), **Then** the refusals are `unknownRing`, `stepOutOfRange` and `cutOutOfRange`
   respectively, and the fingerprint is unchanged;
   on `r03-g25-solo` a turn of ring 1 is refused (`lockedRing`).
3. **Given** a spent budget, **When** another edit is tried, **Then** it is refused (`budgetExhausted`) while undo
   still works.

---

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

Whether the key matches is decided by integer arithmetic on the CPU; the readout lists the placed crystals, which of
them lie on the cut's side, the key and the judgement.

**Why this priority**: the renderer only portrays this truth.

**Independent Test**: at least 8 fixed states are judged equal to an independent evaluation in the tests, covering
every judgement kind.

**Acceptance Scenarios**:

1. **Given** the fixture's solving state `43/2/1`, **When** it is judged, **Then** the key is the 4 target cells and
   the judgement is `solved`.
2. **Given** the fixture's start `51/1/1`, **When** it is judged, **Then** the key is `-1.-1`, `0.-1`, `-1.0` and
   the judgement is `missing(2.-1)`.
3. **Given** the fixture at `43/1/1` (the solving turns with the cut on normal 1), **When** it is judged, **Then**
   the key holds the 4 target cells and `-2.2`, and the judgement is `excess(-2.2)`.

---

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A commit reports the judgement; a failed commit leaves play open; undo, redo and restart restore exact earlier states.

**Why this priority**: recovery is needed for play but builds on stories 1–3.

**Independent Test**: at least 10 undo, redo and restart cases restore exact fingerprints.

**Acceptance Scenarios**:

1. **Given** the fixture after two edits, **When** the player undoes twice, **Then** the fingerprint equals the
   start's.
2. **Given** a failed commit, **When** it is reported, **Then** the state, edits and history are unchanged and play
   stays open.

---

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract so that the level pipeline and the product search can certify
levels, witnesses and impossibility.

**Why this priority**: the compiler and solver features (R03-G25-02, R03-G25-03) depend on it.

**Independent Test**: `PuzzleValidator.certify` reports the fixture `valid` with shortest 4; the product search
refutes counterexample 1 with 0 solutions.

**Acceptance Scenarios**:

1. **Given** the fixture and a 4-edit witness (ring 1 −1, ring 2 +1, ring 2 +1, normal +1), **When** it is certified
   with uniqueness `.goal` and maxLength 4, **Then** the certificate is `valid` with shortest 4 and one solved state.
2. **Given** counterexample 1, **When** an exhaustive product search runs, **Then** it reports 0 solutions and the
   refutation is accepted by `RefutationChecker`.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g25-fx-small`: R = 2; ring 1 crystals `0.-1`, `1.-1`; ring 2 crystals `-2.1`, `2.-2`, `2.0`; start turns 5 and
1, cut normal 1 (the plane q + r ≤ d), offset 1; no ring locked; target `2.-1`, `-2.0`, `-1.0`, `-1.1`; budget 6.

- The start `51/1/1` lays open `-1.-1`, `0.-1`, `-1.0` and reads `missing(2.-1)`; it has 8 moves (each ring ±1, the
  normal ±1, the offset ±1).
- All 6 · 6 · 6 · 5 = 1,080 states are reachable; 9, 40, 118, 260 and 457 lie within 1 … 5 edits (counting the
  start), all within 12.
- Exactly one state solves, `43/2/1`, 4 edits away by 12 shortest sequences. Of the others, 1,071 read `missing` and
  8 `excess`.

### Edge Cases

- The core `0.0` belongs to no ring: no crystal sits there and no target cell names it.
- A ring whose crystals are six-fold symmetric (for example all 6k cells) looks the same at every turn; its turn
  still counts as a state and an edit.
- A cut with offset R on a normal lays open the whole geode; with offset −R it lays open only the far corner row;
  an empty key is a legal state (it reads `missing` of the first target cell).
- Shifting the offset beyond −R or R is refused (`cutOutOfRange`), never wrapped; the normal and the turns wrap.
- Two crystals of different rings never collide: rings are disjoint, and a turn keeps a crystal on its own ring.
- When a key both misses a target cell and holds an extra one, it reads `missing` (decision 7).
- A turn keeps the distances between a ring's crystals; a target whose ring-k cells are not a turned subset of ring
  k's crystals can never be met (counterexample 2).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2501-001**: A level MUST be versioned, integer-only data holding the ring count R (2 or 3), the crystal
  cells (1 … 36, each at distance 1 … R, distinct, row-major sorted, every ring holding at least one), the R start turns
  (0 … 5), the start cut (normal 0 … 5, offset −R … R), the locked rings (sorted, distinct, 0 … R − 1, at most R),
  the target cells (1 … 36, each at distance 1 … R, distinct, row-major sorted), the edit budget (1 … 40) and
  `certifiedImpossible`.
- **FR-R03G2501-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) and its
  fingerprint the SHA-256 of that encoding; decoding MUST accept only canonical bytes.
- **FR-R03G2501-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError`, one stable
  code per rule (`r3-g25.*`), checked in a fixed order, including a start state that already solves (`startSolved`).
- **FR-R03G2501-004**: The lattice, rings, turns and cut MUST follow decisions 1 … 4 exactly, with the cut's side
  decided by its half-plane.
- **FR-R03G2501-005**: The judgement MUST follow decision 7 in its order.
- **FR-R03G2501-006**: The readout MUST give the placed crystals ring by ring, the key and the judgement, with a stable
  hash of that readout.
- **FR-R03G2501-007**: The win predicate MUST be `solved` exactly by decision 7; the failure judgements MUST be
  `missing(cell)`, `excess(cell)` and, on a certified level at commit, `impossible`.
- **FR-R03G2501-008**: Actions MUST be normalized into `GeodeLocksmithAction` (turn ring, turn cut, shift cut, undo,
  redo, restart, commit) with a tick; an illegal action MUST return `ActionRejected(reason, cue)` and change nothing.
- **FR-R03G2501-009**: Play MUST provide undo and redo by snapshot (state and edits spent) and restart to the start
  state as an undoable step.
- **FR-R03G2501-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g25-geode-locksmith`, moves in a
  fixed order (free rings inside out, each +1 then −1; the normal +1 then −1; the offset +1 then −1 where allowed) and
  `isSolved` exactly when the judgement is solved, and MUST provide the prefix-sound constraint form of decision 9 for
  `ProductSearch`.
- **FR-R03G2501-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  judgement digest over every reachable state MUST be defined (at most 6³ · 6 · 7 = 9,072 states).
- **FR-R03G2501-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or app
  dependency, and every public declaration MUST carry `///` documentation.

### Input schema (the stored level, proposal)

| Field | Meaning |
|---|---|
| `version` | schema version, 1 |
| `id` | slug of at most 32 characters |
| `rings` | ring count R, 2 or 3 |
| `crystalQ`, `crystalR` | crystal cells at turn 0 (equal lengths, 1 … 36): distance 1 … R, distinct, row-major sorted, every ring at least one |
| `turns` | R start turns, each 0 … 5 |
| `cutNormal` | start normal index, 0 … 5 |
| `cutOffset` | start offset, −R … R |
| `locked` | sorted distinct ring indices 0 … R − 1 that never turn |
| `targetQ`, `targetR` | the hidden key (equal lengths, 1 … 36): distance 1 … R, distinct, row-major sorted |
| `budget` | edit budget, 1 … 40 |
| `certifiedImpossible` | true when no state solves |

### Key Entities

- **Level**: the stored geode above; immutable.
- **State**: the ring turns and the cut; the puzzle's state.
- **Readout**: the placed crystals, the key and the judgement.
- **Judgement**: `solved`, `missing(cell)`, `excess(cell)` or `impossible`.
- **Action, rejection and play**: the normalized actions, their refusals with cues, and the play state with its
  history.

## Success Criteria *(mandatory)*

- **SC-R03G2501-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on the host
  and on both simulator runtimes.
- **SC-R03G2501-002**: At least one invalid-level case per reason code is refused with that code.
- **SC-R03G2501-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, and its
  chain of fingerprints is pinned.
- **SC-R03G2501-004**: The readouts and judgements of at least 8 fixed states equal an independent evaluation written
  in the tests, covering every judgement kind (solved, missing, excess, impossible) and an empty key.
- **SC-R03G2501-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G2501-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 on the fixture.
- **SC-R03G2501-007**: On counterexample 1, an exhaustive `ProductSearch` finishes with 0 solutions and
  `RefutationChecker` accepts the refutation.
- **SC-R03G2501-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms (host,
  iOS 27.2 and iOS 26.5 simulators).

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. The fingerprint of play covers the state, the edits spent and the outcome but not the last tick,
  so the same accepted actions on different ticks give the same fingerprints. The readout needs no snapshot: it is
  recomputed from the level and the state (at most 6 + 12 + 18 = 36 ring cells).
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown ring
  (an id that is not a canonical `g<n>` for n 1 … R), step out of range (a step other than +1 or −1), locked ring,
  cut out of range (an offset shift beyond −R or R), budget exhausted; undo and redo with an empty list are refused
  as nothing to undo or redo.
  - `shakeRing`: an unknown ring (`unknownRing`) or a step other than ±1 (`stepOutOfRange`);
  - `lockRing`: a locked ring (`lockedRing`);
  - `bumpCut`: an offset shift beyond the geode (`cutOutOfRange`);
  - `flashBudget`: an edit over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The shells, the crystals, the cleavage plane and the key are presented from
  R03-G25-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never
  mockups, and all of it is code-only procedural art (no image, model or generated asset). Every ring turn, cell
  coordinate, cut direction and key cell is also shown by a number or symbol, so colour is never required.
- **Limits:** R = 3 (36 ring cells), 3 rings of 6 turns, 6 normals and 7 offsets (9,072 states), a budget of 40. A
  readout places at most 36 crystals and tests each against one half-plane; the judgement digest covers at most 9,072
  states.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every state on 2026-12-23; the tests repeat that check. Each
is a certified impossibility whose reason is the geometry of turns and cuts.

1. **Mass (a ring cannot give more crystals than it holds).** `r03-g25-cx-mass`: the fixture's rings with target
   `1.0`, `-1.1`, `0.1`, three ring-1 cells, while ring 1 holds two crystals; budget 4. All 1,080 states fail: 864
   read `missing(1.0)` and 216 `missing(-1.1)`; the level must carry `certifiedImpossible: true`.
2. **Shape (a turn keeps distances).** `r03-g25-cx-shape`: ring 1 holds `1.0`, ring 2 holds the adjacent pair
   `2.-2`, `2.-1`; target `2.-2`, `0.2`, two ring-2 cells four apart; start `00/0/0`; budget 4. No turn moves the pair
   apart, so all 1,080 states read `missing`; the level must carry `certifiedImpossible: true`.
3. **Cleave (opposite cells force the cut through the core).** `r03-g25-cx-cleave`: ring 1 holds `1.0`, `0.1`,
   `-1.0`, `0.-1`; ring 2 holds `2.-2`, `-2.2`; target `2.-2`, `-2.2`; start `01/0/0`; budget 6. A half-plane that
   holds two opposite cells has d ≥ 0, so it holds at least half of ring 1 and with it at least one of ring 1's four
   crystals: 960 states read `missing` and 120 `excess`, none solves; the level must carry
   `certifiedImpossible: true`.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Geode Locksmith rules. None exists. It
never adds a second half-space, ring arithmetic, puzzle contract, product search, canonical encoding or fingerprint.
It is also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the
differences that make that impossible are (only here are nested hexagonal rings turned about a core and the crystals
laid open by one lattice half-plane matched to a hidden key):

- **Gradient Locksmith (R03-G06):** concentric wheels of painted hue sectors, geared to a driver, with pins on the
  seams demanding hue differences. No crystals on a lattice, no cut, no key set; its state is hues on seams.
- **Amethyst Escape (R02-G07):** nested shells turned to line up openings for a rolling pearl; the goal is a path,
  not a set of cells laid open by a plane.
- **Snowflake Foundry (R03-G24):** ice grown on a hexagonal lattice by a count rule inside a mould; nothing turns,
  nothing is cut.
- **Aurora Geode (R03-G23):** rays leaving a square-lattice crystal through its first facet; no rings, no key.

`GeodeLocksmithCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `GeodeLocksmith`).
- The `HexCell` lift: the API baseline gains only its declarations, its host tests and the documented-API check
  pass, Snowflake Foundry's host tests pass unchanged on the alias, and the VisualCore host run and the reference
  regression (two chunks; the simulator chunk after the owner step) pass; the documented-API check passes on the
  game's sources.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/HexCell.swift` and
  `Packages/VisualCore/Tests/VisualCoreMathTests/HexCellTests.swift`: the lifted axial cell and its tests;
  `docs/api/visualcore-public-api.txt` gains its declarations.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift`: `SnowflakeFoundryCell` becomes an
  alias of `HexCell`.
- `Packages/ExperiencesRound03/Package.swift`: targets `GeodeLocksmithCore` and `GeodeLocksmithCoreTests` added.
- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithLevel.swift`: the level, its encoding, validation
  and errors.
- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithGeode.swift`: the rings, turns, the cut, the
  readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPlay.swift`: actions, rejections, play, undo, redo
  and restart.
- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/` (level, geode, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: round-three host group c gains `GeodeLocksmith`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G25 joins the twenty-four
  round-three games there. It is linked into the app only from R03-G25-10 as a candidate and integrated at X-R03-G25.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Cells, turns, cut directions and judgements are readable as numbers and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used, all committed and tested:
  Snowflake Foundry (R03-G24-01, its core committed with 71 host tests passing, the second consumer of the half-space
  query) and Aurora Geode (R03-G23-01, 70 host tests and the half-space lift); both records wait on the simulator
  checks. Their play, rejection, constraint and pinning shapes this kernel follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` section 5.25 (the prompts from line 26744) and the level manifest,
    acceptance scenarios and fault matrix that follow.
  - `docs/catalog/experience-catalog.json`: R03-G25 (golden seed `2bbb37564d01`).
  - Auto-Creator.md section 9.1, the R03-G25 card.
