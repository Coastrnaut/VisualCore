# Feature Specification: R03-G18-01 — Wavefront Weaver: domain rules and normalized action contract

**Feature Branch**: `r03-g18-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G18-01 (migration ledger, game feature of experience R03-G18) · FR-R03G1801-###,
SC-R03G1801-###, T-R03G1801-###

**Input**: the archived R03-G18-01 `/speckit-specify` prompt (round3.md 5.18.7, line 19289), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Wavefront Weaver ("Place wave sources so peak
interference draws a target contour").

Canonical overrides:

- **Packaging (ADR-0009).** Wavefront Weaver is experience R03-G18 (`r03-g18.wavefront-weaver`, premium) inside the
  one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/WavefrontWeaver` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `WavefrontWeaverCore` (the eighteenth round-three core target) with
    its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G18 and its gate X-R03-G18.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($2.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G18`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed. The source caps solver depth per world (14, 18, … 50 moves) and the number of distinct controls per world
  (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are R03-G18-02 and R03-G18-03; this
  feature defines the state, actions and predicates those levels use.
- **The source's generic predicate is replaced by the pitch's own verb.** The archived win predicate reads "a sampled
  curve must visit target waypoints in order while avoiding forbidden volumes … held for 8 fixed ticks". Taken
  literally it is the predicate of four round-three games (integrated: Harmonic Helix's spirals through rings and
  around capsules, Ripple Clockwork's gear path through timed nodes, Harmonic Archipelago's bridges through stepping
  stones; core committed: Sinewave Sculptor's loop through ordered windows), so a fifth copy would fail the duplicate
  rule of section 5.18.1 ("Reject it if the input and goals could be reused unchanged by reskinning another
  application"). The pitch says instead: "Place wave sources so peak interference draws a target contour", and the
  catalog entry's win predicate reads "place emitters so returning wavefronts reveal an ordered signal pattern".
  Here the target contour is a set of target cells that must all be peak-interference nodes, the forbidden volumes are
  forbidden cells that must not be nodes, and the control is the sources' placement and phase (decisions 1 … 6).
  The "8 fixed ticks" hold has no meaning for a static field and is not used; the failure predicate's "budget overrun,
  impossible state certificate, invalid component collisions" maps to the step budget, `certifiedImpossible` and the
  refusal to move a source into a rock, another source or out of the lattice.
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G17-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **Lattice points, steps and distance** (`Packages/VisualCore/Sources/VisualCoreMath/`): `GridPoint` (x, y, z),
    `GridPoint.manhattanDistance(to:)` (|Δx| + |Δy| + |Δz|, nil on overflow, lifted at R03-G15-01),
    `GridPoint.stepped(along:)` and `GridPoint.isInside(size:)` with `LatticeAxis` (the six axis directions, lifted at
    R03-G17-01): a source's move is one `stepped(along:)` and the lattice test `isInside(size:)`.
  - **The cosine table and the weighted sum** (`VisualCoreMath/CyclicProfile.swift`,
    `CyclicProfile+WeightedSum.swift`): `CyclicProfile.cosineTable(steps: 12, scale: 8)` is the pinned table
    [8, 7, 4, 0, −4, −7, −8, −7, −4, 0, 4, 7] (entry 0 equals the scale, every other entry is smaller), and
    `CyclicProfile.weightedSum(table:weights:indices:)` gives a cell's intensity Σ table[iₛ mod 12] at arbitrary
    indices: the source's u = Σ Aᵢ sin(ωᵢ t + φᵢ) sampled at the reference tick, with every amplitude 1, the wave
    number quantized to whole twelfths of a turn per cell and every phase to twelfths of a turn.
  - **Dial steps** (`VisualCoreMath/RingTurns.swift`, `VisualCoreMath/DialTurn.swift`): `RingTurns.stepped` for one
    wrapping turn of a phase dial on the 12-step ring and the shared `DialTurn` (one ±1 step of an indexed dial).
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G18-02 and R03-G18-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`; the kernel's constraint form (decision 7)
    feeds them, and the source's "bounded integer-frequency enumeration" is that bounded search over placements and
    phases.
  - **Encoding, hashing and history:** `CanonicalJSON` (sorted keys, LF, integers only) and its `fingerprint`,
    `StableHash` (SHA-256), `ReachableDigest` (a breadth-first digest of reachable states), `SnapshotHistory` (undo and
    redo), `CurriculumText.isSlug` (ids) and `ReasonCodedError` (typed errors with a stable reason code).
  - **One lift (decided at plan, research S1).** The coherence test (decision 3) is this game's own rule. The plan's
    copy check of the seventeen round-three cores found one helper a second game would copy: the overflow-checked
    travel index k · d + o, private in Interference Orchard. It is lifted as
    `CyclicProfile.travelIndex(waveNumber:distance:offset:)` before the kernel uses it (proposal).

## Product meaning

Wavefront Weaver is a quiet three-dimensional puzzle about where waves agree. A small lattice of glass cells (at most
4 × 4 × 4) holds 1 … 4 wave sources, a few opaque rocks, a target contour of marked cells and some forbidden cells.
Every source sends out spherical shells of the same wavelength; each source has a phase dial. Where the crests of
every source arrive together, the cell is a **bright node** (peak interference); everywhere else the waves partly
cancel. The player slides sources one cell at a time through the lattice and turns their phase dials until the
bright nodes cover the whole target contour and avoid every forbidden cell.

The decisions below fix the rules; the clarify step may revisit any of them.

### Decisions recorded at specify (autonomous, owner delegation)

1. **One wavelength per level.** λ is one of 2, 3, 4, 6 or 12 cells; a wave advances 12 / λ twelfths of a turn per
   cell of travel. All sources share λ, so a level's difficulty lies in placement and phase, not in mixing
   frequencies (the source's "quantize ω_i ratios" with every ratio 1).
2. **Distance is taxicab.** A wave travels from its source to a cell along the lattice; its travel is the Manhattan
   distance d = |Δx| + |Δy| + |Δz| (the shared `manhattanDistance`), so every arrival phase is an exact integer.
3. **A node is exact coherence at the reference tick.** Source s with phase φₛ (twelfths, 0 … 11) arrives at cell c
   with index iₛ(c) = ((12 / λ) · dₛ(c) + φₛ) mod 12. The cell's intensity is I(c) = Σₛ table[iₛ(c)] on the pinned
   cosine table (scale 8). The cell is a bright node exactly when every iₛ(c) is 0, which is exactly when
   I(c) = 8 · (number of sources): no threshold, no tolerance. Equal arrivals at another index are not a node.
   A cell may be a node while a source sits on it.
4. **The contour and the forbidden cells.** The level lists 1 … 8 target cells and 0 … 8 forbidden cells (disjoint,
   never a rock). The orchard of nodes is **woven** (solved) when every target cell is a node and no forbidden cell
   is; otherwise it is **unwoven**, listing the target cells that are not nodes and the forbidden cells that are.
5. **Placement is the control.** A movable source moves one cell along one of the six axes into a cell inside the
   lattice that holds no rock and no other source; an anchored source never moves. A tunable source's phase dial
   turns ±1 and wraps (11 + 1 = 0); a locked dial never turns. Targets and forbidden cells do not block movement.
6. **A step budget.** Each move or turn costs one step of the level's budget (1 … 60); undo refunds it. The judgement
   is recomputed after every action; a commit asks for it explicitly, as in the earlier kernels, and a level whose
   contour can never be woven carries `certifiedImpossible`, so a commit reports `impossible`.
7. **A prefix-sound constraint form.** For the shared product search, the variables are, per source in index order,
   its position (if movable; the index of a lattice cell in x-fastest order) and then its phase (if tunable; 0 … 11).
   A source is decided once its variables are. Constraint 0: a decided source on a rock, outside the lattice or on
   the cell of another decided source. Constraint 1: a target cell that some decided source reaches out of phase
   (it can never become a node). Constraint 2: a forbidden cell that every source, all decided, reaches in phase.
   On a full assignment the first violated constraint is nil exactly when the placement is legal and the contour is
   woven. The search covers legal placements, which may include placements no sequence of moves reaches; the
   puzzle's breadth-first search covers reachable states only.

## Clarifications

### Session 2026-12-23

Five questions, each resolved autonomously with the recommended option under the owner's standing delegation; the
counts were checked by the independent enumeration of every reachable state.

- Q: Is a cell a node only when every source arrives at index 0, or whenever all sources arrive at the same index?
  → A: Only at index 0 (decision 3). The bright nodes are the peaks of the field at the reference tick that the
  renderer freezes; equal arrivals at another index peak at another instant. Rejected "equal arrivals": with one
  source every cell would be a node, the fixture would have 10 woven states instead of 1, and counterexamples 1 and 3
  would be woven at their starts (36 of 36 and 12 of 12 states).
- Q: Can the cell a source stands on be a node? → A: Yes; the source's own arrival there has distance 0 and index φ
  (Edge Cases). Rejected "never a node under a source": the fixture's only solution has source 1 on target 0, so the
  fixture would have no solution, and the rule would add a second notion of blocking that the readout must explain.
- Q: Do target and forbidden cells block a source's move? → A: No; only rocks, other sources and the lattice edge
  block (decision 5). Rejected "marked cells block": the fixture's reachable states fall from 3,264 to 1,872 and its
  solution becomes unreachable, and a target could never carry a source.
- Q: Does the source's hold of "8 fixed ticks" apply? → A: No. The field is a pure function of the placement and
  phases; it does not change between actions, so a held judgement equals the instant judgement. The commit asks for
  it once (decision 6). Rejected "hold 8 ticks": it adds a timer with no observable effect.
- Q: Is travel distance taxicab or rounded Euclidean? → A: Taxicab, the shared `manhattanDistance` (decision 2): it
  is exact in integers, the lattice's steps are axis moves, and its parity rule makes counterexample 1 provable.
  Rejected rounded Euclidean: it needs a rounding rule on square roots, and the fixture would have 2 woven states at
  7 steps instead of 1 at 4 (not unique).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned lattice that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G18-03) writes a level as integer-only data: the lattice size,
the wavelength, the sources with their start cells and phases and which are anchored or locked, the rocks, the target
contour, the forbidden cells and the budget. The kernel loads it, refuses anything invalid with a precise reason
code, and encodes it back to exactly the same bytes on every platform.

**Why this priority**: Every later feature (solver, compiler, renderer, catalog) consumes this data; an inexact level
breaks all of them.

**Independent Test**: Load 10 fixed levels, encode them, compare bytes and fingerprints with pinned values; feed
invalid levels and compare reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a lattice side 0 or 5 (so [4, 4, 5] is refused), a lattice of one cell ([1, 1, 1]), a wavelength 5, no
   source or five, a source phase 12, two sources on one cell, a source on a rock, an anchor or lock index out of range
   or repeated, no target or nine, a target on a rock, a cell both target and forbidden, nine forbidden cells, seventeen
   rocks, a cell outside the lattice, a budget 0 or 61, or a start that already weaves the contour, **When** it is
   loaded, **Then** it is refused with the matching reason code and nothing is half-built.

---

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

The player drags a source or turns its phase ring. Whatever the gesture, the kernel receives a normalized action: move
source `s<k>` along an axis, turn source `s<k>`'s phase by +1 or −1, undo, redo, restart or commit, each with a tick.
An illegal action returns a typed rejection with a reason and a visual cue and leaves the state exactly as it was.

**Why this priority**: Sanitization is the feature contract; the renderer and the interface tests rely on it.

**Independent Test**: Replay a fixed script of actions; compare the state and the rejection after each with
expected values.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** source 1 is moved +y, **Then** it stands at (2, 1, 0) and one step is
   spent; moving it −y brings it back with a second step spent.
2. **Given** the certified fixture, **When** source 1 is moved −y (out of the lattice), source 0 is moved +y (into the
   rock at (0, 1, 1)), source 0's locked phase is turned, an unknown source `s2` is named, or a direction other than
   an axis or ±1 is given, **Then** each is refused with its reason (`blockedCell`, `blockedCell`, `lockedPhase`,
   `unknownSource`, `badDirection`) and cue, and the state is unchanged.
3. **Given** a budget of 10 already spent, **When** the player moves or turns, **Then** it is refused as
   `budgetExhausted` while undo still works.

---

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

After every action the kernel computes every cell's arrival indices and intensity and the judgement: woven, or
unwoven with the target cells that are not nodes and the forbidden cells that are. The renderer only portrays this
readout.

**Why this priority**: "No renderer-owned truth" is the feature contract.

**Independent Test**: Compare the readout and judgement of fixed states with an independent evaluation written in the
test (its own distance, its own modulo and its own cosine values).

**Acceptance Scenarios**:

1. **Given** the fixture's start, **When** it is judged, **Then** no cell of the lattice is a node and the judgement
   is `unwoven(missing: [0, 1, 2], burning: [])`.
2. **Given** the fixture's solution (source 0 at (0, 0, 1) phase 4, source 1 at (2, 2, 0) phase 0), **When** it is
   judged, **Then** it is woven, and the forbidden cell (2, 1, 1) is not a node (source 0 arrives there at index 4).
3. **Given** counterexample 2's start, **When** it is judged, **Then** the target's intensity is 15 of 16 and it is
   not a node.

---

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A commit on an unwoven state reports the failed judgement and leaves play open; a commit on a woven state ends the
level as solved; a commit on a `certifiedImpossible` level reports impossible. Undo, redo and restart restore exact
earlier states.

**Why this priority**: Failure never silently corrupts a save; pause, undo and retry are always supported.

**Independent Test**: Fixed sequences of actions, undo, redo and restart compared by fingerprint.

**Acceptance Scenarios**:

1. **Given** any state, **When** the player undoes every action, **Then** the fingerprint equals the start's.
2. **Given** a woven state after the 4-step witness, **When** the player commits, **Then** the level is solved and
   every later action is refused as `levelEnded`.

---

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared `PuzzleRules`, so `PuzzleValidator` can certify a level with a witness, and its
constraint form lets `ProductSearch` and `RefutationChecker` prove a level impossible.

**Why this priority**: R03-G18-02 (solver) and R03-G18-03 (compiler) build on it.

**Independent Test**: Certify the fixture with its witness; refute counterexample 1 exhaustively.

**Acceptance Scenarios**:

1. **Given** the fixture and its 4-step witness, **When** it is certified, **Then** the verdict is `valid` with
   shortest 4 and one woven state.
2. **Given** counterexample 1, **When** it is searched exhaustively, **Then** no assignment weaves its contour and the
   refutation is accepted.

---

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g18-fx-small`:

- **Lattice:** 3 × 3 × 2 (x 0 … 2, y 0 … 2, z 0 … 1), wavelength λ = 3 (4 twelfths per cell), budget 10.
- **Sources:** source 0 at (0, 0, 1), phase 4, movable, phase locked; source 1 at (2, 0, 0), phase 10, movable,
  phase tunable.
- **Rock:** (0, 1, 1). **Targets:** (2, 2, 0), (0, 1, 0), (1, 1, 1). **Forbidden:** (2, 1, 1).
- **Start:** no cell of the lattice is a node; `unwoven(missing: [0, 1, 2], burning: [])`.
- **Solution (the only woven state of 3,264 reachable states):** source 1 at (2, 2, 0) with phase 0, source 0 where
  it starts. Source 0 reaches the three targets at distances 5, 2, 2 (indices 24, 12, 12 → 0); source 1 at distances
  0, 3, 3 (indices 0, 12, 12 → 0); at the forbidden cell source 0 arrives at index 16 mod 12 = 4.
- **Witness:** source 1 +y twice and its phase +1 twice, 4 steps; the moves and turns commute, so there are exactly
  6 shortest sequences. The farthest reachable state is 16 steps away; 2,680 states lie within the budget.
- **Distinctness check:** a judgement that called a cell bright when its intensity was at least 15 of 16 (a
  threshold, as Interference Orchard judges its spots) would weave 3 states of the fixture, not 1.

### Edge Cases

- A source may stand on a target or forbidden cell; its own arrival there has distance 0 and index φₛ.
- A lattice of 2 cells is valid when it holds a source and a target (counterexample 3).
- Moving into a rock, another source or out of the lattice is refused (`blockedCell`); the state is unchanged.
- A phase dial wraps both ways (0 − 1 = 11, 11 + 1 = 0).
- An anchored source refuses moves (`anchoredSource`), a locked dial refuses turns (`lockedPhase`); a source may be
  both anchored and locked only if another source is free, since at least one control must exist.
- Two face-adjacent cells can never both be nodes, at any wavelength: their distances to any source differ by
  exactly 1, so the source's arrivals there differ by 12 / λ (6, 4, 3, 2 or 1), never 0 modulo 12. Counterexample 1
  is that case at λ = 2.
- A level whose start already weaves the contour is refused (`startSolved`).
- Every readout is a pure function of the state; no floating point, wall clock or random source decides anything.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1801-001**: A level MUST be versioned, integer-only data holding the lattice size (each side 1 … 4, 2 … 64
  cells), the wavelength (2, 3, 4, 6 or 12), 1 … 4 sources (start cell, start phase 0 … 11), the anchored and locked
  source indices, 0 … 16 rocks, 1 … 8 target cells, 0 … 8 forbidden cells, the budget (1 … 60) and
  `certifiedImpossible`.
- **FR-R03G1801-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint the SHA-256 of those bytes; decoding MUST accept only canonical bytes.
- **FR-R03G1801-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a stable
  reason code `r3-g18.<code>`, checked in this order: version, id, size, wavelength, sources, anchored, locked, rocks,
  targets, forbidden, cells, budget, startSolved.
- **FR-R03G1801-004**: Every cell MUST be a shared `GridPoint`, every distance the shared `manhattanDistance`, every
  move one `stepped(along:)` of a `LatticeAxis` tested with `isInside(size:)`, every arrival index the shared
  `CyclicProfile.travelIndex` (lifted by this feature) wrapped by `RingTurns`, every intensity the shared
  `weightedSum` over the shared cosine table (12 steps, scale 8), and every dial step the shared `RingTurns`.
- **FR-R03G1801-005**: A cell MUST be a node exactly when every source's arrival index ((12 / λ) · d + φ) mod 12 is 0,
  equivalently when its intensity equals 8 · sources (decision 3).
- **FR-R03G1801-006**: The readout MUST give every source's cell and phase and, per lattice cell, every source's
  distance and arrival index, the intensity and whether it is a node, plus every target's and forbidden cell's
  state; it MUST be a pure function of the state.
- **FR-R03G1801-007**: The win predicate MUST hold exactly when every target is a node and no forbidden cell is
  (decision 4); `certifiedImpossible` makes the judgement `impossible`, and a prefix-sound constraint form
  (decision 7) MUST be provided for the shared product search.
- **FR-R03G1801-008**: Actions MUST be normalized into `WavefrontWeaverAction` (move, turn, undo, redo, restart,
  commit) with a tick; illegal actions MUST return `ActionRejected(reason, cue)` and change nothing.
- **FR-R03G1801-009**: Play MUST provide undo and redo by snapshot (every source's cell and phase and the steps spent),
  and restart to the level's start, all restoring exact fingerprints.
- **FR-R03G1801-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g18-wavefront-weaver`, moves (each
  source's free axis moves in `LatticeAxis` order, then its two turns, in source order) equal to the actions play
  accepts.
- **FR-R03G1801-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  SHA-256 over a fixed script's fingerprints MUST be pinned.
- **FR-R03G1801-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Range |
|---|---|---|
| `version` | Int | 1 |
| `id` | String | lowercase slug, 1 … 32 characters |
| `size` | [Int] | 3 entries, each 1 … 4, product 2 … 64 |
| `wavelength` | Int | 2, 3, 4, 6 or 12 |
| `sourceCells` | [[Int]] | 1 … 4 cells of 3 entries, inside, distinct, no rock |
| `sourcePhases` | [Int] | one per source, 0 … 11 |
| `anchored` | [Int] | sorted, distinct source indices |
| `locked` | [Int] | sorted, distinct source indices; some source is not both anchored and locked |
| `rockCells` | [[Int]] | 0 … 16 cells, inside, distinct |
| `targetCells` | [[Int]] | 1 … 8 cells, inside, distinct, no rock |
| `forbiddenCells` | [[Int]] | 0 … 8 cells, inside, distinct, no rock, no target |
| `budget` | Int | 1 … 60 |
| `certifiedImpossible` | Bool | true only for a level whose contour no state weaves |

### Key Entities

- **Level**: the stored data above; immutable once loaded.
- **Weave state**: every source's cell and phase; the readout and judgement are functions of it.
- **Readout**: per cell the arrival indices, intensity and node flag; per target and forbidden cell its state.
- **Judgement**: `woven`, `unwoven(missing:burning:)` or `impossible`.
- **Play**: the weave state, the steps spent, the history, the last tick and the outcome.

## Success Criteria *(mandatory)*

- **SC-R03G1801-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1801-002**: At least 14 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1801-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1801-004**: The readouts and judgements of at least 8 fixed states equal an independent evaluation in the
  test, including a node under a source, a high intensity that is not a node, a forbidden node, an even-wavelength
  pair of neighbours and a full solution.
- **SC-R03G1801-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1801-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 and one woven state on the certified
  fixture.
- **SC-R03G1801-007**: On counterexample 1, an exhaustive `ProductSearch` finishes with 0 solutions and
  `RefutationChecker` accepts the refutation.
- **SC-R03G1801-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. The fingerprint of play covers the weave state, the steps spent and the outcome but not the last
  tick, so the same accepted actions on different ticks give the same fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  source, bad direction, anchored source (a move) or locked phase (a turn), blocked cell (a move), budget exhausted;
  undo and redo with an empty list are refused as nothing to undo or redo.
  - `shakeSource`: an unknown source (`unknownSource`: an id that is not a canonical `s<k>` of a source 0 … n − 1)
    or a bad direction (`badDirection`: an axis outside 0 … 5 for a move, a step other than ±1 for a turn);
  - `lockSource`: an anchored source or a locked phase (`anchoredSource`, `lockedPhase`);
  - `bumpCell`: a move into a rock, another source or out of the lattice (`blockedCell`);
  - `flashBudget`: a move or turn over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The lattice, the expanding translucent wave shells, the bright nodes, the
  Fourier curve meshes and the interference heightfields are presented from R03-G18-04 on; the renderer's acceptance
  uses actual screenshots captured from the GL renderer there, never mockups, and all of it is code-only procedural
  art (no image, model or generated asset). Every target, forbidden cell and node is also shown by a symbol and every
  phase by a number and a clock-hand glyph, so colour is never required.
- **Limits:** a lattice of at most 64 cells (each side at most 4), 4 sources, 16 rocks, 8 targets, 8 forbidden cells,
  budget 60. A readout computes at most 64 × 4 = 256 distances and arrival indices; a state has at most
  4 · (6 + 2) = 32 moves; with 4 movable, tunable sources the states number at most 64 · 63 · 62 · 61 · 12⁴, so the
  judgement digest is defined only for levels of at most 4,096 reachable states (the fixture has 3,264).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every reachable state on 2026-12-23; the tests repeat that
check.

1. **Neighbours cannot both peak (impossibility certificate).** `r03-g18-cx-parity`: a lattice of 3 × 1 × 1, λ = 2 (6
   twelfths per cell); source 0 at (0, 0, 0), phase 0, movable and tunable; targets (1, 0, 0) and (2, 0, 0); budget 10.
   The two targets' distances to the source always differ by 1, so their indices differ by 6 and at most one of them is
   a node. All 36 reachable states fail; the start reports `unwoven(missing: [0], burning: [])` (only (2, 0, 0) peaks);
   the level must carry `certifiedImpossible: true`, and an exhaustive search finds 0 solutions.
2. **Peak interference is exact coherence, not a bright threshold (unique puzzle).** `r03-g18-cx-coherence`: a
   lattice of 3 × 1 × 1, λ = 12 (1 twelfth per cell); source 0 at (0, 0, 0), phase 11; source 1 at (2, 0, 0), phase 0;
   both anchored, both tunable; target (1, 0, 0); budget 10. At the start the target receives indices 0 and 1 and
   intensity 8 + 7 = 15 of 16: not a node, `unwoven(missing: [0], burning: [])`. Exactly one of the 144 states weaves
   the contour (both phases 11), one step away. A judgement that called a cell bright at intensity 15 or more would
   call the start solved.
3. **The phase dial wraps (unique puzzle).** `r03-g18-cx-wrap`: a lattice of 2 × 1 × 1, λ = 12; source 0 at
   (0, 0, 0), phase 0, anchored and tunable; target (1, 0, 0); budget 5. The start reports
   `unwoven(missing: [0], burning: [])`. Exactly one of the 12 states weaves the contour, phase 11, one step away
   (0 − 1 wraps to 11). A dial that stopped at its ends would need 11 steps, beyond the budget of 5.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Wavefront Weaver rules. None exists. It
never adds a second lattice point, distance, cosine table, weighted sum, puzzle contract, product search, canonical
encoding or fingerprint. It is also rejected if the plan finds that its levels can be expressed unchanged as levels of
an existing game; the differences that make that impossible are (only here is a source's position the control, and
the goal an exact set of coherent nodes in a 3D lattice):

- **Interference Orchard (R03-G15):** fixed emitters on a flat grid whose power and phase dials are turned; each
  fruit-tree spot needs its intensity above a light threshold, below it, or under a scorch cap. Nothing moves, nothing
  is three-dimensional, and a threshold accepts partial coherence (counterexample 2 and the fixture's 3 threshold
  solutions show the difference).
- **Harmonic Helix, Ripple Clockwork, Harmonic Archipelago, Sinewave Sculptor (R03-G01, G02, G04, G11):** a sampled
  curve or path must pass ordered targets and avoid forbidden shapes; here there is no curve or order, only the set of
  cells where every wave agrees.
- **Standing Wave Garden and Bessel Fountain (R03-G10, G07):** movable walls split a garden into beds whose standing
  modes lift seeds to exact heights, and radial drum modes chosen by dials sum into a fountain of rings; no wave
  source is placed and nothing propagates through a lattice.
- **Polar Waveglass and Surface Sonata (R03-G09, G14):** harmonics summed into a closed rim or membrane of 24
  samples; no lattice or placement.
- **Photon Orchard (R03-G17):** beams routed through a 3D lattice by turning prisms; a beam follows one route and
  carries a hue, while here every source reaches every cell and only coherence matters.
- **Round two:** no game places wave sources in a lattice.

`WavefrontWeaverCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `WavefrontWeaver`).
- The VisualCore API baseline (only the `CyclicProfile.travelIndex` line added) and the documented-API checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `WavefrontWeaverCore` and `WavefrontWeaverCoreTests` added.
- `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverLevel.swift`: the level, its encoding, validation
  and errors.
- `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverField.swift`: weave states, arrivals, intensities,
  the readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverPlay.swift`: actions, rejections, play, undo, redo
  and restart.
- `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/` (level, field, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Travel.swift`, with `CyclicProfileTravelTests.swift` in
  `Packages/VisualCore/Tests/VisualCoreMathTests/` and its line in `docs/api/visualcore-public-api.txt`.
- `.github/workflows/ci.yml`: round-three host group c gains `WavefrontWeaver`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G18 joins the seventeen
  round-three games there. It is linked into the app only from R03-G18-10 as a candidate and integrated at X-R03-G18.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Sources, targets, forbidden cells, nodes and phases are readable as numbers, glyphs and symbols; colour alone is
  never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used or lifted, all committed and tested:
  Photon Orchard (R03-G17-01, its core and the lifted `LatticeAxis`, `GridPoint.stepped(along:)` and
  `GridPoint.isInside(size:)` committed with 67 + 11 host tests passing) and Color Vaults (R03-G16-01, its core
  committed with 68 + 8 host tests passing); both records wait on the simulator checks. Their play, rejection,
  constraint and pinning shapes this kernel follows, and it uses their `DialTurn` move; the distance and weighted sum
  are Interference Orchard's lifts (R03-G15-01) and the cosine table Polar Waveglass's (R03-G09-01).
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 19208–20272: the design (sections 5.18.1–5.18.6, from line
    19208), the prompts (from line 19289) and the level manifest, acceptance scenarios and fault matrix that follow;
    the cross-round notes at line 1085.
  - `docs/catalog/experience-catalog.json`: R03-G18 (golden seed `eafb77aa08af`).
  - Auto-Creator.md section 9.1, the R03-G18 card.
