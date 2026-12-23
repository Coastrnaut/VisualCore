# Feature Specification: R03-G19-01 — Pendulum Timeglass: domain rules and normalized action contract

**Feature Branch**: `r03-g19-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G19-01 (migration ledger, game feature of experience R03-G19) · FR-R03G1901-###,
SC-R03G1901-###, T-R03G1901-###

**Input**: the archived R03-G19-01 `/speckit-specify` prompt (round3.md 5.19.7, line 20354), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Pendulum Timeglass ("Shift timelines to synchronize
three moving pendulum shadows").

Canonical overrides:

- **Packaging (ADR-0009).** Pendulum Timeglass is experience R03-G19 (`r03-g19.pendulum-timeglass`, premium) inside
  the one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/PendulumTimeglass` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `PendulumTimeglassCore` (the nineteenth round-three core target)
    with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G19 and its gate X-R03-G19.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($3.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G19`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed. The source caps solver depth per world (14, 18, … 50 moves) and the number of distinct controls per world
  (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are R03-G19-02 and R03-G19-03; this
  feature defines the state, actions and predicates those levels use.
- **The source's generic predicate is made concrete by the pitch's own verb.** The archived win predicate reads
  "synchronize target events at the same integer tick without invalid contacts … held for 5 fixed ticks", and the
  archived controls read "Edit events in a short loop to produce a future alignment". Here the target events are the
  pendulums' shadows standing on their marks, the invalid contacts are bobs that touch, and the edited events are hold
  events in a short repeating loop (decisions 1 … 6). The "5 fixed ticks" hold cannot apply to bobs that move every
  tick and is not used (decision 4). The failure predicate's "budget overrun, impossible state certificate, invalid
  component collisions" maps to the edit budget, `certifiedImpossible` and the contact rule.
- **A time-stepped rule.** Every earlier round-three kernel judges a static configuration of dials or placements. This
  one runs a fixed-step timeline, state[k + 1] = F(state[k], holds[k]), from tick 0 to the horizon (at most 120
  ticks, one snapshot window of the source's state model), and judges the run.
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G18-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **Ring arithmetic** (`Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`): `RingTurns.wrapped` for the
    loop slot of a tick (tick mod loop length).
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G19-02 and R03-G19-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`; the kernel's constraint form (decision 7)
    feeds them, and the source's "bounded time-expanded search" is that bounded search over hold schedules, each
    judged by one run of at most 120 ticks.
  - **Encoding, hashing and history:** `CanonicalJSON` (sorted keys, LF, integers only) and its `fingerprint`,
    `StableHash` (SHA-256), `ReachableDigest` (a breadth-first digest of reachable states; the source's "cycle
    memoization" is its visited set), `SnapshotHistory` (undo and redo), `CurriculumText.isSlug` (ids) and
    `ReasonCodedError` (typed errors with a stable reason code).
  - **Two lifts (decided at plan, research S1).** The plan's copy check of the eighteen round-three cores and
    VisualCore found neither an integer back-and-forth step nor a contact test between moving bodies; Time-Lock
    Labyrinth (R03-G20) has the same fixed-step timeline and contact failure and would copy both. They are lifted as
    `ShuttleStep` (the exact triangle wave of decision 1) and `BodyContact.first(previous:current:)` (decision 3) in
    `VisualCoreMath` before the kernel uses them (proposal).

## Product meaning

Pendulum Timeglass is a puzzle about time. Up to four pendulums hang from pivots above one straight line of at most
24 positions; each bob swings one position per tick, back and forth between its two ends, and casts a shadow on the
line below. Every pendulum has a mark on the line. The player cannot push a pendulum; they can only make it wait.
Under the machine turns a short loop of 2 … 8 slots, a timeglass that repeats for the whole run: in each slot the
player may set holds, and a held pendulum stands still at every tick that falls on that slot, shifting its timeline
by one tick each time. The goal is a moment, inside a target window, when every shadow stands on its own mark at the
same tick, reached before any two bobs touch.

The decisions below fix the rules; the clarify step may revisit any of them.

### Decisions recorded at specify (autonomous, owner delegation)

1. **A bob swings in an exact triangle wave.** Pendulum k hangs from pivot pₖ with amplitude Aₖ (1 … 4); its bob
   stands at position xₖ = pₖ + oₖ with offset oₖ in −Aₖ … +Aₖ and a direction dₖ of +1 or −1. At an end
   (oₖ = ±Aₖ) the direction points back inward. One unheld tick moves the offset by dₖ; when the new offset reaches
   an end, the direction reverses. The whole track lies on the line (0 ≤ pₖ − Aₖ and pₖ + Aₖ ≤ width − 1).
2. **Holds live in a short loop.** The schedule has loop length L (2 … 8) slots; slot s holds a set of pendulums. The
   step from tick t to tick t + 1 holds every pendulum in slot (t mod L): a held bob keeps its offset and direction.
   The schedule repeats for the whole run, so a hold in a slot acts at ticks s, s + L, s + 2L, ….
3. **Contacts.** Two bobs touch at tick t when they stand on the same position at t, or when they swapped positions
   between t − 1 and t (each now stands where the other stood). Pairs are checked in index order (0, 1), (0, 2), …;
   at a tick the shared-position test comes before the swap test of the same pair.
4. **Synchronization.** The level has marks m₀ … mₙ₋₁ (distinct positions, each on its own pendulum's track) and a
   target window [first, last] of ticks inside 0 … horizon. The run is judged tick by tick from 0: at each tick,
   contacts are checked first; the first contact ends the run as `contact(tick, first, second)`. Otherwise, if the
   tick lies in the window and every bob stands on its mark, the run is `synced(tick)`. A run that reaches the horizon
   without either is `unsynced`. A contact after the synchronization tick does not count: the alignment has happened.
5. **Edits are the control.** One edit toggles one hold: pendulum k in slot s. Locked pendulums never get or lose a
   hold; the level's start schedule (usually empty) gives their holds. Each edit costs one step of the level's edit
   budget (1 … 40); undo refunds it.
6. **Judgement and commit.** The run is judged after every edit; a commit asks for it explicitly, as in the earlier
   kernels, and a level whose marks can never be synchronized carries `certifiedImpossible`, so a commit reports
   `impossible`.
7. **A prefix-sound constraint form.** For the shared product search, the variables are, per unlocked pendulum in
   index order and per slot in order, whether that pendulum is held in that slot (0 or 1). A pendulum is decided once
   its L variables are; a pendulum's run depends on its own holds only. Constraint 0: a decided pendulum never stands
   on its mark inside the window. Constraint 1: the decided pendulums have no window tick at which all of them stand
   on their marks with no contact among them at that tick or before. On a full assignment the first violated
   constraint is nil exactly when the run is `synced`.

## Clarifications

### Session 2026-12-23

Five questions, each resolved autonomously with the recommended option under the owner's standing delegation; the
counts were checked by the independent model of every schedule. Rendering, persistence, catalog, camera and gesture
questions belong to R03-G19-03 … 08.

- Q: Is a swap of two bobs between two ticks a contact, or only a shared position at a tick? → A: Both are contacts
  (decision 3). Two bobs on neighbouring positions that move toward each other pass through each other without ever
  sharing an integer position; a physical pendulum cannot. Rejected: shared positions only, under which
  counterexample 1 would gain 2 solutions; on the fixture it changes nothing (1 solution either way).
- Q: Does a contact after the synchronization tick fail the run? → A: No. The run is judged tick by tick and ends at
  the first contact or the first synchronized tick in the window (decision 4); the alignment is the goal and the
  machine may touch afterwards. Rejected: contacts over the whole horizon, under which the fixture (its bobs 0 and 1
  swap between ticks 13 and 14) and counterexample 3 would have no solution.
- Q: Do the holds in the loop act at every tick of their slot for the whole run, or only on the loop's first pass? →
  A: For the whole run (decision 2): the loop is the timeglass the pitch names ("Edit events in a short loop"), and
  a hold in slot s acts at s, s + L, s + 2L, …. Rejected: first pass only, under which counterexample 2 would gain 2
  solutions and the fixture would have none.
- Q: Does a held bob keep or change its direction? → A: It keeps its offset and its direction (decision 1). An end
  sets the direction inward when it is reached, so a bob held at an end leaves inward when released; reversing on a
  hold would point it off its track. Stepping then reversing at an end equals reversing before a step from an end on
  every schedule of the fixture (checked on 500 schedules), so the rule has one reading.
- Q: Does the archived "held for 5 fixed ticks" apply to bobs that move every tick? → A: No (canonical override). A
  bob that is not held leaves its mark on the next tick, so requiring every bob on its mark for 5 or even 2
  consecutive ticks leaves the fixture with no solution; synchronization is one tick, the "same integer tick" of the
  archived win predicate.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned timeglass that loads the same everywhere (Priority: P1)

A level designer stores a level as integer data: the line width, the pendulums (pivot, amplitude, start offset, start
direction, mark), the loop length, the start schedule, the locked pendulums, the horizon, the target window and the
edit budget. It loads to exactly the same level on every platform and refuses anything outside the rules with a coded
reason.

**Why this priority**: every other story reads a level; a level that loads differently on two platforms breaks
replay, certification and saves.

**Independent Test**: encode and decode fixed levels and compare bytes and fingerprints; feed invalid levels and
compare the reason codes.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g19-fx-small`, **When** it is encoded and decoded, **Then** the bytes are
   identical and the fingerprint equals the pinned value.
2. **Given** a level with a width of 25 (or 1), an amplitude of 5, a track that leaves the line, a start offset of
   +A with direction +1, two marks on one position, a mark off its own track, a loop of 9 slots, a horizon of 121, a
   window ending after the horizon, a hold of pendulum 3 in a three-pendulum level, or a budget of 0, **When** it is
   loaded, **Then** it is refused with the matching `r3-g19.*` code.
3. **Given** a level whose start run is already synchronized, or whose bobs share a position at tick 0, **When** it is
   loaded, **Then** it is refused (`startSolved`, `startContact`).

---

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

The player toggles holds in the loop. Every input becomes a normalized action (toggle, undo, redo, restart, commit)
with a tick; an illegal action is refused with a reason and a visual cue, and changes nothing.

**Why this priority**: the source requires typed `ActionRejected(reason, visualCue)` without state change; replay and
saves depend on it.

**Independent Test**: a fixed script of actions on fixed levels, comparing every state and rejection.

**Acceptance Scenarios**:

1. **Given** the fixture at its start, **When** the player toggles pendulum `p2` in slot 2, **Then** slot 2 holds
   pendulum 2, one edit is spent, and the run is judged again (`contact:6:0,1`); toggling it again removes the hold
   with a second edit.
2. **Given** the fixture, **When** the player toggles `p3` or `x`, slot 4 or −1, or a locked pendulum of another
   level, **Then** the action is refused as `unknownPendulum`, `badSlot` or `lockedPendulum` and the fingerprint is
   unchanged.
3. **Given** the fixture with its budget of 6 spent, **When** the player toggles again, **Then** it is refused as
   `budgetExhausted`, while undo still works.

---

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The judgement of a schedule is a pure function of the level and the holds: a run of integer ticks, exact contacts and
exact marks. The renderer only shows it.

**Why this priority**: the source forbids renderer-owned truth and approximate predicates.

**Independent Test**: compare the readout (the timeline of every bob and the judgement) of fixed schedules with an
independent evaluation written in the tests.

**Acceptance Scenarios**:

1. **Given** the fixture with holds `p2` in slot 2 and `p1`, `p2` in slot 3, **When** it is judged, **Then** it is
   `synced(11)`: at tick 11 the bobs stand at 8, 4 and 10, their marks, with no contact before; the swap of bobs 0
   and 1 between ticks 13 and 14 comes after and does not count.
2. **Given** the fixture's empty start schedule, **When** it is judged, **Then** it is `contact(6, 0, 1)`: bobs 0
   and 1 both stand at position 5 at tick 6.
3. **Given** counterexample 1, **When** its start is judged, **Then** bobs 0 and 1 swap between ticks 2 and 3 without
   ever sharing a position, and the run is `contact(3, 0, 1)`.

---

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit leaves play open; undo, redo and restart restore exact earlier states; nothing after a solved or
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
of R03-G19-02 … 03 can certify levels and witnesses.

**Why this priority**: the source requires a machine-verifiable bounded search, a witness for every shipped level and
an impossibility certificate for negative tests.

**Independent Test**: certify the fixture with the shared validator and refute counterexample 1 with the shared
product search.

**Acceptance Scenarios**:

1. **Given** the fixture, **When** `PuzzleValidator.certify` runs with the three-edit witness, **Then** it is `valid`
   with shortest 3 and one synchronized schedule.
2. **Given** counterexample 1, **When** an exhaustive `ProductSearch` runs over its constraint form, **Then** it
   finds no solution and `RefutationChecker` accepts the refutation.

---

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g19-fx-small`: a line of width 11, loop 4, horizon 16, window [8, 16], edit budget 6, no locked pendulum, an
empty start schedule.

| Pendulum | Pivot | Amplitude | Track | Start offset | Start direction | Mark |
|---|---|---|---|---|---|---|
| 0 | 7 | 2 | 5 … 9 | 0 (at 7) | +1 | 8 |
| 1 | 5 | 1 | 4 … 6 | 0 (at 5) | −1 | 4 |
| 2 | 9 | 1 | 8 … 10 | −1 (at 8) | +1 | 10 |

- The start run is `contact(6, 0, 1)`: unheld, bobs 0 and 1 meet at position 5 at tick 6.
- All 4,096 schedules (12 hold bits) are reachable by toggles; the farthest is 12 edits away. Exactly one is
  `synced`: `p2` held in slot 2 and `p1`, `p2` in slot 3, `synced(11)`, 3 edits away by 6 shortest sequences.
  3,775 schedules end in a contact and 320 are `unsynced`; 2,510 lie within the budget of 6.
- Its run has a swap contact of bobs 0 and 1 between ticks 13 and 14, after the synchronization: a judgement that
  counted contacts over the whole horizon would leave the fixture with no solution.

### Edge Cases

- A held pendulum keeps its direction: at an end it stays at the end and leaves inward when released.
- A hold set in a slot that never comes before the synchronization tick has no effect on the judgement.
- Holding every pendulum in every slot freezes the machine: the start positions repeat to the horizon.
- Two bobs whose tracks do not overlap can never touch.
- The window may start at tick 0 only if the start positions are not already on the marks (`startSolved`).
- A level with one pendulum has no contacts; its puzzle is pure timing (counterexample 2).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1901-001**: A level MUST be versioned, integer-only data holding the line width (2 … 24), 1 … 4 pendulums
  (pivot, amplitude 1 … 4, start offset, start direction, mark), the loop length (2 … 8), the start schedule, the
  locked pendulums, the horizon (1 … 120), the target window, the edit budget (1 … 40) and `certifiedImpossible`.
- **FR-R03G1901-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) and its
  fingerprint the SHA-256 of that encoding; decoding MUST accept only the canonical bytes.
- **FR-R03G1901-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError`, one stable
  `r3-g19.*` code per rule, checked in a fixed order (data model), including a start run with two bobs on one
  position at tick 0 (`startContact`) and a start run that is already synchronized (`startSolved`).
- **FR-R03G1901-004**: The run MUST step every unheld bob one position per tick by decision 1, hold every pendulum of
  slot (t mod L) at tick t by decision 2, and give every bob's position at every tick 0 … horizon exactly.
- **FR-R03G1901-005**: Contacts MUST follow decision 3 (a shared position at a tick, or a swap between two ticks) and
  the first contact in tick and pair order MUST be reported.
- **FR-R03G1901-006**: The readout MUST give, per tick, every bob's position and whether it was held, and the run's
  judgement; it MUST be a pure function of the level and the schedule.
- **FR-R03G1901-007**: The win predicate MUST be `synced(t)` exactly when tick t is the first tick in the window at
  which every bob stands on its mark and no contact happened at t or before (decision 4); otherwise the judgement is
  the first contact or `unsynced`, and `impossible` on a `certifiedImpossible` level.
- **FR-R03G1901-008**: Actions MUST be normalized into `PendulumTimeglassAction` (toggle, undo, redo, restart,
  commit, each with a tick); illegal actions MUST be refused with a typed `ActionRejected(reason, cue)` in a fixed
  check order and MUST NOT change any state.
- **FR-R03G1901-009**: Play MUST provide undo and redo by snapshot (schedule and edits spent) and restart to the
  level's start schedule, all restoring exact fingerprints.
- **FR-R03G1901-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g19-pendulum-timeglass`, moves
  (each unlocked pendulum's L toggles in pendulum then slot order) equal to the actions play accepts.
- **FR-R03G1901-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  SHA-256 over a fixed script's fingerprints MUST be pinned.
- **FR-R03G1901-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or app
  dependency, and every public declaration MUST carry `///` documentation.

### Input schema (the stored level, proposal)

| Field | Meaning |
|---|---|
| `version` | schema version, 1 |
| `id` | slug of at most 32 characters |
| `width` | number of positions on the line, 2 … 24 |
| `pivots`, `amplitudes`, `offsets`, `directions`, `marks` | one entry per pendulum (1 … 4, equal lengths) |
| `loop` | loop length, 2 … 8 |
| `startHolds` | `loop` lists of pendulum indices, each sorted and distinct |
| `locked` | sorted distinct pendulum indices whose holds are fixed; at least one pendulum stays unlocked |
| `horizon` | last tick of the run, 1 … 120 |
| `window` | [first, last] with 0 ≤ first ≤ last ≤ horizon |
| `budget` | edit budget, 1 … 40 |
| `certifiedImpossible` | true when no schedule synchronizes |

### Key Entities

- **Level**: the stored timeglass above; immutable.
- **Schedule**: the holds per slot; the puzzle's state.
- **Run readout**: every bob's position and held flag per tick, and the judgement.
- **Judgement**: `synced(tick)`, `contact(tick, first, second)`, `unsynced` or `impossible`.
- **Action, rejection and play**: the normalized actions, their refusals with cues, and the play state with its
  history.

## Success Criteria *(mandatory)*

- **SC-R03G1901-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on the host
  and on both simulator runtimes.
- **SC-R03G1901-002**: At least 17 invalid-level cases are each refused with their reason code, one or more per code
  (17 codes).
- **SC-R03G1901-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, and
  every rejection leaves the fingerprint unchanged.
- **SC-R03G1901-004**: The readouts and judgements of at least 8 fixed schedules equal an independent evaluation
  written in the tests, covering `synced`, a shared-position contact, a swap contact, a contact after the
  synchronization, `unsynced` and `impossible`.
- **SC-R03G1901-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1901-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 and one synchronized schedule on the
  fixture.
- **SC-R03G1901-007**: On counterexample 1, an exhaustive `ProductSearch` finishes with 0 solutions and
  `RefutationChecker` accepts the refutation.
- **SC-R03G1901-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms (host,
  iOS 27.2 and iOS 26.5 simulators).

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. The fingerprint of play covers the schedule, the edits spent and the outcome but not the last
  tick, so the same accepted actions on different ticks give the same fingerprints. The run itself needs no
  snapshot: it is recomputed from the level and the schedule in at most 120 ticks.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  pendulum, bad slot, locked pendulum, budget exhausted; undo and redo with an empty list are refused as nothing to
  undo or redo.
  - `shakePendulum`: an unknown pendulum (`unknownPendulum`: an id that is not a canonical `p<k>` of a pendulum
    0 … n − 1) or a bad slot (`badSlot`: a slot outside 0 … L − 1);
  - `lockPendulum`: a locked pendulum (`lockedPendulum`);
  - `flashBudget`: a toggle over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The phase-offset ghosted machinery, the stacked motion echoes, the timeline
  buffers and ghost trails are presented from R03-G19-04 on; the renderer's acceptance uses actual screenshots
  captured from the GL renderer there, never mockups, and all of it is code-only procedural art (no image, model or
  generated asset). Every mark, hold and contact is also shown by a symbol and every tick by a number, so colour is
  never required.
- **Limits:** a line of at most 24 positions, 4 pendulums, a loop of 8 slots, a horizon of 120 ticks, a budget of 40.
  A run computes at most 4 · 120 = 480 bob steps and 6 · 121 = 726 pair tests; a schedule has at most 4 · 8 = 32
  toggles and 2³² schedules, so the judgement digest is defined only for levels of at most 4,096 reachable schedules
  (the fixture has exactly 4,096).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every schedule on 2026-12-23; the tests repeat that check.

1. **A swap is a contact (impossibility certificate).** `r03-g19-cx-swap`: width 6, loop 2, horizon 7, window [4, 7],
   budget 4; pendulum 0 at pivot 3, amplitude 2, offset 0, direction −1, mark 2; pendulum 1 at pivot 2, amplitude 2,
   offset +2, direction −1, mark 1. The start run is `contact(3, 0, 1)`: the bobs stand at 1 and 2 at tick 2 and at
   2 and 1 at tick 3, passing through each other without sharing a position. None of the 16 schedules synchronizes;
   the level must carry `certifiedImpossible: true`. A judgement that only tested shared positions would synchronize 2
   schedules (both pendulums held in slot 1 only, `synced(5)`; both held in slot 0 only, `synced(6)`).
2. **A hold repeats with the loop (impossibility certificate).** `r03-g19-cx-repeat`: width 5, loop 2, horizon 5,
   window [5, 5], budget 4; one pendulum at pivot 2, amplitude 2, offset +1, direction +1, mark 1. Unheld, the bob
   stands at 0 at tick 5; it needs exactly one held tick before tick 5, but a hold in either slot acts two or three
   times in five ticks. None of the 4 schedules synchronizes (`certifiedImpossible: true`); a judgement in which a
   hold acted only once would synchronize 2.
3. **A contact after the alignment does not count (unique puzzle).** `r03-g19-cx-after`: width 6, loop 2, horizon 6,
   window [3, 6], budget 4; pendulum 0 at pivot 3, amplitude 1, offset −1, direction +1, mark 4; pendulum 1 at pivot
   2, amplitude 1, offset −1, direction +1, mark 2. The start run is `unsynced`. Exactly one of the 16 schedules
   synchronizes (`p1` held in slot 0 and `p0` in slot 1, `synced(3)`); its bobs touch later in the run. A judgement
   that counted contacts over the whole horizon would leave the level with no solution.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Pendulum Timeglass rules. None exists. It
never adds a second ring arithmetic, puzzle contract, product search, canonical encoding or fingerprint. It is also
rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the differences
that make that impossible are (only here does the player schedule discrete events in time, and only here do moving
bodies collide with each other):

- **Ripple Clockwork (R03-G02):** gears of integer radius, ratio and phase summed into one 512-tick path that must hit
  timed nodes within a hold and miss capsules; the controls are static dials, there is one moving point, and nothing
  collides with anything but fixed shapes.
- **Harmonic Helix, Harmonic Archipelago, Sinewave Sculptor (R03-G01, G04, G11):** a sampled curve or path through
  ordered targets; no events, no several moving bodies.
- **Polar Waveglass, Surface Sonata, Interference Orchard, Wavefront Weaver (R03-G09, G14, G15, G18):** phase dials
  of a static field; the field is judged once, never run in time.
- **Gradient Locksmith, Color Vaults, Photon Orchard (R03-G06, G16, G17):** dials of a static lock or routing.
- **Round two:** no game schedules holds in a repeating loop.

`PendulumTimeglassCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `PendulumTimeglass`).
- The VisualCore API baseline (only the `ShuttleStep` and `BodyContact` lines added) and the documented-API checks
  pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `PendulumTimeglassCore` and `PendulumTimeglassCoreTests`
  added.
- `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassRun.swift`: schedules, the run, contacts, the
  readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassPuzzle.swift`: the `PuzzleRules`
  conformance.
- Tests in `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/` (level, run, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `Packages/VisualCore/Sources/VisualCoreMath/ShuttleStep.swift` and `BodyContact.swift`, with
  `ShuttleStepTests.swift` and `BodyContactTests.swift` in `Packages/VisualCore/Tests/VisualCoreMathTests/` and
  their lines in `docs/api/visualcore-public-api.txt`.
- `.github/workflows/ci.yml`: round-three host group c gains `PendulumTimeglass`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G19 joins the eighteen
  round-three games there. It is linked into the app only from R03-G19-10 as a candidate and integrated at X-R03-G19.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Bobs, marks, holds, contacts and ticks are readable as numbers, glyphs and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used, all committed and tested: Wavefront
  Weaver (R03-G18-01, its core committed with 67 + 4 host tests passing) and Photon Orchard (R03-G17-01, its core
  committed with 67 + 11 host tests passing); both records wait on the simulator checks. Their play, rejection,
  constraint and pinning shapes this kernel follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 20273–21337: the design (sections 5.19.1–5.19.6, from line
    20273), the prompts (from line 20354) and the level manifest, acceptance scenarios and fault matrix that follow;
    the cross-round notes at line 1086.
  - `docs/catalog/experience-catalog.json`: R03-G19 (golden seed `887b3cb85fa4`).
  - Auto-Creator.md section 9.1, the R03-G19 card.
