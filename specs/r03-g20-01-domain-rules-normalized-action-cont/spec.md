# Feature Specification: R03-G20-01 — Time-Lock Labyrinth: domain rules and normalized action contract

**Feature Branch**: `r03-g20-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G20-01 (migration ledger, game feature of experience R03-G20) · FR-R03G2001-###,
SC-R03G2001-###, T-R03G2001-###

**Input**: the archived R03-G20-01 `/speckit-specify` prompt (round3.md 5.20.7, line 21419), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Time-Lock Labyrinth ("Synchronize repeating gates with
a moving light traveler").

Canonical overrides:

- **Packaging (ADR-0009).** Time-Lock Labyrinth is experience R03-G20 (`r03-g20.time-lock-labyrinth`, premium) inside
  the one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/TimeLockLabyrinth` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `TimeLockLabyrinthCore` (the twentieth round-three core target)
    with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G20 and its gate X-R03-G20.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($3.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G20`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed. The source caps solver depth per world (14, 18, … 50 moves) and the number of distinct controls per world
  (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are R03-G20-02 and R03-G20-03; this
  feature defines the state, actions and predicates those levels use.
- **The source's generic predicate is made concrete by the pitch's own verb.** The archived win predicate reads
  "synchronize target events at the same integer tick without invalid contacts … held for 6 fixed ticks", and the
  archived controls read "Edit events in a short loop to produce a future alignment". Here the synchronized events are
  the clockwork gates opening as the light traveler reaches them, the invalid contacts are the traveler touching a
  sentinel, the hold is the level's hold of 0 … 6 ticks on the exit (the "6 fixed ticks" is its maximum), and the
  edited events are gate openings in a short repeating loop (decisions 1 … 7). The failure predicate's "budget
  overrun, impossible state certificate, invalid component collisions" maps to the edit budget, `certifiedImpossible`
  and the contact rule.
- **A time-stepped rule.** Like Pendulum Timeglass (R03-G19), and unlike every other round-three kernel, this one runs
  a fixed-step timeline, state[k + 1] = F(state[k], gates[k]), from tick 0 to the horizon (at most 120 ticks, one
  snapshot window of the source's state model), and judges the run.
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G19-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks; the
  two shared types of R03-G19-01 are committed and pass their host tests.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **The two lifts of R03-G19-01** (`Packages/VisualCore/Sources/VisualCoreMath/`): `ShuttleStep` (the exact
    triangle wave a sentinel patrols with, decision 3) and `BodyContact.first(previous:current:)` (the traveler's
    contacts, decision 4). R03-G19-01 lifted them because this game would copy them; this is their second user.
  - **Grid cells** (`VisualCoreMath/CellGrid.swift`): `CellGrid` (row-major cell numbering, `contains`, `index(row:
    column:)`, `row(of:)`, `column(of:)`, `neighbours(of:)`) for the labyrinth's cells and the route's adjacency.
  - **Ring arithmetic** (`VisualCoreMath/RingTurns.swift`): `RingTurns.wrapped` for the loop slot of a tick.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G20-02 and R03-G20-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`; the kernel's constraint form (decision 8)
    feeds them, and the source's "bounded time-expanded search" is that bounded search over gate patterns, each judged
    by one run of at most 120 ticks.
  - **Encoding, hashing and history:** `CanonicalJSON` (sorted keys, LF, integers only) and its `fingerprint`,
    `StableHash` (SHA-256), `ReachableDigest` (a breadth-first digest of reachable states; the source's "cycle
    memoization" is its visited set), `SnapshotHistory` (undo and redo), `CurriculumText.isSlug` (ids) and
    `ReasonCodedError` (typed errors with a stable reason code).
  - No further helper is lifted: the plan's copy check of VisualCore and the nineteen round-three cores found none
    that a second game would copy (research S1), so VisualCore is unchanged.

## Product meaning

Time-Lock Labyrinth is a puzzle about timing doors. A small labyrinth of at most 12 × 12 cells holds one light
traveler that walks a fixed route of neighbouring cells from the entry to the exit, one cell per tick. Clockwork gates
stand on some cells of the route; every gate repeats a short loop of 2 … 8 slots, open or closed, shared by the whole
level, and the traveler waits in front of a closed gate until it opens. Sentinels patrol straight corridors back and
forth, one cell per tick; they never stop and the player cannot change them. The player never moves anything: they
edit events in the loop, opening or closing one gate in one slot, so that the traveler reaches the exit without ever
touching a sentinel and holds the exit for the level's hold.

The decisions below fix the rules; the clarify step may revisit any of them.

### Decisions recorded at specify (autonomous, owner delegation)

1. **A labyrinth of cells and a route.** The grid has `columns` × `rows` cells (each 2 … 12), numbered row-major
   (cell = row · columns + column). The route is a list of 2 … 32 distinct cells, each a neighbour (Manhattan distance
   1) of the one before; its first cell is the entry and its last the exit.
2. **Gates repeat a loop.** The level has loop length L (2 … 8). A gate stands on route index k (1 … last; at most 6
   gates, distinct, in route order) and has a pattern of L slots, each open (1) or closed (0). The traveler at route
   index i at tick t moves to i + 1 at tick t + 1 unless a gate stands on index i + 1 and its slot (t mod L), the
   slot of the departure tick, is closed; then it waits at i. At the exit it stays. The pattern repeats for the whole
   run.
3. **Sentinels shuttle.** 1 … 3 sentinels each patrol a straight corridor: a pivot cell, an axis (0: along the row,
   1: along the column), an amplitude A (1 … 4), a start offset in −A … +A and a start direction ±1, inward at an end;
   every tick it steps by the shared triangle wave (`ShuttleStep`). Its whole corridor lies in the grid, and no two
   sentinels' corridors share a cell, so sentinels never meet each other.
4. **Contacts.** The traveler touches a sentinel at tick t when both stand on one cell at t, or when they swapped cells
   between t − 1 and t. Bodies are checked as one list, the traveler first, then the sentinels in index order, with
   the shared-cell test before the swap test (`BodyContact.first`); the reported sentinel is the first in that order.
5. **Escape.** The run is judged tick by tick from 0: at each tick, contacts are checked first; the first contact ends
   the run as `caught(tick, sentinel)`. The traveler's arrival tick a is the first tick at which it stands on the exit;
   when the tick a + hold is reached with no contact up to it, the run is `escaped(a)`. A run that reaches the horizon
   without either is `stranded` (it never arrived, or the hold did not end by the horizon). The level's hold is
   0 … 6 ticks; a contact during the hold catches the traveler, a contact after it does not count.
6. **Edits are the control.** One edit toggles one slot of one unlocked gate (open ↔ closed). Locked gates keep their
   stored pattern. Each edit costs one step of the level's edit budget (1 … 40); undo refunds it.
7. **Judgement and commit.** The run is judged after every edit; a commit asks for it explicitly, as in the earlier
   kernels, and a level that can never be escaped carries `certifiedImpossible`, so a commit reports `impossible`.
8. **A prefix-sound constraint form.** For the shared product search, the variables are, per unlocked gate in route
   order and per slot in order, the slot's state (0 or 1). The traveler's run is fixed up to the first tick it stands
   in front of the first gate with an undecided slot. Constraint 0: even with every later gate open at once, the
   traveler cannot arrive and finish the hold by the horizon. Constraint 1: the traveler is caught on the part of the
   run that is already fixed. On a full assignment the first violated constraint is nil exactly when the run is
   `escaped`.

## Clarifications

### Session 2026-12-23

Five questions, each resolved autonomously with the recommended option under the owner's standing delegation; the
counts were checked by the independent model of every pattern. Rendering, persistence, catalog, camera and gesture
questions belong to R03-G20-03 … 08.

- Q: Is a swap of the traveler and a sentinel between two ticks a contact, or only a shared cell at a tick? → A: Both
  are contacts (decision 4, the shared `BodyContact.first` rule). A traveler and a sentinel on neighbouring cells that
  step toward each other pass through each other without ever sharing a cell; a light cannot slip through a patrol.
  Rejected: shared cells only, under which counterexample 1 would gain 2 escaping patterns; on the fixture it changes
  nothing (4 escape either way).
- Q: Does a contact during the hold catch the traveler, and one after the hold fail the run? → A: A contact up to and
  including tick a + hold catches; a contact after it does not count, because the run ends `escaped` at that tick
  (decision 5). Rejected: no hold (hold 0), under which counterexample 2 would gain 1 escaping pattern and the fixture
  1,383; contacts over the whole horizon, under which counterexample 3 would have no solution.
- Q: Which slot of a gate decides the move from tick t to tick t + 1: slot (t mod L) or slot ((t + 1) mod L)? → A:
  Slot (t mod L), the slot of the tick the traveler departs from (decision 2), as Pendulum Timeglass reads its holds.
  The other reading only rotates every pattern by one slot: the counts are equal on the fixture and all three
  counterexamples, but every witness differs (the fixture's gate 0 would open in slot 0 instead of slot 3), so the
  rule is fixed here and pinned by the tests.
- Q: Do the gate patterns repeat for the whole run, or act only on the loop's first pass? → A: For the whole run
  (decision 2): the loop is the clockwork the pitch names ("repeating gates"), and slot s acts at ticks s, s + L,
  s + 2L, …. Rejected: first pass only, under which the fixture would have no escaping pattern (2,048 caught,
  2,048 stranded).
- Q: May a sentinel's corridor cover the entry or the exit cell? → A: Yes. Only a traveler and a sentinel on one cell
  at tick 0 is refused (`startContact`); a corridor through the exit is the hold's whole challenge (the fixture's
  sentinel 1 and counterexamples 2 and 3 patrol the exit), and a corridor through the entry catches a traveler that
  waits there too long. Rejected: forbidding corridors on the entry and exit, which would remove the hold's meaning.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned labyrinth that loads the same everywhere (Priority: P1)

A level designer stores a level as integer data: the grid size, the route, the gates (route index and pattern), the
loop length, the locked gates, the sentinels (pivot cell, axis, amplitude, start offset, start direction), the hold,
the horizon and the edit budget. It loads to exactly the same level on every platform and refuses anything outside the
rules with a coded reason.

**Why this priority**: every other story reads a level; a level that loads differently on two platforms breaks
replay, certification and saves.

**Independent Test**: encode and decode fixed levels and compare bytes and fingerprints; feed invalid levels and
compare the reason codes.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g20-fx-small`, **When** it is encoded and decoded, **Then** the bytes are
   identical and the fingerprint equals the pinned value.
2. **Given** a level with 13 columns (or 1 row), a route cell outside the grid, two route cells that are not
   neighbours, a route that visits a cell twice, a gate on the entry, a pattern of the wrong length, a loop of 9
   slots, a sentinel corridor leaving the grid, two corridors sharing a cell, a hold of 7, a horizon of 121 or a
   budget of 0, **When** it is loaded, **Then** it is refused with the matching `r3-g20.*` code.
3. **Given** a level whose traveler shares a cell with a sentinel at tick 0, or whose start run already escapes,
   **When** it is loaded, **Then** it is refused (`startContact`, `startSolved`).

---

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

The player opens and closes gate slots. Every input becomes a normalized action (toggle, undo, redo, restart, commit)
with a tick; an illegal action is refused with a reason and a visual cue, and changes nothing.

**Why this priority**: the source requires typed `ActionRejected(reason, visualCue)` without state change; replay and
saves depend on it.

**Independent Test**: a fixed script of actions on fixed levels, comparing every state and rejection.

**Acceptance Scenarios**:

1. **Given** the fixture at its start, **When** the player toggles gate `g0` in slot 3, **Then** slot 3 of gate 0 is
   open, one edit is spent, and the run is judged again (`stranded`: the traveler now waits at gate 1); toggling it
   again closes the slot with a second edit.
2. **Given** the fixture, **When** the player toggles `g3` or `x`, slot 4 or −1, or a locked gate of another level,
   **Then** the action is refused as `unknownGate`, `badSlot` or `lockedGate` and the fingerprint is unchanged.
3. **Given** the fixture with its budget of 6 spent, **When** the player toggles again, **Then** it is refused as
   `budgetExhausted`, while undo still works.

---

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The judgement of a gate pattern is a pure function of the level and the patterns: a run of integer ticks, exact cells
and exact contacts. The renderer only shows it.

**Why this priority**: the source forbids renderer-owned truth and approximate predicates.

**Independent Test**: compare the readout (the traveler's and every sentinel's cell per tick and the judgement) of
fixed patterns with an independent evaluation written in the tests.

**Acceptance Scenarios**:

1. **Given** the fixture with gate 0 open in slot 3, gate 1 open in slot 0 and gate 2 open in slot 2, **When** it is
   judged, **Then** it is `escaped(15)`: the traveler waits at the entry until tick 3, at gate 1 from tick 5 to 8 and
   at gate 2 from tick 9 to 10, reaches the exit at tick 15 and holds it to tick 17, while sentinel 0 stands on the
   route at (3,1) at ticks 0, 6, 8, 14 and 16 and sentinel 1 on the exit at ticks 2, 6, 10 and 14.
2. **Given** the fixture with every slot open, **When** it is judged, **Then** the traveler reaches the exit at tick 8
   and is `caught(10, 1)` during its hold: sentinel 1 steps onto the exit.
3. **Given** counterexample 1, **When** its start is judged, **Then** the traveler and the sentinel swap cells between
   ticks 2 and 3 without ever sharing one, and the run is `caught(3, 0)`.

---

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit leaves play open; undo, redo and restart restore exact earlier states; nothing after an escaped or
impossible commit changes the state.

**Why this priority**: the source requires pause, undo and retry always supported and failure never corrupting saves.

**Independent Test**: undo, redo and restart sequences compared by fingerprint.

**Acceptance Scenarios**:

1. **Given** any sequence of accepted toggles, **When** each is undone, **Then** the fingerprints return in reverse
   order to the start, and redo replays them exactly.
2. **Given** a commit that reports `solved`, **When** any further action arrives, **Then** it is refused as
   `levelEnded`.

---

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared `PuzzleRules`, so the shared validator, the product search and the level pipeline
of R03-G20-02 … 03 can certify levels and witnesses.

**Why this priority**: the source requires a machine-verifiable bounded search, a witness for every shipped level and
an impossibility certificate for negative tests.

**Independent Test**: certify the fixture with the shared validator and refute counterexample 1 with the shared
product search.

**Acceptance Scenarios**:

1. **Given** the fixture, **When** `PuzzleValidator.certify` runs with the three-edit witness, **Then** it is `valid`
   with shortest 3 (maxLength 3, the only escaping pattern within 3 edits).
2. **Given** counterexample 1, **When** an exhaustive `ProductSearch` runs over its constraint form, **Then** it
   finds no solution and `RefutationChecker` accepts the refutation.

---

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g20-fx-small`: a grid of 6 columns × 6 rows, loop 4, hold 2, horizon 17, edit budget 6, no locked gate, every
gate closed at the start.

- **Route** (9 cells, as (column, row)): (0,1) entry, (1,1), (2,1), (3,1), (4,1), (4,2), (4,3), (4,4), (5,4) exit.
- **Gates:** gate 0 on route index 1 (1,1), gate 1 on index 3 (3,1), gate 2 on index 4 (4,1).
- **Sentinels:** sentinel 0 at pivot (3,2), along the column, amplitude 2, offset −1 (at (3,1)), direction +1, its
  corridor (3,0) … (3,4) crossing the route at (3,1); sentinel 1 at pivot (5,3), along the column, amplitude 1,
  offset −1 (at (5,2)), direction +1, its corridor (5,2) … (5,4) ending on the exit.

Facts:

- The start run is `stranded`: gate 0 never opens and the traveler never leaves the entry.
- All 4,096 patterns (12 slot bits) are reachable by toggles; the farthest is 12 edits away; 2,510 lie within the
  budget of 6. Exactly 4 escape, all `escaped(15)`: gate 0 open only in slot 3, gate 1 open only in slot 0, gate 2
  open in slot 2 and closed in slot 1, its slots 0 and 3 free (the traveler never consults them). The nearest, gate 2
  open only in slot 2, is 3 edits away by 6 shortest sequences; the others are 4, 4 and 5 edits away.
- 3,593 patterns end `caught` and 499 `stranded`.

### Edge Cases

- A gate slot the traveler never consults (it is not waiting in front of the gate at a tick of that slot) has no
  effect on the judgement, so a level can have several escaping patterns that differ only there.
- With every gate always open the traveler walks the route in (route length − 1) ticks; the hold then starts at once.
- A traveler waiting in front of a closed gate can still be caught by a sentinel that patrols its cell.
- A sentinel whose corridor never touches the route, nor a cell next to the traveler's path, can never catch it.
- A level with hold 0 is escaped at the arrival tick itself.
- A gate on the exit delays the arrival like any other gate.
- A sentinel corridor may cover the entry or the exit; only a shared cell at tick 0 is refused (`startContact`).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2001-001**: A level MUST be versioned, integer-only data holding the grid size (2 … 12 columns and rows),
  the route (2 … 32 cells), the gates (1 … 6, route index and pattern), the loop length (2 … 8), the locked gates, the
  sentinels (1 … 3: pivot cell, axis, amplitude 1 … 4, start offset, start direction), the hold (0 … 6), the horizon
  (1 … 120), the edit budget (1 … 40) and `certifiedImpossible`.
- **FR-R03G2001-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) and its
  fingerprint the SHA-256 of that encoding; decoding MUST accept only the canonical bytes.
- **FR-R03G2001-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError`, one stable
  `r3-g20.*` code per rule, checked in a fixed order (data model), including a traveler and a sentinel on one cell at
  tick 0 (`startContact`) and a start run that already escapes (`startSolved`).
- **FR-R03G2001-004**: The run MUST move the traveler by decision 2, every sentinel by decision 3, and give every
  body's cell at every tick 0 … horizon exactly.
- **FR-R03G2001-005**: Contacts MUST follow decision 4 (a shared cell at a tick, or a swap between two ticks) and the
  first contact in tick and body order MUST be reported.
- **FR-R03G2001-006**: The readout MUST give, per tick, the traveler's route index and cell, whether it waited, every
  sentinel's cell, and the run's judgement; it MUST be a pure function of the level and the patterns.
- **FR-R03G2001-007**: The win predicate MUST be `escaped(a)` exactly when the traveler first reaches the exit at
  tick a, a + hold ≤ horizon, and no contact happens at any tick up to a + hold (decision 5); otherwise the judgement
  is the first contact or `stranded`, and `impossible` on a `certifiedImpossible` level.
- **FR-R03G2001-008**: Actions MUST be normalized into `TimeLockLabyrinthAction` (toggle, undo, redo, restart, commit,
  each with a tick); illegal actions MUST be refused with a typed `ActionRejected(reason, cue)` in a fixed check order
  and MUST NOT change any state.
- **FR-R03G2001-009**: Play MUST provide undo and redo by snapshot (patterns and edits spent) and restart to the
  level's start patterns, all restoring exact fingerprints.
- **FR-R03G2001-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g20-time-lock-labyrinth`, moves
  (each unlocked gate's L toggles in gate then slot order) equal to the actions play accepts.
- **FR-R03G2001-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  SHA-256 over a fixed script's fingerprints MUST be pinned.
- **FR-R03G2001-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or app
  dependency, and every public declaration MUST carry `///` documentation.

### Input schema (the stored level, proposal)

| Field | Meaning |
|---|---|
| `version` | schema version, 1 |
| `id` | slug of at most 32 characters |
| `columns`, `rows` | grid size, each 2 … 12 |
| `route` | 2 … 32 distinct cell indices, each a neighbour of the one before |
| `gateIndices` | sorted distinct route indices 1 … last, 1 … 6 of them |
| `gatePatterns` | one list of `loop` slots (0 closed, 1 open) per gate |
| `loop` | loop length, 2 … 8 |
| `locked` | sorted distinct gate indices whose patterns are fixed; at least one gate stays unlocked |
| `sentinelPivots`, `sentinelAxes` | per sentinel (1 … 3): pivot cell; axis 0 (along the row) or 1 (column) |
| `sentinelAmplitudes`, `sentinelOffsets`, `sentinelDirections` | per sentinel: 1 … 4; −A … +A; ±1 (equal lengths) |
| `hold` | ticks the traveler must hold the exit, 0 … 6 |
| `horizon` | last tick of the run, 1 … 120 |
| `budget` | edit budget, 1 … 40 |
| `certifiedImpossible` | true when no pattern escapes |

### Key Entities

- **Level**: the stored labyrinth above; immutable.
- **Gate patterns**: the open and closed slots of every gate; the puzzle's state.
- **Run readout**: the traveler's and every sentinel's cell per tick, the traveler's waits, and the judgement.
- **Judgement**: `escaped(tick)`, `caught(tick, sentinel)`, `stranded` or `impossible`.
- **Action, rejection and play**: the normalized actions, their refusals with cues, and the play state with its
  history.

## Success Criteria *(mandatory)*

- **SC-R03G2001-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on the host
  and on both simulator runtimes.
- **SC-R03G2001-002**: At least one invalid-level case per reason code is refused with that code.
- **SC-R03G2001-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, and
  every rejection leaves the fingerprint unchanged.
- **SC-R03G2001-004**: The readouts and judgements of at least 8 fixed patterns equal an independent evaluation
  written in the tests, covering `escaped`, a shared-cell contact, a swap contact, a contact during the hold, a
  contact after the hold, `stranded` and `impossible`.
- **SC-R03G2001-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G2001-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 on the fixture.
- **SC-R03G2001-007**: On counterexample 1, an exhaustive `ProductSearch` finishes with 0 solutions and
  `RefutationChecker` accepts the refutation.
- **SC-R03G2001-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms (host,
  iOS 27.2 and iOS 26.5 simulators).

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. The fingerprint of play covers the patterns, the edits spent and the outcome but not the last
  tick, so the same accepted actions on different ticks give the same fingerprints. The run itself needs no
  snapshot: it is recomputed from the level and the patterns in at most 120 ticks.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  gate, bad slot, locked gate, budget exhausted; undo and redo with an empty list are refused as nothing to undo or
  redo.
  - `shakeGate`: an unknown gate (`unknownGate`: an id that is not a canonical `g<k>` of a gate 0 … g − 1) or a bad
    slot (`badSlot`: a slot outside 0 … L − 1);
  - `lockGate`: a locked gate (`lockedGate`);
  - `flashBudget`: a toggle over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The clockwork doors pulsing in offset loops, the timeline buffers, ghost
  trails and reversible deformation are presented from R03-G20-04 on; the renderer's acceptance uses actual
  screenshots captured from the GL renderer there, never mockups, and all of it is code-only procedural art (no image,
  model or generated asset). Every gate state, the traveler, every sentinel and every contact is also shown by a
  symbol and every tick by a number, so colour is never required.
- **Limits:** a grid of at most 12 × 12 cells, a route of 32 cells, 6 gates, a loop of 8 slots, 3 sentinels, a hold
  of 6, a horizon of 120 ticks, a budget of 40. A run computes at most 120 traveler moves, 3 · 120 = 360 sentinel
  steps and 6 · 121 = 726 pair tests (sentinel pairs never touch: their corridors are disjoint); the patterns
  have at most 6 · 8 = 48 slot bits, so the judgement digest is defined only for levels of at most 4,096 reachable
  patterns (the fixture has exactly 4,096).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every pattern on 2026-12-23; the tests repeat that check.

1. **A swap is a contact (impossibility certificate).** `r03-g20-cx-swap`: 6 columns × 2 rows, the route along row 0,
   cells 0 … 5 (entry 0, exit 5), loop 2, one gate on route index 4, hold 2, horizon 11, budget 4; one sentinel at
   pivot 3 along the row, amplitude 2, offset +2 (at 5), direction −1. The start run is `caught(3, 0)`: the traveler
   stands on 2 and the sentinel on 3 at tick 2, then on 3 and 2 at tick 3, passing through each other without sharing
   a cell. None of the 4 patterns escapes; the level must carry `certifiedImpossible: true`. A judgement that only
   tested shared cells would let 2 patterns escape (gate open in slot 1, `escaped(5)`).
2. **The hold counts (impossibility certificate).** `r03-g20-cx-hold`: 5 columns × 3 rows, route (0,1) … (4,1), loop
   2, one gate on route index 1, hold 3, horizon 8, budget 4; one sentinel at pivot (4,1), the exit, along the
   column, amplitude 1, offset 0, direction −1, returning to the exit every second tick. None of the 4 patterns
   escapes (`certifiedImpossible: true`); with a hold of 0 one would (`escaped(5)`, gate open in slot 1 only).
3. **A contact after the hold does not count (unique puzzle).** `r03-g20-cx-after`: 6 columns × 5 rows, route (0,2)
   … (5,2), loop 3, one gate on route index 1, hold 2, horizon 10, budget 4; one sentinel at pivot (5,2), the exit,
   along the column, amplitude 2, offset +2 (at (5,4)), direction −1. The start run is `stranded`. Exactly one of the
   8 patterns escapes (the gate open in slot 2 only, `escaped(7)`, one edit away); the sentinel steps onto the exit at
   tick 10, after the hold ended at tick 9. A judgement that counted contacts over the whole horizon would leave the
   level with no solution.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Time-Lock Labyrinth rules. None exists. It
never adds a second triangle wave, contact test, grid numbering, ring arithmetic, puzzle contract, product search,
canonical encoding or fingerprint. It is also rejected if the plan finds that its levels can be expressed unchanged as
levels of an existing game; the differences that make that impossible are (only here does the player schedule gates
that pace a single traveler through a labyrinth past patrols it cannot change):

- **Pendulum Timeglass (R03-G19):** the player freezes the moving bodies themselves in a loop of holds so that they
  stand on marks at one tick in a window; bodies collide with each other. Here the player never stops a body: the
  traveler follows a fixed route and only waits at gates the player schedules, the sentinels never stop, and the goal
  is an arrival held for a number of ticks, not an alignment of marks.
- **Ripple Clockwork (R03-G02):** gears summed into one 512-tick path through timed nodes; static dials, no gates, no
  route through cells, no moving obstacles.
- **Neon Mosaic Route, Spectrum Garden (R03-G12, G13):** routes and panes on a grid judged once; nothing moves in time.
- **Polar Waveglass, Surface Sonata, Interference Orchard, Wavefront Weaver (R03-G09, G14, G15, G18):** phase dials
  of a static field; the field is judged once, never run in time.
- **Round two:** no game paces a traveler with repeating gates.

`TimeLockLabyrinthCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `TimeLockLabyrinth`).
- The VisualCore API baseline is unchanged (no lift, research S1) and the documented-API checks pass.
- No reference regression is needed: VisualCore does not change.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `TimeLockLabyrinthCore` and `TimeLockLabyrinthCoreTests`
  added.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthRun.swift`: gate patterns, the run, contacts,
  the readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/` (level, run, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: round-three host group c gains `TimeLockLabyrinth`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G20 joins the nineteen
  round-three games there. It is linked into the app only from R03-G20-10 as a candidate and integrated at X-R03-G20.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- The traveler, gates, sentinels, contacts and ticks are readable as numbers, glyphs and symbols; colour alone is
  never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they built or used, all committed and tested:
  Pendulum Timeglass (R03-G19-01, its core committed with 65 + 14 host tests passing, which lifted `ShuttleStep` and
  `BodyContact` for this game) and Wavefront Weaver (R03-G18-01, its core committed with 67 + 4 host tests passing);
  both records wait on the simulator checks. Their play, rejection, constraint and pinning shapes this kernel follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 21338–22402: the design (sections 5.20.1–5.20.6, from line
    21338), the prompts (from line 21419) and the level manifest, acceptance scenarios and fault matrix that follow;
    the cross-round notes at line 1087.
  - `docs/catalog/experience-catalog.json`: R03-G20 (golden seed `3580540ea92d`).
  - Auto-Creator.md section 9.1, the R03-G20 card.
