# Feature Specification: R03-G07-01 — Bessel Fountain: domain rules and normalized action contract

**Feature Branch**: `r03-g07-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-01 (migration ledger, game feature of experience R03-G07) · FR-R03G0701-###,
SC-R03G0701-###, T-R03G0701-###

**Input**: the archived R03-G07-01 `/speckit-specify` prompt (round3.md 5.7.7, line 7574), with the canonical overrides
of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures
and win predicates; no renderer-owned truth" for Bessel Fountain ("Choose radial wave modes that raise a fountain into
a target sculpture").

Canonical overrides:

- **Packaging (ADR-0009).** Bessel Fountain is experience R03-G07 (`r03-g07.bessel-fountain`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/BesselFountain` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `BesselFountainCore` with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G07 and its gate X-R03-G07.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G07`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "harmonic field config" index. The source caps solver depth per world (14, 18, … 50 moves) and the
  number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver
  are R03-G07-02 and R03-G07-03 (including what the config index selects). This feature defines the state, actions and
  predicates those levels use.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-06; the kernel builds on them (proposal) and re-implements none of them.
  - **Ring arithmetic** (`Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`): `RingTurns.distance` and
    `RingTurns.plan` give the shorter-way distance and plan of ±1 steps on a ring; the mode dial of a slot cycles over
    its allowed modes as such a ring, and the kernel's fewest-move reading of a slot uses them.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (`PuzzleRules.swift`, with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`
    (`PuzzleValidator.swift`), `LevelPipeline` (`LevelPipeline.swift`) and `LevelWitness` (`LevelWitness.swift`), so
    R03-G07-02 and R03-G07-03 can certify levels and witnesses.
  - **Product search and refutation** (`Packages/VisualCore/Sources/VisualCoreSimulation/ProductRefutation.swift`):
    `ProductSearch`, `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`, the game-free depth-first
    search with prefix pruning used by the R03-G05 and R03-G06 solvers. One variable per adjustable slot whose domain
    is its (mode, level) pairs is exactly the source's "bounded integer-frequency enumeration": a finished search with
    solution count 1 is a uniqueness proof, and one with count 0 is the impossibility certificate. This feature only
    makes the judgement usable as its prefix test (FR-R03G0701-007); the solver itself is R03-G07-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`, lifted at
    R03-G06-01), `StableHash` (`VisualCoreMath/StableHash.swift`, `sha256Hex(_:)`), the slug check
    `CurriculumText.isSlug(_:maxLength:)` (`VisualCoreSimulation/CurriculumText.swift`) and `ReasonCodedError`
    (`VisualCoreSimulation/ReasonCodedError.swift`) for the load errors.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`), `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`) and `SteppedDrag` (`VisualCoreScenes/SteppedControls.swift`,
    for the mode and level dials of R03-G07-06). The harmonic kernel `HarmonicKernel` (`VisualCoreMath/
    HarmonicKernel.swift`) is a candidate for the renderer's breathing animation (R03-G07-04), never for the truth.
  - **No drum-mode table exists in VisualCore.** `StandingMode` (`VisualCoreMath/StandingMode.swift`) is a string's
    mode sin(π n k / M), used by Harmonic Archipelago; a circular membrane's radial mode is a Bessel function J₀, not a
    sine. The proposal is to lift a game-free table of radial drum modes into `VisualCoreMath` (decision "Mode shapes"),
    so a later wave game on a disc (for example Standing Wave Garden or Surface Sonata) reads the same integers.
  - **Not used, and why:** `HueRing`, `CellGrid`, `DriveTree` and `BoundedStacks` (no hues, grid, gears or stacks);
    `PolylineCourse` and `SegmentDistance` (spheres and capsules in 3D decided with `Double`; here the profile is an
    integer polyline and every forbidden volume is a flat annulus over whole rings, so the swept-segment check reduces
    exactly to integer comparisons at the rings, see "Lids").
  - Only the basin, its emitter slots, crowns, lids and pump, and the play of Bessel Fountain live in the game's Core.
- **Model.** R03-G01-01 … R03-G06-01 (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color
  Alchemy Spires and Gradient Locksmith) set the pattern followed here: stored form, records, refusals, undo by
  snapshot and the plan-then-commit shape. Bessel Fountain shares no game type with them (see "Rejection as a
  duplicate").

## Product meaning

A round basin of still, dark liquid sits under a night sky. Beneath it are up to four emitters, the slots. Each slot
drives the whole surface with one radial wave mode of a drum: mode 1 lifts the centre into a single dome, mode 2 adds a
ring-shaped trough around it, mode 3 a trough and a crest, and so on, while the rim never moves. A slot has a mode and
a signed amplitude level: a positive level lifts the centre, a negative level (the same mode in opposite phase) sinks
it. The surface the player sees at the crest of the fountain is the sum of every slot's mode times its level; revolved
around the axis, that profile is the glowing tower.

The target sculpture is a column of crowns (one glowing hoop per chosen ring, at a chosen height window) that the
profile must pass through, ring by ring from the jet outward, and a few lids (dark annular caps over a band of rings)
that the profile must stay below. A pump limits the total of all amplitude levels.

The player turns a slot's mode dial (to the next or previous allowed mode) and its level dial (one step up or down).
When every crown is passed and no lid is touched, a commit raises the fountain.

The truth is CPU integer arithmetic on a pinned table of mode shapes. The renderer only portrays snapshots.

### Decisions recorded at specify (autonomous, owner delegation)

Each decision is an assumption taken under the owner's standing delegation, with the rejected options named.

- **Geometry of the truth.** A basin has R + 1 rings, R one of 8, 12 or 16; ring 0 is the jet at the centre and ring R
  the rim. The profile is the integer height h(k) of ring k. No angle, coordinate or float enters the judgement; the
  revolved surface, ribbons and glow are the renderer's (R03-G07-04, R03-G07-05).
  - Rejected: a 2D height grid over the disc (an axisymmetric profile carries the whole state and stays exact);
    free real radii (floating point in the truth).
- **Mode shapes.** Mode n (1 … 5) at ring k has the shape value D_R(n, k) = round(1,024 · J₀(j₀,ₙ · k / R)), rounded
  half away from zero, where j₀,ₙ is the n-th positive zero of J₀. The values are a pinned integer table for R = 8, 12
  and 16 (5 × (R + 1) integers each). Every column starts at 1,024 (k = 0) and ends at 0 (k = R). The table is the
  truth; a test recomputes each entry from a power series of J₀ in `Double` and checks equality after rounding (no
  entry lies within 10⁻⁶ of a rounding boundary, checked on 2026-12-06). The table is proposed as a game-free lift into
  `VisualCoreMath` (name decided at plan).
  - Rejected: computing J₀ with the platform library at run time (bits could differ between platforms); a sine
    approximation (it would be Harmonic Archipelago's string modes, not a drum).
- **The source's u(t) = Σ A_i sin(ω_i t + φ_i).** The surface of slot i over time is level_i · D_R(n_i, k) · cos(ω_{n_i}
  t + φ_i), with ω proportional to j₀,ₙ (the drum's own frequencies, the "quantized ω ratios" being the choice of n)
  and φ_i either 0 or a half turn (the sign of the level, the "quantized phase"). The puzzle is judged at the crest
  (t = 0), where every cosine is 1, so h(k) = Σ_i level_i · D_R(n_i, k). The breathing between crests is the
  renderer's.
  - Rejected: judging every tick of the breathing (the drum frequencies are irrational multiples of each other, so
    the profile never repeats and a hold could not be certified exactly); free phases (no exact integer judgement).
- **Slots.** A basin has 1 … 4 slots. Each slot is `fixed` (mode and level never change), `amplitude` (its mode is
  fixed; only its level dial turns) or `full` (its mode dial cycles over an allowed list of 2 … 5 distinct modes in
  increasing order, wrapping at both ends, and its level dial turns). A level lies in −L … L, L (1 … 3) the same for
  every slot.
  - Rejected: a slot with any mode (the list is how a world introduces controls one at a time); a level dial that
    wraps (−L next to +L would be a jump of the whole fountain).
- **Pump.** The total Σ |level_i| over every slot, fixed slots included, never exceeds the pump P (1 … 12). A level
  step that would exceed it is rejected (`pumpOverrun`), the source's "budget overrun".
  - Rejected: counting only adjustable slots (a fixed jet still draws water).
- **Crowns.** A crown is (ring k, low, high) with low ≤ high; at most one per ring, stored sorted by ring. It is passed
  when low ≤ h(k) ≤ high. The source's "visit target waypoints in order" is the crowns in ring order from the jet
  outward; the order is also the order of the reported reason.
- **Lids.** A lid is (first ring, last ring, ceiling) with first ≤ last; lids are stored sorted by first ring, then
  last ring. It is touched when h(k) ≥ ceiling at any ring k from first to last. Between two neighbouring rings the
  rendered profile is a straight segment, and a straight segment over a flat cap lies below it exactly when both ends
  do, so the source's "adaptive swept-segment collision" is exactly these integer comparisons.
  - Rejected: lids with sloped or curved undersides (the exact reduction would be lost).
- **"Held for 6 fixed ticks".** The judgement depends only on the setting, so an open fountain stays open on every
  tick until the next action. The level stores `hold: 6`, the length of the rising glow the renderer shows, and the
  kernel reports it. The fixed tick is 1/120 s and only orders actions.
  - Rejected: making the player wait 6 ticks before a commit counts (an artificial wait timer, which the source
    forbids).
- **Move cost.** A mode step or a level step costs 1 move. Undo, redo, restart and commit are free.
- **Normalized action, not gestures.** The source's "local scene coordinates and deterministic quantization" belong to
  the touch feature (R03-G07-06, through the shared `SteppedDrag`): a drag of n whole dial steps becomes n step
  actions. This feature's action carries the slot, the dial (mode or level), the direction ±1, a stable control id and
  the tick.
- **Commit outcome.** A commit that raises the fountain sets `solved`; one that does not sets `blocked(reason)` while
  moves remain and `failed(.noMovesLeft)` when none remain. A level may carry `certifiedImpossible: true` only in
  negative fixtures; committing on it fails with `.impossible`.
- **Reported reason.** The first crown not passed, in ring order (`crownUnmet(ring)`), else the first lid touched, in
  lid order and then ring order (`lidContact(lid, ring)`). One reason only; the judgement still carries every crown's
  height and state and every touching ring.
- **Puzzle contract.** The `PuzzleRules` state is every slot's (mode, level), fixed slots included. Moves are, for
  each adjustable slot in slot order, mode +1 and mode −1 (full slots only), then level +1 and level −1; `apply`
  refuses (returns nil) a move on a slot that cannot take it, a level step beyond ±L and a step that overruns the
  pump. The move budget is not part of the puzzle state.
- **Scope of the archived clarify list.** Only the stored level schema (schema 1, canonical JSON) is decided here;
  camera, gesture timing, geometry, shading, persistence, catalog and resource caps belong to later R03-G07 features.

## Clarifications

### Session 2026-12-06

Answered autonomously under the owner's standing delegation, taking the safest well-supported option each time, as in
R03-G01-01 … R03-G06-01. Facts checked read-only in committed code: `RingTurns.distance(from:to:count:)` and
`RingTurns.plan(from:to:count:)`, `PuzzleRules` (`moves(in:)`, `apply(_:to:) -> State?`, `isSolved(_:)`,
`FairnessBudget.maxNodes` = 1,000,000), `ProductSearch` with its prefix test and `RefutationChecker`, `CanonicalJSON`
(`data(_:)`, `fingerprint(_:)`), `CurriculumText.isSlug(_:maxLength:)`, and the Gradient Locksmith kernel's
commit-only outcome and snapshot undo.

- Q: Does a step that raises the fountain end the level, or only a commit? → A: Only a commit. After a step the status
  stays `playing` and the judgement is available to read; a commit then sets `solved`, `blocked(reason)` or
  `failed(reason)` as decided at specify, the same commit-only outcome as Color Alchemy Spires and Gradient Locksmith.
  - Rejected: an automatic win on the rising step (the plan-then-commit shape and the 6-tick glow would differ from
    the other round-three kernels).
- Q: What happens when the last move of the budget is spent without raising the fountain? → A: Nothing until the
  player acts: further steps are rejected with `budgetExhausted` and the `flashBudget` cue, undo, redo and restart
  still work, and a commit then gives `failed(.noMovesLeft)`.
  - Rejected: failing at once when the budget reaches zero (the player could not undo a last move before committing).
- Q: What does restart do to the history? → A: Restart returns every slot to its start mode and level and the moves
  spent to 0, and is itself one undoable snapshot step: undo after restart returns to the setting before it, and the
  redo list is cleared, as any new action clears it.
  - Rejected: restart clearing the undo history (a mistaken restart would lose the player's progress).
- Q: Is a mode step on a silent slot (level 0) allowed, and how does uniqueness treat it? → A: Allowed; it costs one
  move and changes no height. The mode stays part of the state (it is a visible dial), so two settings that differ
  only in a silent slot's mode are two solved settings: a level whose rising setting leaves a full slot silent has at
  least two solutions and cannot be certified unique. R03-G07-02's generator therefore never keeps such a level as a
  unique one. A mode step never changes |level|, so the pump never refuses it.
  - Rejected: folding a silent slot's mode out of the state (the dial the player sees would not be the state, and
    undo of a mode step on a silent slot would be invisible in the fingerprint).
- Q: Must the crowns be passed in ring order, or all at once? → A: All at once, at the crest: the profile is one
  surface, so "in order from the jet outward" fixes only the order of the reported reason (the first crown not passed,
  in ring order) and the order of crowns in the judgement. No crown is "passed earlier" than another.
  - Rejected: a sequential "visit" over time (the truth has no time at the crest, decision "The source's u(t)").

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned basin that loads the same everywhere (Priority: P1)

A level is stored as versioned data. It holds:

- the ring count R, the level limit L and the pump P;
- the slots, each with its kind, its allowed modes (one for fixed and amplitude slots) and its starting mode and level;
- the crowns (ring, low, high) and the lids (first ring, last ring, ceiling);
- the move budget and the hold length (6).

Loading a level and reading back its canonical form gives the same bytes and the same fingerprint on every platform.

**Independent Test**: a fixed level round-trips through encode and decode byte for byte, and its fingerprint equals a
pinned value on the host and both simulators. A level with any field out of range is refused, and the refusal names
that field.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded, decoded and encoded again, **Then** the bytes are equal and the
   fingerprints match.
2. **Given** a level with a ring count of 10, a mode of 6, a full slot with one allowed mode or unsorted modes, a start
   level beyond ±L, a start whose levels overrun the pump, a crown with low above high, two crowns on one ring, a lid
   past the rim, a crown on the rim that excludes 0, or a start that already raises the fountain, **Then** loading is
   refused with a typed error and a reason code.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

Every input becomes a `BesselFountainAction`: step slot *s*'s mode dial by +1 or −1, step its level dial by +1 or −1,
undo, redo, restart or commit. Each action carries a stable control id and the tick it was made on. An illegal action
is rejected with a typed reason and a visual cue, and the state is unchanged. The illegal cases are:

- an unknown control (a slot outside the basin);
- a fixed slot;
- the mode dial of an amplitude slot;
- a direction other than +1 or −1;
- an action after the level has ended;
- an action over budget;
- a level step beyond ±L;
- a level step that would overrun the pump;
- a stale tick.

**Independent Test**: a fixed script of actions produces a fixed sequence of states and rejections. Every rejected
action leaves the state fingerprint unchanged and gives the expected reason.

**Acceptance Scenarios**:

1. **Given** the certified fixture below at its start, **When** the player steps slot 0's mode dial by −1, **Then** the
   step is accepted, 1 move is spent and slot 0's mode is 3 (the list 1, 2, 3 wraps).
2. **Given** the fixture, **When** the player steps slot 1's mode dial, **Then** the action is rejected with
   `modeLocked`.
3. **Given** counterexample 3's basin with slot 1 at level 3 (the whole pump of 3), **When** the player steps slot 0's
   level by +1, **Then** the action is rejected with `pumpOverrun` and the cue `flashPump`.
4. **Given** a budget of 14 moves with 14 spent, **When** the player steps a dial, **Then** the action is rejected with
   `budgetExhausted` and the cue `flashBudget`; the status stays `playing` until a commit. Undo, redo and restart
   still work.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The fountain rises when every crown is passed (low ≤ h(k) ≤ high) and no lid is touched (h(k) < ceiling at each of its
rings), where h(k) = Σ level_i · D_R(n_i, k) over every slot.

**Independent Test**: fixed boards are each judged against an independent evaluation in the test (every height
recomputed from the pinned table with plain integer arithmetic, every crown and lid re-checked by brute force over all
rings):

- one that rises;
- one with a crown one unit short;
- one with every crown passed but a lid touched (counterexample 1);
- one with a negative level (a sunken centre);
- one where a fixed slot supplies part of a crown's height;
- one whose lid is touched exactly at its ceiling (h(k) = ceiling counts as touching);
- one on each ring count, 8, 12 and 16.

**Acceptance Scenarios**:

1. **Given** the level's witness setting, **When** the player commits, **Then** the result is `solved` with every
   crown's height reported.
2. **Given** counterexample 1's basin after one level step, **Then** the result is `blocked(.lidContact(lid: 0,
   ring: 2))`, never `solved`.

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

The level reports `failed` with a reason in two cases:

- a commit that does not raise the fountain when no moves remain;
- an impossible state certificate (no setting of the adjustable slots within the pump passes every crown and clears
  every lid), when the level carries one.

An action over budget, beyond ±L or over the pump is rejected, not failed. Undo restores the exact previous state,
including the moves spent. Undo also works from `failed` and from `solved`. Restart returns to the level's start
(every start mode and level, 0 moves spent) as one undoable step; any new action, restart included, clears the redo
list.

**Independent Test**: a scripted sequence reaches `failed`, then undo returns the exact earlier fingerprint, and
restart returns the start fingerprint. A failure never changes the stored level.

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the R03-F07 pipeline and its validator can generate and certify
Bessel Fountain levels in R03-G07-02 and R03-G07-03.

- The moves are those of decision "Puzzle contract", always listed in the same order.
- The solved state is the win predicate.
- `rulesID` is `r03-g07-bessel-fountain`.

**Independent Test**: on the certified fixture, `PuzzleValidator.certify` with the known 3-move witness reports
`valid`, with shortest length 3 and exactly one solved state.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-06)

The mode shapes for R = 8 (the pinned table, rings 0 … 8):

| Mode | D₈(n, 0 … 8) |
|---:|---|
| 1 | 1024, 1001, 934, 826, 686, 522, 346, 168, 0 |
| 2 | 1024, 906, 592, 188, −172, −382, −393, −237, 0 |
| 3 | 1024, 746, 134, −340, −365, −39, 265, 262, 0 |
| 4 | 1024, 539, −248, −346, 124, 289, −52, −253, 0 |
| 5 | 1024, 309, −410, 27, 277, −168, −137, 216, 0 |

`r03-g07-fx-small`: R = 8, L = 2, pump 3, budget 6.

| Slot | Kind | Modes | Start mode | Start level |
|---:|---|---|---:|---:|
| 0 | full | 1, 2, 3 | 1 | 0 |
| 1 | amplitude | 2 | 2 | 0 |

Crowns: (ring 0, −128 … 128), (ring 3, −640 … −384) and (ring 6, 512 … 768). Lid: (rings 1 … 2, ceiling 256). At the
start every height is 0, so the jet crown is passed and the result is `blocked(.crownUnmet(ring: 3))`. Of the 63
settings within the pump exactly one raises the fountain: slot 0 at mode 3, level +1 and slot 1 at level −1, with
heights 0, −160, −458, −528, −193, 343, 658, 499, 0 (a sunken waist and a bright outer crest). The fewest-move witness
is mode(0, −1), level(0, +1), level(1, −1) (3 moves). These 63 boards are the judgement digest's reachable set.

### Edge Cases

- **Mode wrap:** a full slot's mode dial wraps over its allowed list in both directions; a list of two modes reaches
  the same mode by +1 and by −1 (two moves of the contract with one result).
- **Level bounds:** a level step beyond ±L is rejected (`levelLimit`), never clamped or wrapped.
- **Silent slot:** a slot at level 0 contributes nothing, whatever its mode; its mode is still part of the state, so a
  uniqueness proof counts settings and a rising setting with a silent full slot is never unique (clarification
  2026-12-06).
- **Sign:** a negative level is the same mode in opposite phase; heights may be negative (the surface sinks below the
  still level), and a crown or lid may lie below 0.
- **Rim:** every mode is 0 at ring R, so h(R) = 0 always; a crown on the rim that excludes 0 or a lid over the rim with
  a ceiling ≤ 0 makes the level unwinnable and is refused on load.
- **Pump:** the pump counts every slot, fixed slots included; a start that overruns it is refused on load; the pump
  never refuses a step that lowers |level|.
- **Fixed slots:** they never change, their heights still count, and a level whose fixed slots alone overrun the pump
  is refused.
- **Already risen:** a level whose start already raises the fountain is refused on load (nothing to do); so is a level
  with no adjustable slot.
- **Too many elements:** more than 4 slots, a mode outside 1 … 5, L outside 1 … 3, a pump outside 1 … 12, more than
  one crown per ring, more than 8 lids, a budget above 60, or more than 1,000,000 settings (the product of every
  adjustable slot's (mode, level) pairs) is refused on load.
- **Stale actions:** an action whose tick is older than the last applied action is rejected (`staleTick`). Equal ticks
  are allowed (a drag of several dial steps arrives on one tick). Rejections are part of a replay and reproduce the
  same fingerprint and reason.
- **After a blocked commit:** `blocked(reason)` is not an end; the next accepted step returns the status to
  `playing` and the player may commit again (corrected at checklist 2026-12-06).
- **Ended level:** after `solved` or `failed` a step or commit is rejected with `levelEnded`; undo, redo and restart
  still work (undo from `solved` returns to the setting before the solving commit).
- **Phase wrapping (source numeric risk):** phases are only 0 or a half turn, carried by the sign of an integer level;
  nothing wraps.
- **Singular derivative (source numeric risk):** the truth never differentiates; normals and slopes are the
  renderer's, computed from the same integer heights.
- **Aliased camera under grazing views (source numeric risk):** the camera is a renderer concern (R03-G07-04 and
  later); the judgement never reads a projection.
- **Accessibility:** this kernel has no UI. Its status values, each crown ("ring 3: needs −640 to −384; now −528") and
  each slot ("slot 0, mode 3, level up one; mode dial free") are text-describable for later features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0701-001**: A level MUST be versioned, integer-only data holding the ring count, the level limit, the pump,
  every slot (kind, allowed modes, starting mode and level), the crowns (ring, low, high), the lids (first ring, last
  ring, ceiling), the move budget and the hold length (6), within the limits of the input schema.
- **FR-R03G0701-002**: A level's canonical encoding MUST be deterministic: sorted keys, LF line endings, integers only
  (`CanonicalJSON`). Its fingerprint is the SHA-256 of that encoding (`StableHash`).
- **FR-R03G0701-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  reason code (`r3-g07.*`), naming the first bad field in a stated order, including every impossible state of the
  input schema.
- **FR-R03G0701-004**: Mode shapes MUST come from one pinned integer table D_R(n, k) = round(1,024 · J₀(j₀,ₙ k / R))
  for R ∈ {8, 12, 16} and n ∈ 1 … 5, proposed as a game-free lift into `VisualCoreMath`; the game MUST compute no
  Bessel function, sine or cosine at run time for the truth.
- **FR-R03G0701-005**: Mode-dial distances MUST come from `RingTurns`, the id check from `CurriculumText.isSlug`, and
  the encoding from `CanonicalJSON`; the game MUST add no ring arithmetic, slug check or JSON canonicaliser of its own.
- **FR-R03G0701-006**: The height of ring k MUST be h(k) = Σ_i level_i · D_R(n_i, k) over every slot. A mode step of a
  full slot MUST move to the next or previous allowed mode with wrap; a level step MUST add ±1 within ±L and within
  the pump; fixed slots never change.
- **FR-R03G0701-007**: The win predicate MUST hold when every crown is passed and no lid is touched. It depends only on
  the setting and the level, never on the tick. A non-solving judgement names one reason, in the order of the decision
  "Reported reason". The judgement MUST also be evaluable on a prefix of slots (slots 0 … j set, the rest unknown):
  it returns a violated crown, lid or pump when no completion of the remaining slots (any allowed mode, any level in
  ±L) could pass that crown, clear that lid or stay within the pump, so the shared product search can use it as a
  sound prefix test; on a full setting it equals the exact judgement.
- **FR-R03G0701-008**: Actions MUST be normalized into `BesselFountainAction` (mode step, level step, undo, redo,
  restart, commit, with a control id and a tick) and validated in the order: level ended, stale tick, control id,
  slot, slot kind (fixed, mode on an amplitude slot), direction, budget, level limit, pump. Rejection returns
  `ActionRejected(reason, cue)` and leaves the state unchanged. Undo and redo with nothing to undo or redo are rejected
  (`nothingToUndo`, `nothingToRedo`).
- **FR-R03G0701-009**: Play MUST provide undo and redo by snapshot (every slot's mode and level and the moves spent),
  restart as one undoable step, and the result states `playing`, `solved`, `blocked(reason)` and `failed(reason)`;
  only a commit leaves `playing`.
- **FR-R03G0701-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g07-bessel-fountain`, the moves of
  decision "Puzzle contract", and solved equal to the win predicate. `PuzzleValidator.certify` MUST certify the fixed
  fixture `r03-g07-fx-small` with shortest length 3.
- **FR-R03G0701-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash (every ring's height, jet outward) of a board, and a digest of the judgements of every reachable board
  of a small fixed level, MUST hash equal on the host and both simulators.
- **FR-R03G0701-012**:
  - The target `BesselFountainCore` and its tests MUST be added to `Packages/ExperiencesRound03`.
  - Its host tests MUST run in CI with the package's existing job.
  - No app target or scheme is added, and no existing target changes behaviour. The only VisualCore public addition
    is the game-free drum-mode table (FR-R03G0701-004), with its API baseline lines, documentation and tests.

### Input schema (the stored level, proposal)

```text
schema: 1
id: "r03-g07-L001" (lowercase slug [a-z0-9-], 1…64 characters)
rings: 8 | 12 | 16 (R; ring 0 the jet, ring R the rim)
limit: 1…3 (L, the largest |level|)
pump: 1…12 (P, the largest Σ |level| over every slot)
slots: 1…4 entries, each
       { kind: "fixed" | "amplitude" | "full",
         modes: [1…5, strictly increasing] (exactly 1 entry for "fixed" and "amplitude", 2…5 for "full"),
         mode: one of modes (the start), level: −L…L (the start) }
       at least one slot not "fixed"; Σ |level| ≤ P at the start
crowns: [ { ring: 0…R, low: −12288…12288, high: low…12288 } ] (1…R+1; sorted by ring; one per ring)
lids: [ { first: 0…R, last: first…R, ceiling: −12288…12288 } ] (0…8; sorted by first, then last)
budget: 1…60 moves; hold: 6; certifiedImpossible: false (true only in negative fixtures)
```

Impossible states, each refused:

- a ring count other than 8, 12 or 16, a limit outside 1 … 3 or a pump outside 1 … 12;
- no slot or more than 4, a mode outside 1 … 5, a mode list not strictly increasing, a fixed or amplitude slot with
  other than one mode, a full slot with fewer than two, a start mode not in the list, a start level beyond ±L, no
  adjustable slot, or start levels whose Σ |level| overruns the pump;
- a crown ring outside 0 … R, a low above its high, a value outside ±12,288, two crowns on one ring, crowns out of
  order, or no crown;
- a lid ring outside 0 … R, a first ring after its last, a ceiling outside ±12,288, lids out of order, or more than 8;
- a crown on the rim that excludes 0, or a lid over the rim with a ceiling ≤ 0 (an unwinnable basin);
- more than 1,000,000 settings of the adjustable slots;
- a level whose start already satisfies the win predicate;
- an encoding that is not canonical (decoding accepts only the canonical bytes, so a level's fingerprint always
  belongs to its content).

### Key Entities

- **Level**: id, ring count, level limit, pump, slots (kind, modes, start mode, start level), crowns, lids, budget,
  hold.
- **Mode table**: the pinned integers D_R(n, k) for R ∈ {8, 12, 16}, n ∈ 1 … 5, k ∈ 0 … R.
- **State**: the level fingerprint, every slot's mode and level, the moves spent, the last tick and the status.
- **Action**: the kind (mode step, level step, undo, redo, restart or commit), the slot, the direction, the control,
  and the tick.
- **Rejection**: the reason and the cue.
- **Judgement**: every ring's height, every crown with its height and whether it is passed, every lid's touching
  rings, the pump in use, and the reason reported when not solved.

## Success Criteria *(mandatory)*

- **SC-R03G0701-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03G0701-002**: At least 14 invalid-level cases are each refused with their reason code, at least one per
  bullet of "Impossible states".
- **SC-R03G0701-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection reason at least once. 100% of rejected actions leave the fingerprint unchanged.
- **SC-R03G0701-004**: The judgements of at least 8 fixed boards equal an independent evaluation in the test. They
  cover: rising, a crown one unit short, every crown passed with a lid touched, a negative level, a fixed slot in a
  crown, a lid touched exactly at its ceiling, and ring counts 8, 12 and 16.
- **SC-R03G0701-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases, including undo from `failed`, undo from `solved` and undo of a mode step that wrapped.
- **SC-R03G0701-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 and one solved state on
  `r03-g07-fx-small`, with shortest 4 and one solved state on counterexample 3's basin, and rejects 1 witness that does
  not raise the fountain.
- **SC-R03G0701-007**: On counterexample 2's basin, an exhaustive `ProductSearch` over its two adjustable slots, using
  the prefix judgement, finishes with 0 solutions and a refutation that `RefutationChecker` accepts; all 195 mode-table
  entries (5 × 9 + 5 × 13 + 5 × 17) equal the power-series recomputation; the readout hash and the judgement digest of
  `r03-g07-fx-small` (63 boards) are equal on 3 of 3 platforms.
- **SC-R03G0701-008**:
  - The new target's host tests run in CI.
  - The VisualCore API baseline changes only by the drum-mode table's lines.
  - Every existing round-three game's tests pass with every pin unchanged.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; the kernel has no random
  source, no wall clock and no shader (GLSL portability is first tested in R03-G07-04). The tick on each action is only
  checked for monotonicity. Replays are compared by the fingerprint after each action, and the readout hash and
  judgement digest prove that the platforms agree. A shuffled action list either reproduces the same setting (steps on
  different slots commute; steps on one slot do too while no step is refused) with the same fingerprint, or is
  rejected at its first stale tick or its first refused step; it never yields a different state for the same accepted
  steps.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue (`shakeSlot`, `lockSlot`,
  `flashPump`, `flashBudget` or `none`) for later presentation.
  - `shakeSlot`: an unknown control (`unknownControl`, a slot outside the basin), a direction other than ±1
    (`badDirection`) or a level step beyond ±L (`levelLimit`);
  - `lockSlot`: a fixed slot (`fixedSlot`) or the mode dial of an amplitude slot (`modeLocked`);
  - `flashPump`: a level step over the pump (`pumpOverrun`);
  - `flashBudget`: an action over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level, nothing to undo and nothing to redo.
- **UI behaviour:** none in this feature. The basin, the revolved profile, crowns, lids, pump and status are presented
  in R03-G07-04 and later; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never
  mockups, and its concentric waves, Fourier ribbons, interference heightfield and emissive glow are code-only
  procedural art (no image, model or generated asset).
- **Limits:** 4 slots, 5 modes, L = 3, pump 12, R = 16, 17 crowns, 8 lids, budget 60. One judgement sums at most
  4 × 17 products and checks at most 17 crowns and 8 × 17 lid rings, a few hundred integer steps. |h(k)| ≤ 4 · 3 ·
  1,024 = 12,288. A basin has at most 1,000,000 settings (refused above), inside the shared `FairnessBudget.maxNodes`
  (1,000,000) for the later solver. The judgement digest of FR-R03G0701-011 enumerates every reachable board and is
  defined only for levels of at most 4,096 reachable boards, so its work is bounded too.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-06; the tests repeat that check.

1. **A passed crown is not a risen fountain (lid).** R = 8, L = 2, pump 2; one full slot with modes 1, 2, start mode 1
   level 0; crown (ring 0, 896 … 1,152); lid (rings 2 … 3, ceiling 640). One level step lifts the jet to 1,024 and
   passes the only crown, and a display that only glows crowns shows success. But mode 1 then stands at 934 and 826 on
   rings 2 and 3, through the lid. The kernel reports `blocked(.lidContact(lid: 0, ring: 2))`. The only rising setting
   of the 10 is mode 2 at level +1 (heights 1,024, 906, 592, 188, …; 592 and 188 under the lid), two moves from the
   start: mode(0, +1), level(0, +1).
2. **The pump cannot raise the jet and level the waist (impossibility certificate).** R = 8, L = 2, pump 2; slot 0
   amplitude mode 1, slot 1 amplitude mode 3, both at level 0; crowns (ring 0, 1,920 … 2,176) and (ring 4, −128 …
   128). The jet needs a total level of 2 (2,048), and within the pump only three settings reach it: levels (1, 1)
   with 321 at ring 4, (0, 2) with −730 and (2, 0) with 1,372. Every one of the 13 settings within the pump is
   refuted (the other ten miss the jet crown). A level that keeps this basin must carry `certifiedImpossible: true`;
   committing on it gives `failed(.impossible)`.
3. **The fundamental is not the tower (pump against the greedy order).** R = 12, L = 3, pump 3; slot 0 full with modes
   2, 3, 4, start mode 2 level 0; slot 1 amplitude mode 1, start level 0; crowns (ring 0, 2,944 … 3,200) and (ring 6,
   −128 … 128). A greedy player raises the simplest mode first: slot 1 to level 3 passes the jet crown (3,072) and uses
   the whole pump, but mode 1 stands at 2,058 on ring 6, and every further raising step is `pumpOverrun`. The kernel
   reports `blocked(.crownUnmet(ring: 6))`. The only rising setting of the 75 within the pump is slot 0 at mode 3,
   level +2 with slot 1 at level +1 (ring 6 at −44); mode 4 at level +2 gives 934 and fails. The fewest-move witness
   is mode(0, +1), level(0, +1), level(0, +1), level(1, +1) (4 moves).

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Bessel Fountain rules. None
exists. It never adds a second ring arithmetic, puzzle contract, product search, canonical encoding or fingerprint. It
is also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the
differences that make that impossible are:

- **Harmonic Archipelago (R03-G04),** the closest round-three game: island oscillators drive string modes
  sin(π n k / M) on straight bridges between islands, judged over 7 ticks of their breathing against waypoint spheres
  and storm capsules in 3D. Here one axisymmetric surface sums Bessel drum modes, a slot chooses a mode and a signed
  level under a shared pump, the judgement is the crest only, and the targets are height windows per ring and flat
  annular lids; nothing is a sphere, capsule or bridge.
- **Harmonic Bridges (R02-G12):** strings whose time-averaged resonance envelope must pass a solidity threshold; here
  a drum surface at its crest, signed levels and a pump.
- **Harmonic Helix (R03-G01):** phase dials of 3D spirals touching rings in order; here no phase dial, no 3D path and
  no spin.
- **Ripple Clockwork (R03-G02):** gear ratios and phases timing a particle into nodes on a clock; here nothing moves
  through time in the truth.
- **Wave Knot Keeper (R02-G03):** dragging spline control points of closed knots; here no curve is drawn by hand.
- **Prism Symphony, Color Alchemy Spires and Gradient Locksmith (R03-G03, G05, G06):** hue relations on the colour
  wheel; here the truth has no hues.

`BesselFountainCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target.
- The VisualCore API baseline (only the drum-mode table's lines added) and documented-API checks pass.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/<drum-mode table>.swift` and its tests in
  `Packages/VisualCore/Tests/VisualCoreMathTests/` (name decided at plan), with the API baseline lines in
  `docs/api/visualcore-public-api.txt`.
- `Packages/ExperiencesRound03/Package.swift`: targets `BesselFountainCore` and `BesselFountainCoreTests` added.
- `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainBasin.swift`: heights, crowns, lids, pump, the
  judgement and its prefix form.
- `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPlay.swift`: actions, rejections, play, undo, redo
  and restart.
- `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/BesselFountain/CoreTests/` (level, basin, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: unchanged unless the round-three host job filters by name.
- `README.md`, `Packages/VisualCore/README.md` and `docs/automatedtesting.md`: the new target, the lift and their
  tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G07 joins the six round-three
  games there. It is linked into the app only from R03-G07-10 as a candidate and integrated at X-R03-G07.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Heights are readable as numbers and crowns and lids as text; colour alone is never required.
- The mode table, fixture and counterexample values are proposals checked by an enumeration outside the repository;
  the tests that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they lifted or used, all committed and tested:
  Color Alchemy Spires (integrated at X-R03-G05; it used `ProductSearch` and `RefutationChecker` at R03-G05-02 and
  lifted `PuzzleExperienceCore` at R03-G05-08) and Gradient Locksmith (integrated at X-R03-G06 on 2026-12-06; it
  lifted `CanonicalJSON` and forwarded its id check to `CurriculumText.isSlug` at R03-G06-01).
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 7493–8557: the design (sections 1–6, lines 7496–7568), the prompts
    (from line 7569), the level manifest (8310–8413), the acceptance scenarios (8414–8497) and the fault-injection
    matrix (8498–8550); assertion outline lines 27910–27939.
  - `docs/catalog/experience-catalog.json`: R03-G07 (golden seed `0959d641f3bd`).
  - Auto-Creator.md section 9.1, the R03-G07 card.
