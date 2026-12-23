# Feature Specification: R03-G21-01 — Phase Garden: domain rules and normalized action contract

**Feature Branch**: `r03-g21-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G21-01 (migration ledger, game feature of experience R03-G21) · FR-R03G2101-###,
SC-R03G2101-###, T-R03G2101-###

**Input**: the archived R03-G21-01 `/speckit-specify` prompt (round3.md 5.21.7, line 22484), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Phase Garden ("Bring three time-shifted flowers into
bloom at the same instant").

Canonical overrides:

- **Packaging (ADR-0009).** Phase Garden is experience R03-G21 (`r03-g21.phase-garden`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module `Packages/ExperiencesRound03/PhaseGarden`
    in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `PhaseGardenCore` (the twenty-first round-three core target) with
    its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G21 and its gate X-R03-G21.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($3.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G21`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed. The source caps solver depth per world (14, 18, … 50 moves) and the number of distinct controls per world
  (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are R03-G21-02 and R03-G21-03; this
  feature defines the state, actions and predicates those levels use.
- **The source's generic predicate is made concrete by the pitch's own verb.** The archived win predicate reads
  "synchronize target events at the same integer tick without invalid contacts … held for 6 fixed ticks", and the
  archived controls read "Edit events in a short loop to produce a future alignment". Here the synchronized events are
  the flowers' blooms, the invalid events are lone blooms beyond a flower's stamina (it wilts), the hold is the level's
  hold of 0 … 6 ticks after the common bloom (the "6 fixed ticks" is its maximum), and the edited events are gusts in a
  short repeating loop (decisions 1 … 8). The failure predicate's "budget overrun, impossible state certificate,
  invalid component collisions" maps to the edit budget, `certifiedImpossible` and wilting.
- **A time-stepped rule.** Like Pendulum Timeglass (R03-G19) and Time-Lock Labyrinth (R03-G20), this kernel runs a
  fixed-step timeline, state[k + 1] = F(state[k], gusts[k]), from tick 0 to the horizon (at most 120 ticks, one
  snapshot window of the source's state model), and judges the run.
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G20-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **Ring arithmetic** (`Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`): `RingTurns.wrapped` for the
    loop slot of a tick.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules` (with
    `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G21-02 and R03-G21-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`; the kernel's constraint form (decision 8)
    feeds them, and the source's "bounded time-expanded search" is that bounded search over gust loops, each judged by
    one run of at most 120 ticks.
  - **Encoding, hashing and history:** `CanonicalJSON` (sorted keys, LF, integers only) and its `fingerprint`,
    `StableHash` (SHA-256), `ReachableDigest` (a breadth-first digest of reachable states; the source's "cycle
    memoization" is its visited set), `SnapshotHistory` (undo and redo), `CurriculumText.isSlug` and
    `canonicalInteger` (ids) and `ReasonCodedError` (typed errors with a stable reason code).
  - No further helper is lifted: the plan's copy check of VisualCore and the twenty round-three cores found none that
    a second game would copy (research S1), so VisualCore is unchanged.

## Product meaning

Phase Garden is a puzzle about timing growth. A garden holds 2 … 4 flowers. Each flower grows through a cycle of
3 … 12 phases, one phase per tick, and blooms when its phase reaches its cycle; then it starts over. Blooming flowers
shed pollen along fixed links that push other flowers forward, sometimes into bloom in the same instant. The player
never moves anything: they edit a short repeating loop of gusts, each gust giving one flower one extra step of growth
at that tick, so that every flower blooms at the same instant before any of them blooms alone too often and wilts.

The decisions below fix the rules; the clarify step may revisit any of them.

### Decisions recorded at specify (autonomous, owner delegation)

1. **Flowers and cycles.** The level has 2 … 4 flowers. Flower i has a cycle C_i (3 … 12), a start phase in
   0 … C_i − 1 and a stamina of 0 … 6 lone blooms.
2. **Gusts repeat a loop.** The level has loop length L (2 … 8) and a gust loop of L slots; each slot holds 0 (calm)
   or k (1 … n: a gust on flower k − 1). The transition from tick t to t + 1 uses slot (t mod L), the slot of the
   departure tick; the loop repeats for the whole run.
3. **Growth.** From tick t to t + 1 every flower's phase rises by 1, and the gusted flower's by 1 more.
4. **Blooms and pollen.** After growth, every flower whose phase has reached its cycle blooms, in index order. Pollen
   links are level-fixed (from, to, nudge 1 … 3), stored sorted. Blooming flowers are processed in the order they
   bloomed; each pushes the target of each of its links (in stored order) forward by the nudge unless that target has
   already bloomed in this tick; a pushed flower whose phase reaches its cycle blooms too and joins the end of the
   order. Each flower blooms at most once per tick. Every flower that bloomed restarts at phase 0 (excess growth is
   lost). The set of flowers that bloom, and every phase after the tick, do not depend on that order (pushes only add,
   and a bloomed flower resets whatever it received); the order only fixes the bloom list of the readout.
5. **Lone blooms and wilting.** A bloom at a tick in which not every flower blooms is a lone bloom. A flower's lone
   blooms are counted over the run; the first lone bloom beyond its stamina wilts it, and the run ends as
   `wilted(tick, flower)` (the lowest index when several wilt at one tick).
6. **Sync and hold.** The garden is synced at the first tick T at which every flower blooms. The run is `synced(T)`
   when T + hold ≤ horizon and no flower wilts at ticks T + 1 … T + hold; a sync with T + hold > horizon ends the run
   as `unsynced`, and a run that reaches the horizon without a sync is `unsynced` too. A bloom shared by every flower
   is never lone, also during the hold. The level's hold is 0 … 6 ticks.
7. **Edits and judgement.** One edit sets one unlocked slot to another value (calm or a flower). Locked slots keep their
   stored value. Each edit costs one step of the level's edit budget (1 … 40); undo refunds it. The run is judged
   after every edit; a commit asks for it explicitly, and a level that can never be synced carries
   `certifiedImpossible`, so a commit reports `impossible`.
8. **A prefix-sound constraint form.** For the shared product search, the variables are the unlocked slots in order,
   each with the domain 0 … n. Given a prefix, the run is fixed up to the first tick t* whose transition uses an
   undecided slot. Constraint 1: the run wilts at a tick ≤ t*. Constraint 0: the run is already decided `unsynced` by
   t* (a sync too late for the hold). On a full assignment the first violated constraint is nil exactly when the run
   is `synced`.

## Clarifications

### Session 2026-12-23

Resolved autonomously under the owner's standing delegation with the recommended option; each was checked against an
independent enumeration of every loop of the fixture and the three counterexamples (the counts below).

- Q: Does a flower pushed over its cycle by pollen bloom in the same tick, or only in the next? → A: In the same tick
  (cascade, decision 4). Rejected: blooming in the next tick, which would make pollen a slow nudge and remove the
  "same instant" chains the pitch names; without the cascade the fixture keeps 42 of its 68 syncing loops and
  counterexample 1 has none.
- Q: Does a bloom shared by every flower count as a lone bloom, including during the hold? → A: No; only a bloom in a
  tick in which not every flower blooms is lone (decisions 5 and 6). Rejected: counting a shared bloom in the hold,
  which would punish a garden for staying in sync. The counts are equal on all four levels (68, 1, 0, 0); the rule
  is fixed so that later levels with long holds cannot differ silently.
- Q: Does a gust's or a push's extra growth carry past a bloom into the next cycle, or is it lost at the reset? → A:
  Lost: every bloomed flower restarts at phase 0 (decision 4). Rejected: carrying the excess, which makes a cycle
  shorter after a gust and gives counterexample 1 a second syncing loop (2 instead of 1), breaking its uniqueness.
- Q: When the first common bloom comes too late for the hold to end by the horizon, does the run end at once as
  `unsynced`, or keep looking for a later common bloom? → A: It ends at once (decision 6); a later common bloom
  would end even later. Rejected: continuing, which never changes a judgement (a later sync is later still) but makes
  the prefix-sound constraint form harder to state. The counts are equal (68, 1, 0, 0).
- Q: In what order is the cascade processed, and does the order matter? → A: Bloom order, links in stored (sorted)
  order (decision 4); the judgement is order-independent, and only the readout's bloom list follows the order.
  Checked by reversing the link order on all four levels: equal counts (68, 1, 0, 0).
- Rendering, persistence, the level catalog, camera, gestures, fallback paths and device resource caps belong to
  R03-G21-03 … R03-G21-08; this feature has no GPU, file or device surface, so none of them is open here.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned garden that loads the same everywhere (Priority: P1)

A level designer stores a level as integer data: the flowers' cycles, start phases and stamina, the pollen links, the
loop length, the gust loop, the locked slots, the hold, the horizon and the edit budget. It loads to exactly the same
level on every platform and refuses anything outside the rules with a coded reason.

**Why this priority**: every other story reads a level; a level that loads differently on two platforms breaks
replay, certification and saves.

**Independent Test**: encode and decode fixed levels and compare bytes and fingerprints; feed invalid levels and
compare the reason codes.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g21-fx-small`, **When** it is encoded and decoded, **Then** the bytes are
   identical and the fingerprint equals the pinned value.
2. **Given** a level with 1 or 5 flowers, a cycle of 2 or 13, a start phase equal to its cycle, a stamina of 7, a link
   from a flower to itself, a nudge of 4, a loop of 9 slots, a gust on flower 4 of 3, every slot locked, a hold of 7,
   a horizon of 121 or a budget of 0, **When** it is loaded, **Then** it is refused with the matching `r3-g21.*` code.
3. **Given** a level whose start loop already syncs, **When** it is loaded, **Then** it is refused (`startSolved`).

---

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

The player sets gust slots. Every input becomes a normalized action (set a slot's gust, undo, redo, restart, commit)
with a tick; an illegal action is refused with a reason and a visual cue, and changes nothing.

**Why this priority**: the source requires typed `ActionRejected(reason, visualCue)` without state change; replay and
saves depend on it.

**Independent Test**: a fixed script of actions on fixed levels, comparing every state and rejection.

**Acceptance Scenarios**:

1. **Given** the fixture at its start, **When** the player sets slot `s1` to flower `f1`, **Then** slot 1 gusts flower
   1, one edit is spent, and the run is judged again (`wilted(8, 2)` still: flower 2 blooms alone at tick 8); setting
   it back to `f0` costs a second edit.
2. **Given** the fixture, **When** the player sets `s6` or `x`, targets `f3` or `y`, sets a slot to the value it
   already holds, or sets a locked slot of another level, **Then** the action is refused as `unknownSlot`,
   `unknownFlower`, `unchanged` or `lockedSlot` and the fingerprint is unchanged.
3. **Given** the fixture with its budget of 6 spent, **When** the player sets a slot again, **Then** it is refused as
   `budgetExhausted`, while undo still works.

---

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The judgement of a gust loop is a pure function of the level and the loop: a run of integer ticks with exact phases,
blooms and counts. The renderer only shows it.

**Why this priority**: the source forbids renderer-owned truth and approximate predicates.

**Independent Test**: compare the readout (every flower's phase, the blooms and the lone counts per tick, and the
judgement) of fixed loops with an independent evaluation written in the tests.

**Acceptance Scenarios**:

1. **Given** the fixture with gusts on flower 1 in slots 1, 3 and 5 (loop `0,2,0,2,0,2`), **When** it is judged,
   **Then** it is `synced(8)`: the phases go (0,0,1), (1,1,2), (2,3,3), (3,4,4), (4,6,5), (5,7,6), (6,9,7), (7,10,8),
   and at tick 8 all three flowers bloom together; no flower blooms alone during the hold to tick 12.
2. **Given** the fixture's start loop (gusts on flower 0 in slots 1, 3 and 5), **When** it is judged, **Then**
   flower 0 blooms alone at tick 6 (its one allowed lone bloom) and flower 2 blooms alone at tick 8 with stamina 0:
   `wilted(8, 2)`.
3. **Given** counterexample 1, **When** its only syncing loop is judged, **Then** flower 0's pollen pushes flower 1
   into bloom in the same tick, and the run is `synced(3)`.

---

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit leaves play open; undo, redo and restart restore exact earlier states; nothing after a synced or
impossible commit changes the state.

**Why this priority**: the source requires pause, undo and retry always supported and failure never corrupting saves.

**Independent Test**: undo, redo and restart sequences compared by fingerprint.

**Acceptance Scenarios**:

1. **Given** any sequence of accepted edits, **When** each is undone, **Then** the fingerprints return in reverse
   order to the start, and redo replays them exactly.
2. **Given** a commit that reports `solved`, **When** any further action arrives, **Then** it is refused as
   `levelEnded`.

---

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared `PuzzleRules`, so the shared validator, the product search and the level pipeline
of R03-G21-02 … 03 can certify levels and witnesses.

**Why this priority**: the source requires a machine-verifiable bounded search, a witness for every shipped level and
an impossibility certificate for negative tests.

**Independent Test**: certify the fixture with the shared validator and refute counterexample 2 with the shared
product search.

**Acceptance Scenarios**:

1. **Given** the fixture, **When** `PuzzleValidator.certify` runs with the three-edit witness, **Then** it is `valid`
   with shortest 3 (maxLength 3, the only syncing loop within 3 edits).
2. **Given** counterexample 2, **When** an exhaustive `ProductSearch` runs over its constraint form, **Then** it
   finds no solution and `RefutationChecker` accepts the refutation.

---

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g21-fx-small`: three flowers with cycles 8, 12 and 9, start phases 0, 0 and 1 and stamina 1, 1 and 0; one pollen
link from flower 1 to flower 2 with nudge 1; loop 6 with the start loop `0,1,0,1,0,1` (gusts on flower 0 in slots 1,
3 and 5); no locked slot; hold 4, horizon 24, edit budget 6.

- The start run is `wilted(8, 2)`.
- All 4,096 loops (6 slots of 4 values) are reachable by edits; the farthest is 6 edits away; 694 lie within 3 edits.
- Exactly 68 loops sync, all at tick 7 or 8; 4,028 wilt. The nearest, `0,2,0,2,0,2` (the gusts moved to flower 1),
  is 3 edits away by 6 shortest sequences; the others are 4 (16 loops), 5 (33) and 6 (18) edits away.

### Edge Cases

- A gust on a flower that blooms anyway in that tick has no effect: excess growth is lost at the reset.
- A pollen push on a flower that has already bloomed in this tick is ignored, so a cascade never loops.
- With stamina 0 every bloom before the common one wilts its flower.
- A level with hold 0 is synced at the common bloom itself.
- A sync whose hold would end after the horizon is `unsynced`, decided at the sync tick.
- Two links between the same pair in the same direction are refused; links in both directions are allowed.
- A loop slot whose ticks all come after the run is decided has no effect, so several loops can share a judgement.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2101-001**: A level MUST be versioned, integer-only data holding 2 … 4 flowers (cycle 3 … 12, start phase
  0 … cycle − 1, stamina 0 … 6), 0 … 12 pollen links (from ≠ to, nudge 1 … 3, sorted, no repeated pair), the loop
  length (2 … 8), the gust loop (values 0 … n), the locked slots (sorted, distinct, fewer than the loop), the hold
  (0 … 6), the horizon (1 … 120), the edit budget (1 … 40) and `certifiedImpossible`.
- **FR-R03G2101-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) and its
  fingerprint the SHA-256 of that encoding; decoding MUST accept only canonical bytes.
- **FR-R03G2101-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError`, one stable
  code per rule (`r3-g21.*`), checked in a fixed order, including a start loop that already syncs (`startSolved`).
- **FR-R03G2101-004**: The run MUST grow every flower by decision 3 and process blooms and pollen by decision 4, with
  the slot of each transition by decision 2.
- **FR-R03G2101-005**: Lone blooms and wilting MUST follow decision 5, and the sync and hold decision 6.
- **FR-R03G2101-006**: The readout MUST give, for every tick 0 … horizon whatever the judgement, every flower's
  phase, the flowers that bloomed (in bloom order) and every flower's lone-bloom count, and the judgement, with a
  stable hash of that readout.
- **FR-R03G2101-007**: The win predicate MUST be `synced(T)` exactly by decision 6; the failure judgements MUST be
  `wilted(tick, flower)`, `unsynced` and, on a certified level at commit, `impossible`.
- **FR-R03G2101-008**: Actions MUST be normalized into `PhaseGardenAction` (set gust, undo, redo, restart, commit)
  with a tick; an illegal action MUST return `ActionRejected(reason, cue)` and change nothing.
- **FR-R03G2101-009**: Play MUST provide undo and redo by snapshot (loop and edits spent) and restart to the start loop
  as an undoable step.
- **FR-R03G2101-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g21-phase-garden`, moves in a fixed
  order (unlocked slots in order, values in order, the current value skipped) and `isSolved` exactly when the run is
  synced, and MUST provide the prefix-sound constraint form of decision 8 for `ProductSearch`.
- **FR-R03G2101-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  judgement digest over every reachable loop MUST be defined for levels of at most 4,096 reachable loops.
- **FR-R03G2101-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or app
  dependency, and every public declaration MUST carry `///` documentation.

### Input schema (the stored level, proposal)

| Field | Meaning |
|---|---|
| `version` | schema version, 1 |
| `id` | slug of at most 32 characters |
| `periods` | per flower (2 … 4): cycle length, 3 … 12 |
| `phases` | per flower: start phase, 0 … cycle − 1 |
| `stamina` | per flower: allowed lone blooms, 0 … 6 |
| `linkFrom`, `linkTo`, `linkNudge` | per link (0 … 12, equal lengths): source, target (≠ source), nudge 1 … 3 |
| `loop` | loop length, 2 … 8 |
| `gusts` | the start loop: `loop` values, 0 calm or k for flower k − 1 |
| `locked` | sorted distinct slots whose gust is fixed; at least one slot stays unlocked |
| `hold` | ticks after the common bloom, 0 … 6 |
| `horizon` | last tick of the run, 1 … 120 |
| `budget` | edit budget, 1 … 40 |
| `certifiedImpossible` | true when no loop syncs |

### Key Entities

- **Level**: the stored garden above; immutable.
- **Gust loop**: the value of every slot; the puzzle's state.
- **Run readout**: every flower's phase, the blooms and the lone counts per tick, and the judgement.
- **Judgement**: `synced(tick)`, `wilted(tick, flower)`, `unsynced` or `impossible`.
- **Action, rejection and play**: the normalized actions, their refusals with cues, and the play state with its
  history.

## Success Criteria *(mandatory)*

- **SC-R03G2101-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on the host
  and on both simulator runtimes.
- **SC-R03G2101-002**: At least one invalid-level case per reason code is refused with that code.
- **SC-R03G2101-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, and
  its chain of fingerprints is pinned.
- **SC-R03G2101-004**: The readouts and judgements of at least 8 fixed loops equal an independent evaluation written
  in the tests, covering every judgement kind (synced, wilted by a lone bloom, wilted during the hold, unsynced by a
  late sync, unsynced by the horizon, impossible; the fixed level `r03-g21-tight` shows the first five).
- **SC-R03G2101-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G2101-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 on the fixture.
- **SC-R03G2101-007**: On counterexample 2, an exhaustive `ProductSearch` finishes with 0 solutions and
  `RefutationChecker` accepts the refutation.
- **SC-R03G2101-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms (host,
  iOS 27.2 and iOS 26.5 simulators).

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. The fingerprint of play covers the loop, the edits spent and the outcome but not the last tick,
  so the same accepted actions on different ticks give the same fingerprints. The run itself needs no snapshot: it is
  recomputed from the level and the loop in at most 120 ticks.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  slot, unknown flower, locked slot, unchanged value, budget exhausted; undo and redo with an empty list are refused
  as nothing to undo or redo.
  - `shakeSlot`: an unknown slot (`unknownSlot`: an id that is not a canonical `s<k>` of a slot 0 … L − 1) or an
    unknown flower (`unknownFlower`: neither `calm` nor a canonical `f<k>` of a flower 0 … n − 1);
  - `lockSlot`: a locked slot (`lockedSlot`);
  - `flashBudget`: an edit over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), an unchanged value (`unchanged`), nothing to undo, nothing to
    redo.
- **UI behaviour:** none in this feature. The overlapping spectral petal states, temporal mandalas, timeline buffers,
  ghost trails and reversible deformation are presented from R03-G21-04 on; the renderer's acceptance uses actual
  screenshots captured from the GL renderer there, never mockups, and all of it is code-only procedural art (no image,
  model or generated asset). Every flower's phase and stamina, every gust and every bloom is also shown by a number
  or symbol, so colour is never required.
- **Limits:** 4 flowers, cycles of 12, 12 links, a loop of 8 slots, a hold of 6, a horizon of 120 ticks, a budget of
  40. A run computes at most 120 ticks of 4 growth steps, 4 blooms and 12 pushes each; the loop has at most 5⁸ =
  390,625 values, so the judgement digest is defined only for levels of at most 4,096 reachable loops (the fixture has
  exactly 4,096).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every loop on 2026-12-23; the tests repeat that check.

1. **Pollen cascades within a tick (unique puzzle).** `r03-g21-cx-cascade`: two flowers with cycles 6 and 5, start
   phases 3 and 4, stamina 0 and 1; a link from flower 0 to flower 1 with nudge 1; loop 2, start loop `0,0`, hold 1,
   horizon 6, budget 3. The start run is `wilted(3, 0)`. Exactly one of the 9 loops syncs (`2,2`, `synced(3)`, 2 edits
   away): at tick 3 flower 0 blooms and its pollen pushes flower 1 into bloom in the same tick. A rule without the
   cascade would leave no syncing loop.
2. **Lone blooms wilt (impossibility certificate).** `r03-g21-cx-wilt`: two flowers with cycles 3 and 3, start phases
   0 and 2, stamina 1 and 0; a link from flower 0 to flower 1 with nudge 1; loop 2, hold 2, horizon 8, budget 3. Flower
   1 blooms alone at tick 1 in every loop, so all 9 loops end `wilted(1, 1)`; the level must carry
   `certifiedImpossible: true`. With one more stamina per flower, 2 loops would sync (`0,0` at tick 3 and `1,2` at
   tick 2).
3. **The hold must fit the horizon (impossibility certificate).** `r03-g21-cx-late`: two flowers with cycles 6 and 4,
   start phases 0 and 2, stamina 1 and 1; a link from flower 0 to flower 1 with nudge 1; loop 2, hold 3, horizon 6,
   budget 3. No loop syncs in time: 3 loops sync too late for the hold (`unsynced`) and 6 wilt; the level must carry
   `certifiedImpossible: true`. With hold 0 those 3 would sync (`0,0` at tick 6, `1,2` and `2,1` at tick 4).

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Phase Garden rules. None exists. It never
adds a second ring arithmetic, puzzle contract, product search, canonical encoding or fingerprint. It is also rejected
if the plan finds that its levels can be expressed unchanged as levels of an existing game; the differences that make
that impossible are (only here does the player time extra growth so that independent cycles, coupled by pollen, align
in one instant):

- **Pendulum Timeglass (R03-G19):** the player freezes moving bodies in space so that they stand on marks; bodies
  collide by position. Here nothing moves in space: flowers have phases, not positions, a gust advances a phase
  instead of stopping a body, and blooms cascade through pollen links.
- **Time-Lock Labyrinth (R03-G20):** the player schedules gates that pace one traveler along a route past patrols.
  Here there is no route, no traveler and no patrol; every flower is a target, and the failure is wilting from lone
  blooms, not a contact.
- **Ripple Clockwork (R03-G02):** gears summed into one 512-tick path through timed nodes; static dials, no loop of
  events, no coupling.
- **Standing Wave Garden (R03-G10):** a garden of standing modes judged once; nothing grows in time.
- **Round two:** no game couples cycles by pulses.

`PhaseGardenCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `PhaseGarden`).
- The VisualCore API baseline is unchanged (no lift, research S1) and the documented-API checks pass.
- No reference regression is needed: VisualCore does not change.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `PhaseGardenCore` and `PhaseGardenCoreTests` added.
- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenRun.swift`: the gust loop, the run, blooms and pollen, the
  readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/PhaseGarden/CoreTests/` (level, run, play, puzzle, the three counterexamples,
  the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: round-three host group c gains `PhaseGarden`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G21 joins the twenty
  round-three games there. It is linked into the app only from R03-G21-10 as a candidate and integrated at X-R03-G21.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Phases, blooms, stamina and gusts are readable as numbers and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used, all committed and tested:
  Time-Lock Labyrinth (R03-G20-01, its core committed with 65 host tests passing) and Pendulum Timeglass (R03-G19-01,
  65 + 14 host tests); both records wait on the simulator checks. Their play, rejection, constraint and pinning shapes
  this kernel follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 22403–23400: the design (sections 5.21.1–5.21.6, from line
    22403), the prompts (from line 22484) and the level manifest, acceptance scenarios and fault matrix that follow;
    the cross-round notes at line 1088.
  - `docs/catalog/experience-catalog.json`: R03-G21 (golden seed `a59ecfd09dcd`).
  - Auto-Creator.md section 9.1, the R03-G21 card.
