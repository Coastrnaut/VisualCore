# Feature Specification: R03-G10-01 — Standing Wave Garden: domain rules and normalized action contract

**Feature Branch**: `r03-g10-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-22

**Status**: Draft

**Ledger gate**: R03-G10-01 (migration ledger, game feature of experience R03-G10) · FR-R03G1001-###,
SC-R03G1001-###, T-R03G1001-###

**Input**: the archived R03-G10-01 `/speckit-specify` prompt (round3.md 5.10.7, line 10764), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Standing Wave Garden ("Change boundary lengths so
growing peaks lift tiny seeds into sockets").

Canonical overrides:

- **Packaging (ADR-0009).** Standing Wave Garden is experience R03-G10 (`r03-g10.standing-wave-garden`, premium)
  inside the one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/StandingWaveGarden` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `StandingWaveGardenCore` (the tenth round-three core target) with
    its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G10 and its gate X-R03-G10.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G10`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "harmonic field config" index. The source caps solver depth per world (14, 18, … 50 moves) and the
  number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver
  are R03-G10-02 and R03-G10-03; this feature defines the state, actions and predicates those levels use.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-22; the kernel builds on them (proposal) and re-implements none of them.
  - **Integer sine table** (`Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile.swift`, lifted at R03-G09-01):
    `CyclicProfile.cosineTable(steps:scale:)` derives an exact scaled cosine table from `HarmonicKernel.sinCos`; the
    garden's 48-entry sine table (decision 2) is that table at 48 steps and scale 16, read a quarter turn later, and
    `CyclicProfile.meets(_:_:)` decides whether a seed's rise meets a thorn band (decision 7). No platform `sin` is
    used.
  - **Exact rounding** (`VisualCoreMath/GridPoint.swift`): `GridPoint.roundedQuotient(_:_:)` rounds a quotient half
    away from zero; the phase index of decision 3 is that quotient.
  - **Ring arithmetic** (`VisualCoreMath/RingTurns.swift`): `RingTurns.distance`, `RingTurns.stepped` and
    `RingTurns.plan` give the distance and steps on a ring; each bed's mode dial is a ring over its allowed list. Wall
    dials do not wrap (decision 5); their distance is the plain index difference.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G10-02 and R03-G10-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per adjustable dial (its allowed
    values) is exactly the source's "bounded integer-frequency enumeration": a finished search with solution count 1
    is a uniqueness proof and one with count 0 the impossibility certificate. This feature only makes the judgement
    usable as a prefix test (FR-R03G1001-007); the solver is R03-G10-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`), `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`) and `SteppedDrag` (`VisualCoreScenes/SteppedControls.swift`,
    for the wall and mode dials of R03-G10-06).
  - **Not reused, on purpose:** `StandingMode` (`VisualCoreMath/StandingMode.swift`, Harmonic Archipelago's string
    mode) samples a string of a fixed 8, 16 or 32 segments at its own sample points with a phase in time; here the
    bed's length changes by whole cells and a seed's position inside its bed is any cell, so the argument π · m · x / L
    has a denominator L of 2 … 94 that `StandingMode` does not accept. The plan checks whether a helper that maps a
    position in an interval of any length to a phase index is game-free and, if so, lifts it into `VisualCoreMath`.

## Product meaning

A Standing Wave Garden level is a **garden** of W cells (positions 0 … W) stretched between two fixed edges. Movable
**walls** (1 … 4) stand at whole positions inside it and split the garden into **beds** (one more than the walls). Each
bed is a membrane fixed at both of its boundaries that rings in a standing wave: bed b, from boundary a to boundary e,
has length L = e − a, a **mode** m (the number of half-waves across the bed, 1 … 6) and an **amplitude** A (1 … 4). Tiny
**seeds** rest at fixed garden positions. When the garden rings, a seed at position X inside bed b (a < X < e) is lifted
to the height

  h = A · S[q mod 48],   q = round-half-away-from-zero(24 · m · (X − a) / L)

where S is a pinned table of 48 integers (16 · sin(k · 7.5°), rounded). A seed exactly on a wall rests on a node:
its height is 0. Each seed has a **socket**, a window of heights lo … hi it must reach; a **thorn** is a band of
heights a particular seed must not brush on its way from rest (height 0) up or down to its final height.

The player changes the **boundary lengths**: stepping a wall one cell lengthens one bed and shortens its neighbour, so
the crests of both beds slide past the seeds, and a seed can even change bed. The player can also step a bed's mode
when the level allows it. The goal is that every seed sits in its socket at once and no seed's rise brushes a thorn.
The player commits when the garden is right. Everything is an integer computed on the CPU only; the renderer later
draws the beds as rippling 3D membranes with glowing crest lines and the seeds riding the crests.

### Decisions recorded at specify (autonomous, owner delegation)

1. **Whole cells.** Walls and seeds stand on whole positions; a bed's length is a whole number of cells, at least 2.
   Fractional walls would need a finer grid and give the same puzzles at larger budgets; rejected.
2. **The pinned sine table.** S[k] for k = 0 … 47 is 0, 2, 4, 6, 8, 10, 11, 13, 14, 15, 15, 16, 16, 16, 15, 15, 14, 13,
   11, 10, 8, 6, 4, 2, 0, −2, −4, −6, −8, −10, −11, −13, −14, −15, −15, −16, −16, −16, −15, −15, −14, −13, −11, −10,
   −8, −6, −4, −2: entry k is entry (k − 12) mod 48 of `CyclicProfile.cosineTable(steps: 48, scale: 16)` (16 ·
   cos, rounded half even, of which no entry is a tie), pinned by the tests. The table, not a sine call, is the truth.
3. **The phase index.** The angle π · m · x / L is measured in 7.5° steps (24 per half turn), so q = 24 · m · x / L
   rounded half away from zero (`GridPoint.roundedQuotient`). Seeds at the same relative place in two beds of
   different length get the same height; a seed a few cells from a short bed's wall can sit at a crest that it misses
   in a long bed.
4. **A seed on a wall rests.** A wall is a boundary of both beds it separates; both membranes are fixed there, so a
   seed at a wall's position has height 0 whatever the beds' modes. A display that drew the seed from either
   neighbouring bed's crest would lie (counterexample 2).
5. **Walls do not wrap; modes do.** A wall dial steps over its sorted allowed positions and stops at either end (a
   step past the end is refused, `wallStop`); a mode dial steps over its sorted allowed modes as a ring (the last mode
   + 1 is the first). Walls never meet or cross: a level's allowed wall positions are separated by at least 2 cells
   (validated at load), so every setting has beds of length ≥ 2 and no step is ever refused for a collision.
6. **Socket windows are inclusive and may be negative.** A socket asks for a height in lo … hi with −64 ≤ lo ≤ hi ≤
   64. Most sockets are above the garden (positive windows); a window around 0 asks a seed to stay at rest and a
   negative window asks it to be pressed down by a trough.
7. **Swept thorns.** A seed's rise from rest to its final height h sweeps every height between 0 and h. A thorn on
   that seed (a band lo … hi) is brushed when the interval min(0, h) … max(0, h) meets the band, even when h itself is
   clear of it; the bounds are inclusive. Checking only the final height would miss it (counterexample 3). This is the
   source's "adaptive swept-segment collision" made exact: the rise is linear in height, so its swept interval is
   exact.
8. **The 7-tick hold.** The source asks that the solved state hold for 7 fixed ticks. The truth here is a static
   setting, so a solved setting holds for every tick by construction; the outcome is decided at commit (as in R03-G07,
   R03-G08 and R03-G09). The rippling membranes are presentation only (R03-G10-04 and later).
9. **Failure.** A commit that does not solve reports the first failure in a fixed order: for each seed in position
   order, a seed outside its socket (`seedOutsideSocket`, with the seed and its exact height); then the first brushed
   thorn in stored order (`thornSnagged`, with the swept interval). A level marked `certifiedImpossible` reports
   `impossible`. Over budget, dial steps are refused before they change anything.
10. **Settings bound.** A level has at most 1,000,000 settings (the product of the adjustable dials' list sizes),
    inside the shared `FairnessBudget.maxNodes`; larger levels are refused at load.

## Clarifications

### Session 2026-12-22

All five questions were answered autonomously with the recommended option (owner delegation); rendering, persistence,
catalog, camera and gesture questions belong to R03-G10-03 … 08 and are not decided here.

- Q: Is a seed standing on a wall reported differently from a seed that sits on a node inside a bed? → A: No. Both
  have height 0 and fail as `seedOutsideSocket` with height 0 when 0 is outside the socket; the readout tells them
  apart (a seed on a wall names the wall, a seed in a bed names the bed). Rejected: a separate failure `seedOnWall`
  (a 17th reason in the judgement order for a case whose height, and so whose verdict, is the same).
- Q: Does a wall dial wrap from its last allowed position to its first? → A: No, it stops; a step past either end is
  refused (`wallStop`, cue `stopWall`). A wall jumping across the garden is no physical boundary move. With wrapping,
  the fixture's shortest (4) and the repaired counterexample 1's (3) would be unchanged (checked by enumeration on
  2026-12-22), so no pinned count depends on this choice. Rejected: wrapping walls (as mode dials do).
- Q: What are the stable control ids and their order? → A: `bed<j>.mode` and `wall<i>.position`, in garden order
  from left to right: `bed0.mode`, `wall0.position`, `bed1.mode`, `wall1.position`, …, the last bed's mode. The same
  order is the product search's variable order and, later, the focus order. In this order a seed left of a decided
  wall has a decided bed and mode, so the prefix judgement of FR-R03G1001-007 prunes as early as possible. Rejected:
  all walls first, then all modes (no seed's height is known until every wall is decided), and a flat dial index
  (meaningless to VoiceOver and to replay logs).
- Q: Is a level with no adjustable dial valid? → A: Yes, at load: it has exactly one setting and its judgement is
  fixed; only `certifiedImpossible: true` is refused for it (`impossibleFlag`). Whether such a level ships (for example
  as a tutorial view) is the compiler's decision in R03-G10-03. Rejected: refusing it at load (the kernel would decide
  curriculum).
- Q: Are solutions counted by setting or by distinct seed heights? → A: By setting. Two settings that give every seed
  the same height are two solutions, so such a level is non-unique through the certificate's solution count and
  refused by R03-G10-03. Rejected: counting distinct heights (the player would see two wall and mode positions that
  both win while the level claims one).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned garden that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G10-03) writes a garden as small integer data. It loads into the
same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a level with a mode 7, an amplitude 0, two walls whose allowed positions come closer than 2 cells, seeds
   out of position order, a window with lo > hi, a thorn on a seed that does not exist or more than 1,000,000
   settings, **When** it is loaded, **Then** it is refused with the matching reason code and nothing is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player steps a wall one cell, steps a bed's mode, undoes, redoes, restarts or commits. Every input becomes one
normalized action; an illegal one is refused with a reason and a cue and leaves the state exactly as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G10-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** an adjustable mode at the last allowed value, **When** the player steps it +1, **Then** it is the first
   allowed value and one move is spent.
2. **Given** a wall at the last allowed position, **When** the player steps it +1, **Then** the action is refused
   (`wallStop`) with a stop cue and the fingerprint is unchanged.
3. **Given** a bed whose mode list has one entry, **When** the player steps it, **Then** the action is refused
   (`fixedDial`) with a lock cue.
4. **Given** a budget of 6 with 6 moves spent, **When** the player steps any dial, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when every seed's height lies in its socket and no seed's rise brushes a thorn. A seed near a
crest but one height step short, a seed on a wall beside a tall crest, or a seed that ends above a thorn after passing
through it, is never "close enough".

**Why this priority**: the product promise is that the glowing crests mean the real state.

**Independent Test**: judge at least 8 fixed gardens and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved.
2. **Given** a setting that puts a wall exactly on a seed beside a bed cresting at 56, **When** the player commits,
   **Then** the outcome names that seed with height 0 (counterexample 2).
3. **Given** a seed whose final height is clear of its thorn but whose rise passes through it, **When** the player
   commits, **Then** the outcome names the thorn and the swept interval (counterexample 3).

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit ends nothing silently: the player sees the reason, can undo, redo or restart, and the state after
undo is exactly the earlier one.

**Why this priority**: trust; the source requires pause, undo and retry always.

**Independent Test**: undo and restart restore the exact earlier fingerprints for a fixed set of at least 10 cases.

**Acceptance Scenarios**:

1. **Given** three accepted steps, **When** the player undoes three times, **Then** the fingerprint equals the
   start's and redo replays them.
2. **Given** a solved commit, **When** the player tries another step, **Then** it is refused (`levelEnded`).

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the shared validator certifies a level's shortest solution and
the shared product search proves uniqueness or impossibility.

**Why this priority**: R03-G10-02 and R03-G10-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 4 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-22)

Width 24; budget 6.

- Wall 0: allowed positions 6, 7, 8, 9, 10, start 8. Wall 1: allowed positions 14, 15, 16, 17, 18, start 16.
- Beds 0, 1, 2: modes allowed 1, 2, 3, start 1 each; amplitudes 3, 2 and 4 (fixed).
- Seeds (position: socket): 1: 40 … 44; 11: 20 … 24; 12: 28 … 32; 18: 50 … 54. No thorn.

At the start the seeds' heights are 18, 30, 32 and 44: the commit fails with `seedOutsideSocket(seed 0, height 18)`.
Of the 5 · 5 · 3 · 3 · 3 = 675 settings exactly one solves: walls at 9 and 17, bed modes 3, 1 and 2. Its garden
(positions 1 … 23) is 42, 42, 0, −42, −42, 0, 42, 42, 0 | 12, 22, 30, 32, 30, 22, 12, 0 | 52, 60, 24, −24, −60, −52
(position 9 and 17 are the walls): bed 0 (length 9) rings three half-waves, bed 1 (length 8) one and bed 2 (length 7)
two, and the seeds sit at 42, 22, 30 and 52. The fewest-move witness is wall 0 +1, wall 1 +1, bed 0 mode −1 (1 → 3 on
the ring), bed 2 mode +1: 4 moves, both kinds of dial. Over all 675 settings the heights stay within −40 … 64. The
tests pin the start and solution fingerprints and repeat the enumeration.

### Edge Cases

- A seed at a wall's position has height 0 whatever the neighbouring beds' modes (decision 4).
- Mode steps wrap on the sorted allowed list; wall steps stop at the list's ends (`wallStop`).
- A seed changes bed when a wall steps past it; its height is then computed in its new bed.
- A height exactly on a socket's edge (h = lo or h = hi) is inside the socket.
- A thorn band touching the swept interval at one end (hi = min(0, h) or lo = max(0, h)) is brushed: bounds are
  inclusive. A thorn band that contains 0 is brushed by every rise, including a seed that stays at rest.
- A seed in a bed whose mode puts it on a node (q a multiple of 24) has height 0 like a seed on a wall.
- Two different settings can give every seed the same heights (a seed's height depends only on its relative place
  in its bed and that bed's mode); the solution count is per setting, so such a level is non-unique when both solve,
  and R03-G10-03 refuses it.
- A level with no adjustable dial has exactly one setting; it may not carry `certifiedImpossible: true`.
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with cue
  `none`.
- A level whose every setting is refuted must carry `certifiedImpossible: true`; committing then reports `impossible`.
- With the budget spent, commit, undo, redo and restart still work; only dial steps are refused.
- Restart at the start setting with no moves spent is still accepted as one undoable step (it changes nothing but the
  history and clears redo); a commit repeated without a change returns the same judgement.
- A NaN or infinite value cannot occur: there is no floating-point value in the kernel; integer overflow is excluded by
  the limits (24 · m · x ≤ 24 · 6 · 96 = 13,824 and a height is at most 4 · 16 = 64 in magnitude).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1001-001**: A level MUST be versioned, integer-only data holding the width (8 … 96), the walls (1 … 4,
  each with a start position and allowed positions), the beds (walls + 1, each with a start mode and allowed modes ⊆
  1 … 6 and an amplitude 1 … 4), the seeds, the thorns, the budget (1 … 60) and the `certifiedImpossible` flag.
- **FR-R03G1001-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G1001-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g10.<code>` per case: `version`, `id`, `width`, `wallCount`, `wall`, `bedCount`, `mode`,
  `amplitude`, `seedCount`, `seedOrder`, `window`, `thornCount`, `thorn`, `budget`, `impossibleFlag` and `settings`
  (16 codes; data-model.md gives the rule of each).
- **FR-R03G1001-004**: A seed's height MUST be the exact integer of the formula in "Product meaning" with the pinned
  table of decision 2 and the phase index of decision 3; the table MUST be derived from
  `CyclicProfile.cosineTable(steps: 48, scale: 16)` and pinned by a test that compares all 48 entries; the table, the
  phase index and the sample MUST come from one shared, game-free `VisualCoreMath` piece (`IntervalModes`, decided at
  plan, research G1) with its own tests and API-baseline lines; a seed on a wall MUST have height 0.
- **FR-R03G1001-005**: Mode distances MUST come from `RingTurns` (each mode dial a ring over its allowed list); wall
  distances MUST be the index difference on the allowed list (no wrap); the id check MUST use `CurriculumText.isSlug`.
- **FR-R03G1001-006**: The readout MUST give every bed's boundaries, length and mode, every seed's bed (or the wall it
  stands on) and height, and every thorn's swept interval; the swept-interval test uses `CyclicProfile.meets` and is
  tested against an independent evaluation.
- **FR-R03G1001-007**: The win predicate MUST hold when every seed's height lies in its socket and no thorn is
  brushed. It depends only on the setting. A prefix form MUST judge a partial setting (the dials decided so far, in
  garden order): a seed whose place is fixed (every wall from the left edge up to the first wall at or right of it is
  decided, or all walls are) and whose bed's mode is decided has an exact height, and a seed outside its socket (or
  brushing a thorn) refutes the prefix, so the product search can prune; a seed whose place or mode is not yet fixed
  is never refuted by the prefix.
- **FR-R03G1001-008**: Actions MUST be normalized into `StandingWaveGardenAction` (wall step, mode step, undo, redo,
  restart, commit) with a stable control id (`wall<i>.position`, `bed<j>.mode`), a tick and a direction ±1; rejections
  MUST carry a reason and a cue and leave the state unchanged; the controls are ordered in garden order (`bed0.mode`,
  `wall0.position`, `bed1.mode`, …). A step is never refused for what the new garden misses or brushes; sockets and
  thorns are judged at commit only.
- **FR-R03G1001-009**: Play MUST provide undo and redo by snapshot (every wall's position, every bed's mode and the
  moves spent), an undoable restart to the level's start that resets the moves to 0, and a budget check before any
  dial step only; every accepted dial step and every restart clears the redo stack; a failed commit MUST leave play
  open, and a solved commit MUST end it.
- **FR-R03G1001-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g10-standing-wave-garden`, moves as
  the ±1 dial steps the dials allow (walls without wrap, modes on their rings), and the outcome of decision 9.
- **FR-R03G1001-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable boards of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G1001-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `width` | integer | 8 … 96 |
| `walls` | array | 1 … 4 of `{position, allowedPositions}`; allowed list sorted, distinct, containing the start; first allowed ≥ 2, last allowed ≤ width − 2; the last allowed position of wall i + 2 ≤ the first allowed position of wall i + 1 |
| `beds` | array | walls + 1 of `{mode, allowedModes, amplitude}`; allowed list sorted, distinct, within 1 … 6 and containing the start; amplitude 1 … 4 |
| `seeds` | array | 1 … 12 of `{position, lo, hi}`; positions 1 … width − 1 strictly increasing; −64 ≤ lo ≤ hi ≤ 64 |
| `thorns` | array | 0 … 12 of `{seed, lo, hi}`; seed an index into `seeds`; −64 ≤ lo ≤ hi ≤ 64; no two equal |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which is refuted; refused at load (`impossibleFlag`) when the level has no adjustable dial; the refutation itself is proven by the solver and compiler (R03-G10-02, 03) |

### Key Entities

- **Level**: the stored garden above.
- **Setting**: every wall's position and every bed's mode.
- **Readout**: the beds (boundaries, length, mode), every seed's bed or wall and height, and every thorn's swept
  interval.
- **Judgement**: solved, or the first failure (seed outside socket with height, brushed thorn with interval,
  impossible).
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G1001-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1001-002**: At least 16 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1001-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1001-004**: The readouts and judgements of at least 8 fixed gardens equal an independent evaluation in the
  test, and the 48 table entries equal their pinned values.
- **SC-R03G1001-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1001-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 and one solved setting on the
  certified fixture.
- **SC-R03G1001-007**: On counterexample 1, an exhaustive `ProductSearch` over its adjustable dials finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G1001-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same setting (dial steps commute while none is
  refused) with the same fingerprint or is rejected at its first stale tick or first refused step. The fingerprint
  of play covers the setting, the moves spent and the outcome but not the last tick, so the same accepted actions on
  different ticks give the same fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this
  order: level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0),
  unknown control, bad direction, fixed dial, wall stop, budget exhausted; undo and redo with an empty list are refused
  as nothing to undo or redo.
  - `shakeDial`: an unknown control (`unknownControl`: an id other than `wall<i>.position` or `bed<j>.mode` for an
    existing wall i or bed j) or a direction other than ±1 (`badDirection`);
  - `lockDial`: a dial with one allowed value (`fixedDial`);
  - `stopWall`: a wall step past either end of its allowed list (`wallStop`);
  - `flashBudget`: a step over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The garden, beds, walls, seeds, sockets and thorns are presented from
  R03-G10-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never mockups,
  and its rippling 3D membrane meshes, glowing resonant crest lines, Fourier curve meshes, interference heightfields
  and emissive colour are code-only procedural art (no image, model or generated asset).
- **Limits:** width 96, 4 walls and 5 beds (9 dials; the 1,000,000-setting bound limits how many are adjustable),
  12 seeds, 12 thorns, budget 60. One judgement evaluates at most 12 heights (one table look-up each), 12 window tests
  and 12 swept intervals; a height is at most 64 in magnitude. A level has at most 1,000,000 settings. The judgement
  digest is defined only for levels of at most 4,096 reachable boards.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-22; the tests repeat that check.

1. **One ringing mode cannot crest at both ends of the garden (impossibility certificate).** Width 12; one wall,
   allowed 4 … 8, start 6; bed 0 mode 1 (fixed), bed 1 modes 1, 2 (start 1); amplitudes 4 and 4; seeds at 2 and 10,
   both with socket 62 … 64 (a full crest). Bed 0 crests at position 2 only when it is 4 cells long, which leaves bed 1
   8 cells long with position 10 at its 6th cell, where neither mode crests; all 10 settings are refuted. A level that
   keeps this garden must carry `certifiedImpossible: true`. Making bed 0's mode adjustable (1, 2) makes it solvable,
   uniquely at wall 8 with bed 0 in mode 2 and bed 1 in mode 1, 3 moves away: a harmonic instead of a longer bed.
2. **A seed on a wall rests, however tall the crest beside it.** The certified fixture with walls at 9 and 18 and
   modes 3, 1 and 2: the first three seeds sit at 42, 20 and 28, and bed 2 (18 … 24) crests at 56 one cell from the
   fourth seed, which stands exactly on wall 1. The kernel reports `failed(.seedOutsideSocket(seed: 3, height: 0))`.
3. **A seed that rises through a thorn brushed it.** The certified fixture with one thorn on seed 1 (position 11),
   band 8 … 12. At the fixture's solution seed 1 ends at 22, clear of the band, but its rise sweeps 0 … 22. The kernel
   reports `failed(.thornSnagged(thorn: 0, low: 0, high: 22))`; with this thorn all 675 settings are refuted (seed 1's
   socket 20 … 24 can only be reached through the band).

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Standing Wave Garden rules. None
exists. It never adds a second trigonometry, rounding, ring arithmetic, puzzle contract, product search, canonical
encoding or fingerprint. It is also rejected if the plan finds that its levels can be expressed unchanged as levels of
an existing game; the differences that make that impossible are:

- **Harmonic Archipelago (R03-G04),** the closest in mathematics: string modes on bridges of a fixed 8, 16 or 32
  segments, tuned by mode and phase and judged against waypoint spheres over 7 ticks. Here the player moves the
  boundaries themselves: bed lengths change, seeds stay at fixed garden positions and can change bed, and the targets
  are height windows per seed with swept thorns, judged on a static setting.
- **Harmonic Bridges (R02-G12):** strings tuned until antinodes form walkable bridges, judged by graph reachability
  over a crossing window. Here there is no graph and no walk; each seed has its own height window.
- **Polar Waveglass (R03-G09):** angular lenses summed around one closed rim, judged by where crests are. Here the
  beds are open segments fixed at both ends, nothing is summed across beds, and the judgement is about heights at
  fixed positions, not crest positions.
- **Bessel Fountain (R03-G07):** radial drum modes per ring with a pump. Here the membranes are one-dimensional beds
  whose lengths are the dials.
- **Harmonic Helix and Ripple Clockwork (R03-G01, G02):** 3D spirals and gear-timed particles; here no path is timed.
- **Prism Symphony, Color Alchemy Spires, Gradient Locksmith and Phase Prism (R03-G03, G05, G06, G08):** hue relations
  or light packets; no hue or packet here.

`StandingWaveGardenCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target.
- The VisualCore API baseline (only `IntervalModes` lines added) and documented-API checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- The helper the plan lifts: `Packages/VisualCore/Sources/VisualCoreMath/IntervalModes.swift` and its tests in
  `Packages/VisualCore/Tests/VisualCoreMathTests/IntervalModesTests.swift`, with the API baseline lines in
  `docs/api/visualcore-public-api.txt`.
- `Packages/ExperiencesRound03/Package.swift`: targets `StandingWaveGardenCore` and `StandingWaveGardenCoreTests`
  added.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenField.swift`: the table, beds, heights, swept
  intervals, the judgement and its prefix form.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenPuzzle.swift`: the `PuzzleRules`
  conformance.
- Tests in `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/` (level, field, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: a round-three host job filter gains `StandingWaveGarden` if it filters by name.
- `README.md`, `Packages/VisualCore/README.md` (the `IntervalModes` row) and `docs/automatedtesting.md`: the new target
  and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G10 joins the nine
  round-three games there. It is linked into the app only from R03-G10-10 as a candidate and integrated at X-R03-G10.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Heights are readable as numbers and positions as cell counts; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they lifted or used, all committed and tested:
  Phase Prism (integrated at X-R03-G08; it used the `RingTurns` dials, the prefix-judgement pattern and the
  `PuzzleRules` conformance shape at R03-G08-01) and Polar Waveglass (R03-G09-01 … R03-G09-09 recorded, R03-G09-10
  converged on 2026-12-22; it lifted `CyclicProfile`, whose cosine table and range test this kernel uses, at
  R03-G09-01).
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 10688–11752: the design (sections 1–6, lines 10691–10763), the
    prompts (from line 10764), the level manifest (11505–11608), the acceptance scenarios (11609–11692) and the
    cross-model and fault matrix (11693–11745); assertion outline lines 28000–28029.
  - `docs/catalog/experience-catalog.json`: R03-G10 (golden seed `88a14c4016de`).
  - Auto-Creator.md section 9.1, the R03-G10 card.
