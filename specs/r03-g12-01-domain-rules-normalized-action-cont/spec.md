# Feature Specification: R03-G12-01 — Neon Mosaic Route: domain rules and normalized action contract

**Feature Branch**: `r03-g12-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-22

**Status**: Draft

**Ledger gate**: R03-G12-01 (migration ledger, game feature of experience R03-G12) · FR-R03G1201-###,
SC-R03G1201-###, T-R03G1201-###

**Input**: the archived R03-G12-01 `/speckit-specify` prompt (round3.md 5.12.7, line 12899), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Neon Mosaic Route ("Move translucent tiles so a color
wave traverses every square once").

Canonical overrides:

- **Packaging (ADR-0009).** Neon Mosaic Route is experience R03-G12 (`r03-g12.neon-mosaic-route`, premium) inside the
  one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/NeonMosaicRoute` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `NeonMosaicRouteCore` (the twelfth round-three core target) with its
    tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G12 and its gate X-R03-G12.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($2.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G12`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "spectral constraint grid config" index. The source caps solver depth per world (14, 18, … 50 moves)
  and the number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their
  solver are R03-G12-02 and R03-G12-03; this feature defines the state, actions and predicates those levels use.
- **Faster gates.** Started on 2026-12-22 while R03-G10-01 and R03-G11-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-22; the kernel builds on them (proposal) and re-implements none of them.
  - **The hue ring** (`Packages/VisualCore/Sources/VisualCoreMath/HueRing.swift`): `HueStep` (a hue in Z₁₂ with
    `adding(_:)`, `difference(to:)`, `distance(to:)`, `glyph` and `name`) and `HueGlyph` (the secondary glyph code: a
    shape and a mark count per hue, so no hue is told by colour alone). The wave's transfer h → h + δ is
    `HueStep.adding(δ)`.
  - **The board** (`VisualCoreMath/CellGrid.swift`): `CellGrid` (rows, columns, row-major cell indices, orthogonal
    `neighbours(of:)` in a fixed order) and `CellPair` (an unordered pair of cells, for a swap).
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G12-02 and R03-G12-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per movable square, its value a
    hue, is the source's "constraint propagation + backtracking": a finished search with solution count 1 is the
    uniqueness proof and one with count 0 the impossibility certificate. This feature only makes the judgement usable
    as a prefix test (FR-R03G1201-007); the solver is R03-G12-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest; `SnapshotHistory` for
    undo and redo.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`) and `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`).
  - **Lifts (decided at plan, research S1, S2).** A copy check of the eleven round-three cores and VisualCore found
    no multiset arrangement count and no connectivity test of a cell subset, so both go into `VisualCoreMath` with
    `///` docs, tests and API baseline lines: `TileArrangements.count(of:limit:)` (the multinomial, nil above a
    limit, used for the `arrangements` bound) and `CellGrid.isConnected(_:)` (one 4-connected region, used for the
    walls rule). The wave itself stays in the game (no second game follows a hue chain).

## Product meaning

A Neon Mosaic Route level is a **mosaic**: a small rectangular board of **squares** (2 … 6 rows and columns), some of
them **walls** (no square), every open square holding one translucent glass **tile** of a **hue** h in Z₁₂ (the twelve
steps of the colour wheel, each also drawn with its glyph). One open square is the **source**, and the level has one
**transfer** δ (1 … 11).

When the player commits, a **colour wave** starts on the source tile and runs one step at a time: from the current
square with hue h it moves to the orthogonal neighbour that has not been lit yet and whose tile has hue h + δ (mod 12).
The wave stops when no such neighbour exists. If **two or more** unlit neighbours carry the next hue, the wave
**forks**, and a fork is a failure: the route must be unique at every step (the source's "unique-neighbour exclusion").
The level is solved when the wave lights **every open square exactly once**.

The player rearranges the mosaic by **swapping two orthogonally adjacent tiles**. Some tiles are **pinned** (always
including the source tile) and never move. Every swap spends one move of the level's budget. Everything is an integer
computed on the CPU only; the renderer later lights the glass tiles in a cascading chain along the wave, joined by
spline light tubes.

### Decisions recorded at specify (autonomous, owner delegation)

1. **A deterministic wave.** The wave is a single chain decided by the tiles, never a search: at each step at most one
   neighbour may qualify. "Some route through every square exists" is not enough (counterexample 2).
2. **The transfer is one value per level.** δ is fixed by the level (1 … 11); the next hue is `HueStep.adding(δ)`.
   With δ coprime to 12 and at most 12 squares the hues along a full route are all different; repeated hues on larger
   boards or with other δ make forks possible, and the fork rule decides them.
3. **The move is an adjacent swap.** A move exchanges the tiles of two orthogonally adjacent open squares, neither of
   them pinned. The source's "move translucent tiles" is taken as this swap; a slide into an empty square is not part of
   this game (every open square always holds a tile).
4. **Swaps of equal hues are refused.** Swapping two tiles of the same hue would change nothing but spend a move, so it
   is refused (`sameHue`) and leaves the state unchanged.
5. **The wave never revisits.** A neighbour already lit is never a candidate, even if its hue matches
   (counterexample 3).
6. **Failure.** A commit that does not solve reports the first failure along the wave: `forked` with the square where
   the wave forked and the qualifying neighbours in `CellGrid` order (east, south, west, north), or `stalled` with the
   square where it stopped and the number of squares lit. A level marked `certifiedImpossible` reports `impossible`.
   Over budget, swaps are refused before they change anything.
7. **The 8-tick hold.** The source asks that the solved state hold for 8 fixed ticks. The truth here is a static
   arrangement, so a solved arrangement holds for every tick by construction; the outcome is decided at commit (as in
   R03-G07 … R03-G11). The cascading light is presentation only (R03-G12-04 and later).
8. **Solutions are counted per arrangement.** An arrangement is the hue on every open square. Two arrangements that
   differ only by swapping two equal-hue tiles are the same arrangement. A level is unique when exactly one
   arrangement reachable from the start solves.
9. **Bounds.** A level has at most 1,000,000 distinct arrangements of its movable tiles (the multinomial count of their
   hues), inside the shared `FairnessBudget.maxNodes`; larger levels are refused at load.

## Clarifications

### Session 2026-12-22

Five questions, each resolved autonomously under the owner's standing delegation with the recommended option and
checked against committed code or an enumeration of every reachable arrangement (the independent model of the specify
step).

- Q: When two unlit neighbours carry the next hue, does the wave fail (fork) or take the first neighbour in grid
  order? → A: It fails with `forked` (decision 1). Rejected alternative: take the first neighbour in `CellGrid` order
  (east, south, west, north). That turns the source's "unique-neighbour exclusion" into a hidden tie-break the player
  cannot see on the board: counterexample 2 would then solve in 1 of its 10 arrangements instead of 0. The fixture has
  no repeated hue, so it keeps 720 arrangements and one solution either way.
- Q: Is a swap of two tiles of the same hue refused, or accepted as a wasted move? → A: Refused (`sameHue`, cue
  `dimTile`; decision 4). Rejected alternative: accept it and spend a move. It changes no arrangement, so the reachable
  set, the shortest witness and the solution count are the same either way; accepting it would only let a player spend
  the budget for nothing and give `PuzzleRules.moves` moves that return the same state.
- Q: Must the wave start on the level's source square, or may it start on any square? → A: On the source (decisions 1
  and 6). Rejected alternative: any start. The source is the lit tile the player is shown first, and a fixed start
  keeps the judgement a single walk; on the fixture any start also gives exactly 1 solving arrangement, so the fixed
  start loses nothing and keeps counterexample 1 meaningful (its source is on the wrong colour class).
- Q: May a swap reach a diagonal neighbour or cross a wall? → A: No: only the orthogonal neighbours of `CellGrid`,
  never a wall square (decision 3; `notAdjacent` or `unknownSquare`). Rejected alternative: diagonal swaps. They would
  make "adjacent" mean one thing for moves and another for the wave; on the fixture they change no count (720
  reachable, shortest 4, one solution) but enlarge every level's move list for no gain.
- Q: Is a level solved when the wave lights every open square, or when it reaches a target square? → A: When it lights
  every open square exactly once (the pitch's "traverses every square once"). Rejected alternative: reaching a target
  square (for example r2c2). On the fixture 3 arrangements reach r2c2 but only 1 lights all nine squares, so the
  target rule would make the certified fixture non-unique.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned mosaic that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G12-03) writes a mosaic as small integer data. It loads into
the same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a level with 7 rows, a wall on the source, a transfer 0 or 12, a hue 12, a pinned list without the
   source, disconnected open squares, budget 0, or more than 1,000,000 arrangements, **When** it is loaded, **Then**
   it is refused with the matching reason code and nothing is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player swaps two tiles, undoes, redoes, restarts or commits. Every input becomes one normalized action; an illegal
one is refused with a reason and a cue and leaves the state exactly as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G12-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** two adjacent movable tiles of different hues, **When** the player swaps them, **Then** their hues are
   exchanged and one move is spent; the same swap named in the other order is the same action.
2. **Given** a pinned tile, **When** the player swaps it with a neighbour, **Then** the action is refused
   (`pinnedTile`) with a lock cue and the fingerprint is unchanged.
3. **Given** two squares that are not orthogonal neighbours (diagonal, distant or across a wall), **When** the player
   swaps them, **Then** the action is refused (`notAdjacent`) with a shake cue.
4. **Given** a budget of 6 with 6 moves spent, **When** the player swaps any tiles, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when the wave lights every open square exactly once without forking. A wave that lights all
but one square, or that could go two ways, is never "close enough".

**Why this priority**: the product promise is that the lit chain means the real state.

**Independent Test**: judge at least 8 fixed mosaics and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved and
   the wave's route is the nine squares in the fixture's order.
2. **Given** a mosaic where the source has two neighbours of the next hue, **When** the player commits, **Then** the
   outcome is `forked` at the source with both squares (counterexample 2).
3. **Given** a wave whose next hue sits only on an already lit square, **When** the player commits, **Then** the
   outcome is `stalled` there (counterexample 3).

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit ends nothing silently: the player sees the reason, can undo, redo or restart, and the state after undo
is exactly the earlier one.

**Why this priority**: trust; the source requires pause, undo and retry always.

**Independent Test**: undo and restart restore the exact earlier fingerprints for a fixed set of at least 10 cases.

**Acceptance Scenarios**:

1. **Given** three accepted swaps, **When** the player undoes three times, **Then** the fingerprint equals the
   start's and redo replays them.
2. **Given** a solved commit, **When** the player tries another swap, **Then** it is refused (`levelEnded`).

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the shared validator certifies a level's shortest solution and
the shared product search proves uniqueness or impossibility.

**Why this priority**: R03-G12-02 and R03-G12-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 4 and one
   solved arrangement.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-22)

`r03-g12-fx-small`: 3 × 3 board, no walls, transfer δ = 5, source r0c0 (square 0), budget 8. Squares are numbered
row-major 0 … 8 and named `r<row>c<column>`. Pinned: squares 0, 1 and 4 (r0c0, r0c1, r1c1). Start hues, row by row:

    0  5  3
    1  8  4
   10  6 11

The nine hues are 0, 5, 10, 3, 8, 1, 6, 11, 4: the route 0 + 5k (mod 12) for k = 0 … 8, all different. At the start
the wave lights r0c0 (0) and r0c1 (5), then finds no unlit neighbour of hue 10 and stops: `stalled(at: 1, covered:
2)`. The six movable tiles give 6! = 720 arrangements, all reachable by swaps, and exactly one solves:

    0  5 10
    1  8  3
    6 11  4

Its wave runs r0c0, r0c1, r0c2, r1c2, r1c1, r1c0, r2c0, r2c1, r2c2 (a snake). The fewest-move witness is 4 swaps,
and it is the only shortest one: r2c0–r2c1, r2c1–r2c2, r1c2–r2c2, r0c2–r1c2. The farthest arrangement is 15 swaps
from the start. Over the 720 arrangements the outcomes are: solved 1; stalled with 2 squares lit 600, 3 lit 96,
5 lit 12, 6 lit 6, 7 lit 4 and 8 lit 1; no fork (all hues differ). The tests pin the start and solution
fingerprints and repeat the enumeration.

### Edge Cases

- A swap named as (a, b) or (b, a) is the same action; the kernel stores the pair with the lower square first.
- A swap of two equal hues is refused (`sameHue`); a swap with a wall square, a square outside the board or the same
  square twice is `unknownSquare` or `notAdjacent` as the plan's check order says.
- A wave that lights every square in its last step but would also fork earlier is reported at the fork: the fork comes
  first along the wave.
- A wave whose only matching neighbour is already lit stops (decision 5).
- A level with one open square more than the hues allow along one route (more than 12 squares with δ coprime to 12)
  repeats hues; forks are then possible and decided by the fork rule.
- A level with no movable pair of different hues has exactly one arrangement; it may not carry
  `certifiedImpossible: true`.
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with
  cue `none`.
- A level whose every reachable arrangement fails must carry `certifiedImpossible: true`; committing then reports
  `impossible`.
- With the budget spent, commit, undo, redo and restart still work; only swaps are refused.
- Restart at the start arrangement with no moves spent is still accepted as one undoable step (it changes nothing but
  the history and clears redo); a commit repeated without a change returns the same judgement.
- No floating-point value exists in the kernel; integer overflow is excluded by the limits (36 squares, hues 0 … 11).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1201-001**: A level MUST be versioned, integer-only data holding the board size (2 … 6 rows and columns),
  the walls, the transfer δ (1 … 11), the source square, one hue 0 … 11 per open square, the pinned squares (including
  the source), the budget (1 … 60) and the `certifiedImpossible` flag; the open squares MUST be at least 2 and
  orthogonally connected.
- **FR-R03G1201-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G1201-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g12.<code>` per case: `version`, `id`, `size`, `wall`, `delta`, `source`, `hue`, `pinned`,
  `budget`, `impossibleFlag` and `arrangements` (11 codes; the plan's data model gives the rule of each).
- **FR-R03G1201-004**: The board and its neighbours MUST come from the shared `CellGrid` (row-major squares, its
  neighbour order) and every hue step from the shared `HueStep`; no second grid or hue arithmetic is written.
- **FR-R03G1201-005**: The wave MUST follow decisions 1, 2 and 5 exactly: from the source, step to the unique unlit
  orthogonal neighbour of hue h + δ (mod 12); stop when there is none; fork when there are two or more. The id check
  MUST use `CurriculumText.isSlug`.
- **FR-R03G1201-006**: The readout MUST give every square's hue, glyph and whether it is a wall, pinned or the source;
  the wave's route (squares in order); and, where the wave ended, the qualifying neighbours (none, or the fork's
  squares). It MUST equal an independent evaluation written in the tests.
- **FR-R03G1201-007**: The win predicate MUST hold exactly when the wave lights every open square once without a fork;
  it depends only on the arrangement. A prefix form MUST judge a partial arrangement given as the hues of the movable
  squares decided so far (in row-major order): constraint 0 refutes a prefix that uses a hue more often than the level's
  movable tiles hold it; constraint 1 refutes a prefix whose wave, followed from the source while every unlit neighbour
  of the current square is decided (pinned or in the prefix), forks or stops before lighting every square; at the first
  current square with an undecided unlit neighbour it refutes nothing. A prefix that could still be completed into a
  solution is never refuted.
- **FR-R03G1201-008**: Actions MUST be normalized into `NeonMosaicRouteAction` (swap, undo, redo, restart, commit)
  with stable square ids (`r<row>c<column>`, canonical: no sign, no leading zero) and a tick; rejections MUST carry a
  reason and a cue and leave the state unchanged. A swap is never refused for what the new wave does; the wave is
  judged at commit only.
- **FR-R03G1201-009**: Play MUST provide undo and redo by snapshot (every square's hue and the moves spent), an
  undoable restart to the level's start that resets the moves to 0, and a budget check before any swap only; every
  accepted swap and every restart clears the redo stack; a failed commit MUST leave play open, and a solved commit
  MUST end it.
- **FR-R03G1201-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g12-neon-mosaic-route`, moves as
  the swaps the level allows (adjacent, unpinned, different hues) in a fixed order, and the outcome of decision 6.
- **FR-R03G1201-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable arrangements of `ReachableDigest`) MUST be pinned on the
  host and both simulator runtimes.
- **FR-R03G1201-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `rows`, `columns` | integer | 2 … 6 each |
| `walls` | array | sorted, distinct squares of the board; the open squares are at least 2 and connected |
| `delta` | integer | 1 … 11 |
| `source` | integer | an open square |
| `hues` | array | one hue 0 … 11 per open square, in row-major order of the open squares |
| `pinned` | array | sorted, distinct open squares, containing the source |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every reachable arrangement of which fails (see below) |

The number of distinct arrangements of the movable tiles (the multinomial count of their hues) is at most 1,000,000
(`arrangements`). `certifiedImpossible` is refused at load (`impossibleFlag`) when no swap is possible; the
refutation itself is proven by the solver and compiler (R03-G12-02, 03).

### Key Entities

- **Level**: the stored mosaic above.
- **Arrangement**: the hue on every open square.
- **Readout**: each square's hue, glyph, role (wall, pinned, source), the wave's route and its ending.
- **Judgement**: solved, or the first failure (forked with square and candidates, stalled with square and count,
  impossible).
- **Play**: the arrangement, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G1201-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1201-002**: At least 11 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1201-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1201-004**: The readouts and judgements of at least 8 fixed mosaics equal an independent evaluation in the
  test, including a fork, a stall on a lit square and a full route.
- **SC-R03G1201-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1201-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 and one solved arrangement on the
  certified fixture.
- **SC-R03G1201-007**: On counterexample 1, an exhaustive `ProductSearch` over its movable squares finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G1201-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same arrangement with the same fingerprint or is
  rejected at its first stale tick or first refused swap. The fingerprint of play covers the arrangement, the moves
  spent and the outcome but not the last tick, so the same accepted actions on different ticks give the same
  fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  square, not adjacent, pinned tile, same hue, budget exhausted; undo and redo with an empty list are refused as
  nothing to undo or redo.
  - `shakeTile`: an unknown square (`unknownSquare`: an id that is not a canonical `r<row>c<column>` of an open
    square) or a pair that is not orthogonally adjacent (`notAdjacent`, including the same square twice);
  - `lockTile`: a pinned tile in the pair (`pinnedTile`);
  - `dimTile`: two tiles of the same hue (`sameHue`);
  - `flashBudget`: a swap over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The glass tiles, the wave and the light tubes are presented from R03-G12-04
  on; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never mockups, and its
  procedural glass polygons, GLSL hue transforms, spline light tubes and glow are code-only procedural art (no image,
  model or generated asset). Every hue is also shown by its `HueGlyph`, so colour is never required.
- **Limits:** 6 × 6 board (36 squares), 11 transfers, budget 60, 1,000,000 arrangements. One judgement walks at most
  36 steps of at most 4 neighbour tests. The judgement digest is defined only for levels of at most 4,096 reachable
  arrangements.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every reachable arrangement on 2026-12-22; the tests repeat
that check.

1. **A source of the wrong colour class (impossibility certificate).** `r03-g12-cx-parity`: the fixture's board and
   tiles, but the source is r0c1 (square 1) with hue 0, pinned r0c1 and r1c1; start hues 5 0 10 / 3 8 1 / 6 11 4. A
   route through all nine squares of a 3 × 3 board alternates between the five "corner and centre" squares and the four
   "edge" squares, so it must start on a corner or the centre; from an edge square no route exists whatever the hues.
   All 5,040 reachable arrangements fail (3,600 of them stall at once with 1 square lit), and no arrangement of the
   nine hues with this source solves at all. A level that keeps this source must carry `certifiedImpossible: true`.
2. **A route exists, but the wave forks.** `r03-g12-cx-fork`: 2 × 3 board, δ = 6, source r0c0 pinned, hues 0 6 0
   / 6 0 6. The route r0c0, r0c1, r0c2, r1c2, r1c1, r1c0 has exactly the hues 0, 6, 0, 6, 0, 6 the wave needs, yet at
   the source both r0c1 and r1c0 carry hue 6: the kernel reports `forked(at: 0, squares: [1, 3])` (play:
   `failedCommit`). None of the 10 arrangements solves (3 fork, 7 stall); a test that only asked "does some route exist"
   would call the start solved.
3. **The wave never returns.** `r03-g12-cx-revisit`: 2 × 2 board, δ = 4, source r0c0 pinned, hues 0 4 / 5 8. The wave
   lights r0c0 (0), r0c1 (4) and r1c1 (8); the next hue, 0, is only on the source, already lit, and r1c0 (5) does not
   match. The kernel reports `stalled(at: 3, covered: 3)` (play: `failedCommit`). None of the 6 arrangements solves.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Neon Mosaic Route rules. None
exists. It never adds a second hue ring, grid, puzzle contract, product search, canonical encoding or fingerprint. It
is also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the
differences that make that impossible are:

- **Prism Symphony (R03-G03):** three hue waveforms combined into a target chord; the state is which hues sound, not
  where tiles sit, and there is no route.
- **Color Alchemy Spires (R03-G05):** stacked towers transform an incoming beam's hue along a fixed path to a target
  spectrum; the path is given and the towers change the hue. Here the hue transfer is fixed and the player changes
  where the tiles sit, so the path itself is what is built.
- **Gradient Locksmith (R03-G06):** rotating hue wheels on a lock until hues align at fixed contact points; no route
  and no board.
- **Phase Prism (R03-G08):** light packets through quarter-turn couplers with exact amplitudes; no hue ring.
- **Round two (Hue Compass R02-G04, Colorfall Canyons R02-G05):** a hidden hue target found by compass probes, and
  dye fractions routed by carved sluices; neither has tiles, swaps or a unique route.
- **Route games of other families (Harmonic Helix, Sinewave Sculptor):** curves through ordered targets; here the route
  is a chain of board squares decided by tile hues, and every square must be visited once.

`NeonMosaicRouteCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `NeonMosaicRoute`).
- The VisualCore API baseline (only the `TileArrangements` and `CellGrid.isConnected` lines added) and documented-API
  checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `NeonMosaicRouteCore` and `NeonMosaicRouteCoreTests` added.
- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteLevel.swift`: the level, its encoding, validation
  and errors.
- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteWave.swift`: arrangements, the wave, the readout,
  the judgement and its prefix form.
- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRoutePlay.swift`: actions, rejections, play, undo, redo
  and restart.
- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRoutePuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/` (level, wave, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `Packages/VisualCore/Sources/VisualCoreMath/TileArrangements.swift` and `CellGrid+Region.swift`, their tests
  (`TileArrangementsTests`, `CellGridRegionTests`) and their API baseline lines in `docs/api/visualcore-public-api.txt`.
- `.github/workflows/ci.yml`: round-three host group c gains `NeonMosaicRoute`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G12 joins the eleven
  round-three games there. It is linked into the app only from R03-G12-10 as a candidate and integrated at X-R03-G12.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Hues are readable as names and glyphs and squares as row and column numbers; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used or lifted, all committed and tested:
  Standing Wave Garden (R03-G10-01, its core committed with 65 host tests passing; its record waits on the simulator
  checks) and Sinewave Sculptor (R03-G11-01, its core and the lifted `GridBox2` and `CyclicOrder` committed with 65 +
  15 host tests passing; its record waits on the simulator checks), whose play, rejection, prefix and pinning shapes
  this kernel follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 12818–13882: the design (sections 1–6, lines 12818–12897), the
    prompts (from line 12898), the level manifest (13635–13738), the acceptance scenarios (13739–13822) and the
    cross-model and fault matrix (13823–13875); assertion outline lines 28060–28088.
  - `docs/catalog/experience-catalog.json`: R03-G12 (golden seed `835a4d9dbe83`).
  - Auto-Creator.md section 9.1, the R03-G12 card.
