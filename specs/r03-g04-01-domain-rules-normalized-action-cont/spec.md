# Feature Specification: R03-G04-01 — Harmonic Archipelago: domain rules and normalized action contract

**Feature Branch**: `r03-g04-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-01 (migration ledger, game feature of experience R03-G04) · FR-R03G0401-###,
SC-R03G0401-###, T-R03G0401-###

**Input**: the archived R03-G04-01 `/speckit-specify` prompt (round3.md 5.4.7, line 4379), with the canonical overrides
of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures
and win predicates; no renderer-owned truth" for Harmonic Archipelago ("Tune waves across floating islands to build
temporary bridges").

Canonical overrides:

- **Packaging (ADR-0009).** Harmonic Archipelago is experience R03-G04 (`r03-g04.harmonic-archipelago`, premium)
  inside the one VisualCore app.
  - The source's `Apps/HarmonicArchipelago` and `Packages/GameModules/HarmonicArchipelagoCore` become the experience
    module `Packages/ExperiencesRound03/HarmonicArchipelago` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `HarmonicArchipelagoCore` with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G04 and its gate X-R03-G04.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's candidate bundle identifier and price are superseded. Entitlement comes from the shared purchase
    controller (premium, UA-F08).
- **Superseded parts of the source prompt.** The price and "no IAP" are superseded, and so are the Round 3 lock and the
  per-round device campaign (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic).
  **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G04`): 10 worlds of 10 levels, tiers 1 … 10, each with a
  seed and a "harmonic field config" index. The source caps solver depth per world (14, 18, … 50 moves) and the number
  of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are
  R03-G04-02 and R03-G04-03. This feature defines the state, actions and predicates those levels use.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** The source's state model
  ("u(t) = Σ A_i sin(ω_i t + φ_i) and 3D path sampling; quantize ω_i ratios and phases") is the R03-F03 harmonic
  kernel that Harmonic Helix (R03-G01) already uses (`HarmonicKernel`, integer CORDIC, 65,536 phase units). The win
  predicate ("a sampled curve must visit target waypoints in order while avoiding forbidden volumes") is the one that
  Harmonic Helix judges today inside its own Core. Two pieces are therefore proposed for VisualCore, not for this
  game's Core:
  - a game-free **course judgement** of an integer polyline: the ordered waypoint passes (strictly increasing entry
    segments, "uncertain" never passes) and the first contact with a capsule ("uncertain" always touches), on the
    existing `SegmentDistance` verdicts (working name `PolylineCourse`). Harmonic Helix adopts it with its judgement,
    trace hash and every pin unchanged.
  - a **standing mode**: the term A · sin(π n s) · cos(θ) of a string pinned at both ends, written exactly as two
    kernel terms (working name `StandingMode`).
  Only the islands, bridges, coupling and play of Harmonic Archipelago live in the game's Core.
- **Shared features used.** R03-F03 (`HarmonicKernel`), the segment verdicts (`SegmentDistance`, `Segment3`), R03-F07
  (`LevelPipeline` and the R02-F23 puzzle contract `PuzzleRules`, so R03-G04-02 can certify levels) and `StableHash`
  (fingerprints).
- **Model.** R03-G01-01 (Harmonic Helix), R03-G02-01 (Ripple Clockwork) and R03-G03-01 (Prism Symphony) set the pattern
  followed here: stored form, records, refusals, undo by snapshot and the plan-then-commit shape. Harmonic Archipelago
  shares no game type with them (see "Rejection as a duplicate").

## Product meaning

Floating islands hang in the sky. Between pairs of islands stretch bridges of glowing wave membrane: each bridge is a
string pinned at its two island anchors, and its walkway rises and falls along the span as a standing wave. Each
island carries an oscillator, a mode number (how many half-waves span a bridge) and a phase, and that oscillator
drives every bridge that touches the island. Some bridges also carry fixed modes of their own.

The player tunes the adjustable islands: their mode numbers (from an allowed list, "quantized ω ratios") and their
phases (in fixed steps). Tuning one island retunes all of its bridges at once. Each bridge must pass its stepping
stones (waypoint spheres) in order from its first island to its second, must not touch a forbidden volume (storm
capsules) and must not come too close to another bridge. The membranes breathe slowly with the level's clock; the
level is solved when every bridge holds for 7 consecutive fixed ticks.

The truth is CPU integer arithmetic. The renderer only portrays snapshots.

## Clarifications

### Session 2026-12-04

Answered autonomously under the owner's standing delegation, taking the safest well-supported option each time, as in
R03-G01-01 … R03-G03-01. Facts checked read-only in committed code: `HarmonicKernel.sum(_:tick:)` computes
Σ amplitude · sin(2π · (frequency · tick + phase) / 65,536) in Q30 with frequencies 0 … 1,024 and at most 8 terms;
`SegmentDistance` gives squared distances, a bound and an inside/outside/uncertain verdict over `Segment3`
(coordinates within 1,000,000); Harmonic Helix's ordered-ring and capsule rules live in
`HarmonicHelixField.judgeTick`, not in VisualCore; `PuzzleRules` has `rulesID`, `moves(in:)`,
`apply(_:to:) -> State?` and `isSolved(_:)`.

- Q: What exactly is a bridge, and what is the "wave"? → A: A bridge joins two different islands, anchor P (first)
  and anchor Q (second), with M segments, M one of 8, 16 or 32 (so M + 1 samples). Sample k at tick t is the base point
  P + (Q − P) · k / M (rounded half away from zero per axis) raised by the vertical displacement
  w(k, t) = Σ over its modes of A · sin(π n k / M) · cos(θ + n · Ω · t). The modes are the first island's oscillator,
  the second island's oscillator and up to two fixed modes of the bridge. Every mode vanishes at k = 0 and k = M, and
  samples 0 and M are the anchors themselves, so the walkway always meets both islands.
  - Rejected: free travelling waves (the walkway would leave the islands); lateral displacement as well (two axes
    double the search for no new idea; the source's "3D path" is the span in 3D plus the vertical wave).
- Q: How is the standing mode exact? → A: A · sin(π n k / M) · cos(θ) = (A/2) · sin(πnk/M + θ) + (A/2) · sin(πnk/M − θ).
  In kernel terms that is two harmonics of frequency n, amplitude A/2 and phases θ and 65,536 − θ, evaluated at kernel
  tick k · 32,768 / M (exact, because M divides 32,768). Amplitudes are even. The sum is rounded half away from zero
  from Q30 to grid units, as Harmonic Helix does. Four modes make eight kernel terms, the kernel's maximum.
- Q: What does the player change, and what does a move cost? → A: An adjustable island has a sorted list of allowed
  mode numbers (2 … 8 distinct values in 1 … 8) with a current index, and a phase of S steps (S one of 4, 8 or 16;
  phase = step · 65,536 / S). Tuning the mode ±1 or the phase ±1 wraps round its list or ring; setting either to an
  index or step is direct. Each costs 1 move; undo, redo, restart and commit are free. A fixed island has one mode,
  one phase and no control.
  - A commit that solves sets `solved`; one that does not sets `blocked(reason)` while moves remain and
    `failed(.noMovesLeft)` when none remain.
  - A level may carry `certifiedImpossible: true` only in negative fixtures; committing on it fails with `.impossible`.
  - Rejected: continuous phase or frequency (no exact equality; the source asks to quantize ω ratios and phases).
- Q: What does "held for 7 fixed ticks" mean, and what is Ω? → A: Ω is the level's drift, 0 … 512 phase units per
  tick (tick Δt = 1/120 s). The judgement evaluates the setting at ticks t = 0 … 6 of the membrane clock; it is
  solved only when all 7 ticks are satisfied. The clock is a property of the level, never of the commit's tick, so a
  solved setting stays solved until the next action.
  - Rejected: making the player wait 7 ticks before a commit counts (an artificial wait timer, which the source
    forbids).
- Q: When does a bridge pass a stone, touch a volume or come too close to another bridge? → A: On the segments of its
  samples, never on the samples alone. A stone (sphere, centre and radius) is passed when some segment's verdict is
  inside; "uncertain" does not pass. The stones of a bridge are in order when every stone passes and the first entry
  segments strictly increase. A volume (capsule, axis and radius) is touched when some segment's verdict is inside or
  uncertain. Two bridges are too close when a segment of one and a segment of the other are within the level's
  clearance (inside or uncertain); bridges that share an island are exempt for the two segments at each end on that
  island.
- Q: When a commit does not solve, which reason is reported? → A: At the first unsatisfied tick: the first bridge
  whose stones are not passed in order (`missedStone(bridge, stone)`), else the first volume contact
  (`touchedVolume(bridge, volume)`), else the first close pair (`crossing(first, second)`), each in level order. One
  reason only, chosen deterministically; the judgement still carries every fact of that tick.
- Q: What are the puzzle contract's state and moves? → A: The `PuzzleRules` state is, per adjustable island, its mode
  index and phase step; moves are every adjustable island's mode −1, mode +1, phase −1 and phase +1, in island order,
  always listed; `apply` never refuses (lists and rings wrap). The move budget is not part of the puzzle state.
- Q: Which parts of the archived clarify list (camera, gesture timing, geometry, shading, persistence, catalog,
  fallback paths, resource caps) does this feature decide? → A: Only the stored level schema (schema 1, canonical
  JSON). The rest belongs to later R03-G04 features (levels 02–03, renderer 04–05, controls 06, persistence 08,
  packaging 10).

Second pass (`/speckit-clarify`, 2026-12-04), after reading the public signatures: `HarmonicKernel.sum(_:tick:)`
(throws `HarmonicError`; frequency 0 … 1,024, phase 0 … 65,535, at most 8 terms, Q30 result), `Segment3.init(_:_:)`
(throws beyond ±1,000,000), `SegmentDistance.squared(point:segment:)`, `squared(_:_:)`, `bound(_:...)` and
`verdict(distanceSquared:radius:bound:) -> ContactVerdict`, `HarmonicHelixField.judge(_:steps:)` with its private
ring-entry and capsule-contact helpers, and `PuzzleRules` (`rulesID`, `moves(in:)`, `apply(_:to:) -> State?`,
`isSolved(_:)`).

- Q: What shape does the shared course judgement take? → A: A pure value-level judge in `VisualCoreMath` over an
  integer polyline (its whole-number points as `Segment3`s): for ordered spheres it gives each sphere's first entry
  segment (inside only) and whether the entries strictly increase; for capsules it gives the first contact (segment,
  then capsule, inside or uncertain); for two polylines and a clearance it gives the first close segment pair (inside
  or uncertain), with a number of exempt segments at either end of each. Inputs are checked on load, so the judge never
  throws. It is exactly Harmonic Helix's rule, which adopts it unchanged.
  - Rejected: a general collision world with broad phases (more than any catalogue game needs); keeping the rule in
    each game (Helix and this game would hold the same lines).
- Q: How is an island's oscillator oriented on each of its bridges? → A: From that island's own end: on a bridge from
  island i to island j, i's mode uses position k and j's mode uses M − k. An island therefore drives each of its
  bridges the same way whichever direction the bridge is stored in. Fixed modes of a bridge use k.
  - Rejected: always measuring from `from` (reversing a stored bridge would change the puzzle).
- Q: Which point type do samples, anchors and stones use? → A: The grid point of Harmonic Helix and Ripple Clockwork,
  which both declare word for word (integer x, y, z in grid units), lifted once into `VisualCoreMath` as `GridPoint`.
  Both games drop their copies and use it with every stored byte, fingerprint and digest unchanged (same coding keys).
  - Rejected: a third copy in this game (the owner's reuse ruling).
- Q: How exactly is the clearance test done, and which pair is reported? → A: For every pair of bridges i < j in level
  order, every segment of i against every segment of j in segment order, with the segment-to-segment verdict at the
  clearance radius; the first inside or uncertain pair is reported as `crossing(i, j)`. A clearance of 0 skips the
  test. When the two bridges share an island, the two segments at that island's end of each are exempt.
  - Rejected: sample-to-sample distance (misses crossings between samples).
- Q: How do the clock, the phase and a mode's amplitude combine at tick t? → A: A mode of number n, amplitude A and
  phase θ (for an island: phase + step · 65,536 / steps) at tick t has θ_t = (θ + n · Ω · t) mod 65,536, and enters
  the kernel as two terms of frequency n and amplitude A / 2 at phases θ_t and (65,536 − θ_t) mod 65,536. The
  judgement runs t = 0 … 6 and stops at the first unsatisfied tick; that tick is reported with its reason.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned state that loads the same everywhere (Priority: P1)

A level is stored as versioned data. It holds:

- the islands, each with an anchor point and an oscillator (fixed: one mode and one phase; adjustable: an allowed
  mode list with a start index, a phase step count and a start step) and an amplitude;
- the bridges, each joining two islands with a segment count and up to two fixed modes;
- the stepping stones of each bridge, in order;
- the forbidden volumes and the bridge clearance;
- the drift Ω, the move budget and the hold length (7).

Loading a level and reading back its canonical form gives the same bytes and the same fingerprint on every platform.

**Independent Test**: a fixed level round-trips through encode and decode byte for byte, and its fingerprint equals a
pinned value on the host and both simulators. A level with any field out of range is refused, and the refusal names
that field.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded, decoded and encoded again, **Then** the bytes are equal and the
   fingerprints match.
2. **Given** a level with a mode number of 0 or 9, an odd amplitude, a bridge from an island to itself, a segment
   count of 12, or a stone radius ≤ 0, **Then** loading is refused with a typed error and a reason code.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

Every input becomes a `HarmonicArchipelagoAction`: tune island *i*'s mode by ±1, tune its phase by ±1, set its mode
index, set its phase step, undo, redo, restart or commit. Each action carries a stable control id and the tick it was
made on. An illegal action is rejected with a typed reason and a visual cue, and the state is unchanged. The illegal
cases are:

- an unknown control, or a fixed island;
- a mode index or phase step outside the island's list or ring, or a tuning amount other than ±1;
- an action after the level has ended;
- an action over budget;
- a stale tick.

**Independent Test**: a fixed script of actions produces a fixed sequence of states and rejections. Every rejected
action leaves the state fingerprint unchanged and gives the expected reason.

**Acceptance Scenarios**:

1. **Given** an island with allowed modes [1, 3, 5] at index 2, **When** the player tunes its mode +1, **Then** it
   wraps to index 0 (mode 1). A "set" to mode index 3 is rejected with `indexOutOfRange`.
2. **Given** an island with 8 phase steps at step 7, **When** the player tunes its phase +1, **Then** it wraps to
   step 0; a "set" to step 8 is rejected with `stepOutOfRange`.
3. **Given** a fixed island, **When** the player tunes it, **Then** the action is rejected with `fixedIsland`.
4. **Given** a budget of 14 moves with 14 spent, **When** the player tunes an island, **Then** the action is rejected
   with `budgetExhausted`. Undo and restart still work.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The level is won when, at each of the ticks 0 … 6, every bridge passes its stones in order, no bridge touches a
forbidden volume, and no two bridges come within the clearance. Every sample is an exact integer, and every contact
test uses the shared verdict, where "uncertain" always counts against the player.

**Independent Test**: fixed settings are each judged against an independent evaluation in the test (every sample
recomputed from the modes in exact rational arithmetic over the kernel's sine values, every contact re-tested by
brute-force segment distance):

- one that wins;
- one that misses a stone by one phase step;
- one that passes every stone but out of order;
- one that grazes a volume (an uncertain verdict, judged a contact);
- one whose bridges cross within the clearance;
- one that wins at tick 0 but fails at tick 4 because of the drift.

**Acceptance Scenarios**:

1. **Given** the islands at the level's witness setting, **When** the player commits, **Then** the result is `solved`
   with every bridge's stone passes reported.
2. **Given** a setting whose walkways pass every stone at tick 0 but touch a storm volume at tick 3, **Then** the
   result is `blocked(.touchedVolume)` reported at tick 3, never `solved`.

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

The level reports `failed` with a reason in two cases:

- a commit that does not win when no moves remain;
- an impossible state certificate (no island setting can satisfy the bridges), when the level carries one.

An action over budget is rejected, not failed. Undo restores the exact previous state, including the moves spent. Undo
also works from `failed`. Restart returns to the level's start.

**Independent Test**: a scripted sequence reaches `failed`, then undo returns the exact earlier fingerprint, and
restart returns the start fingerprint. A failure never changes the stored level.

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the R03-F07 pipeline and its validator can generate and certify
Harmonic Archipelago levels in R03-G04-02.

- The moves are the island tunings of ±1, always listed in the same order (adjustable islands in level order; for
  each, mode −1, mode +1, phase −1, phase +1).
- The solved state is the win predicate.
- `rulesID` is `r03-g04-harmonic-archipelago`.

**Independent Test**: on a small fixed level, `PuzzleValidator.certify` with a known 3-move solution reports `valid`,
with shortest length 3.

### Edge Cases

- **Phase wrap:** θ + n · Ω · t is taken modulo 65,536 in integers; no phase leaves 0 … 65,535 and no drift
  accumulates.
- **Mode and phase wrap:** tuning +1 from the last allowed mode returns to the first; −1 from step 0 goes to step
  S − 1.
- **Pinned ends:** samples 0 and M are the two anchors by definition (their displacement is taken as 0, not computed),
  so the walkway meets its islands exactly even where the kernel's two terms differ by a rounding unit; the test of
  SC-R03G0401-007 shows how far the computed value at the ends is from 0.
- **Grazing contact (source numeric risk "aliased camera under grazing views"):** an uncertain verdict counts as
  touching a volume and as not passing a stone, so a near miss is always decided against the player and never by a
  frame.
- **Two stones on one segment:** when the first entry segments of consecutive stones are equal, the entries do not
  strictly increase and the bridge misses the later stone in order (`missedStone(bridge, later stone)`), so a single
  straight step can never claim two stepping stones at once.
- **Tunnelling between samples:** contact is tested on segments, not samples, so a thin volume between two samples is
  still found.
- **Singular derivative (source numeric risk):** the truth never differentiates the curve; tangents and ribbons are
  the renderer's (R03-G04-04), so a flat or cusped walkway cannot fail the judgement.
- **Two bridges on one island:** their first or last two segments at that island are exempt from the clearance test,
  so the shared anchor itself is never a crossing.
- **Reversed bridge:** storing a bridge from j to i instead of i to j gives the same samples in reverse order, because
  each island's mode is measured from its own end; the fixed modes are then stored mirrored by the level's author.
- **Too many elements:** more than 8 islands, 8 bridges, 6 stones on one bridge, 24 stones in all or 16 volumes is
  refused on load.
- **Stale actions:** an action whose tick is older than the last applied action is rejected (`staleTick`). Equal ticks
  are allowed. Rejections are part of a replay and reproduce the same fingerprint and reason.
- **Ended level:** after `solved` or `failed` a tuning, set or commit is rejected with `levelEnded`; undo, redo and
  restart still work (undo from `solved` returns to the setting before the solving commit).
- **Accessibility:** this kernel has no UI. Its status values (solved, blocked and failed, each with a reason) and each
  island's mode and phase are text-describable for later features ("mode 3, phase 5 of 8").

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0401-001**: A level MUST be versioned, integer-only data holding the islands (anchor, amplitude and a fixed
  or adjustable oscillator), the bridges (two islands, segment count, fixed modes), the ordered stones per bridge, the
  forbidden volumes, the clearance, the drift, the move budget and the hold length (7), within the limits of the input
  schema.
- **FR-R03G0401-002**: A level's canonical encoding MUST be deterministic: sorted keys, LF line endings, integers only.
  Its fingerprint is the SHA-256 of that encoding (`StableHash`).
- **FR-R03G0401-003**: Loading MUST refuse invalid data with a typed error and a reason code (`r3-g04.*`), naming the
  first bad field in a stated order.
- **FR-R03G0401-004**: A shared, game-free standing mode in `VisualCoreMath` MUST give A · sin(π n k / M) · cos(θ) as
  two `HarmonicKernel` terms at kernel tick k · 32,768 / M (clarification 2), exact on every platform, with `///` docs,
  an API baseline update and its own tests.
- **FR-R03G0401-005**: A shared, game-free course judgement in `VisualCoreMath` MUST judge an integer polyline against
  ordered spheres (first entry segment per sphere, strictly increasing, "uncertain" not passing) and capsules (first
  contact, "uncertain" touching), and two polylines against a clearance with exempt end segments (first close pair),
  with the existing `SegmentDistance` verdicts. The grid point that Harmonic Helix and Ripple Clockwork each declare
  MUST move into `VisualCoreMath` as `GridPoint`, with the integer division rounded half away from zero that Helix
  uses for Q30 sums and means (analysis A1). Harmonic Helix MUST adopt the course judgement, and both games the
  grid point, with every stored byte, judgement, trace hash, digest and pin unchanged (second pass, clarifications
  1 and 3).
- **FR-R03G0401-006**: The samples of each bridge at each tick MUST be computed as in clarification 1: the rounded base
  line plus the sum of its modes (its two islands' oscillators, each measured from its own island's end, and its fixed
  modes), rounded half away from zero from Q30 to grid units (second pass, clarifications 2 and 5).
- **FR-R03G0401-007**: The win predicate MUST hold when, at every tick 0 … 6, every bridge passes its stones in order,
  touches no volume and keeps the clearance from every other bridge (shared-island end segments exempt). It depends
  only on the island settings and the level, never on the commit tick. A non-solving judgement names one reason, in
  the order of clarification 6, and the tick at which it was found.
- **FR-R03G0401-008**: Actions MUST be normalized into `HarmonicArchipelagoAction` (tune mode, tune phase, set mode,
  set phase, undo, redo, restart, commit, with a control id and a tick) and validated in the order: level ended, stale
  tick, control id, fixed island, amount, range, budget. Rejection returns `ActionRejected(reason, cue)` and leaves the
  state unchanged. Undo and redo with nothing to undo or redo are rejected (`nothingToUndo`, `nothingToRedo`); a set
  to the current value costs 1 move.
- **FR-R03G0401-009**: Play MUST provide undo and redo by snapshot (moves spent included), restart, and the result
  states `playing`, `solved`, `blocked(reason)` and `failed(reason)`.
- **FR-R03G0401-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g04-harmonic-archipelago`, moves of
  mode ±1 and phase ±1 per adjustable island in a fixed order, and solved equal to the win predicate.
  `PuzzleValidator.certify` MUST certify a small fixed level.
- **FR-R03G0401-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a trace
  hash of every sample of a setting, and a digest of the judgements of every setting of a small fixed level, MUST hash
  equal on the host and both simulators.
- **FR-R03G0401-012**:
  - The target `HarmonicArchipelagoCore` and its tests MUST be added to `Packages/ExperiencesRound03`.
  - Its host tests MUST run in CI with the package's existing job.
  - No app target or scheme is added, and no existing target changes behaviour.

### Input schema (the stored level, proposal)

```text
schema: 1
id: "r03-g04-L001" (lowercase slug)
islands: [ { anchor: [x, y, z] (|x|, |y| ≤ 200,000; 0 ≤ z ≤ 400,000),
             amplitude: even, 2 … 32,768,
             modes: sorted distinct 1…8 (1 entry = fixed mode, 2…8 = adjustable), startMode: index into modes,
             steps: 1 (fixed phase) or 4 | 8 | 16, startStep: 0…steps−1, phase: 0…65,535 (offset of step 0) } ]
         (2…8; at least one adjustable: more than one mode or more than one step)
bridges: [ { from: island, to: island (different; each unordered pair at most once), segments: 8 | 16 | 32,
             fixed: [ { mode: 1…8, amplitude: even 2…32,768, phase: 0…65,535 } ] (0…2) } ] (1…8)
stones: [ { bridge, order (0…5, contiguous per bridge), centre: [x, y, z], radius: 1…100,000 } ] (0…24)
volumes: [ { a: [x, y, z], b: [x, y, z], radius: 1…100,000 } ] (0…16; a = b is a sphere)
clearance: 0…100,000 (0 = bridges may meet); drift: 0…512 phase units per tick
budget: 1…50 moves; hold: 7; certifiedImpossible: false (true only in negative fixtures)
```

Every coordinate of every sample stays within ±1,000,000 (the `Segment3` range): anchors are bounded as above and a
bridge's displacement is at most the sum of its four amplitudes, 4 · 32,768 = 131,072 grid units.

Impossible states, each refused:

- a bridge from an island to itself, to a missing island, or repeating a pair of islands;
- a mode of 0 or ≥ 9, an unsorted or repeated mode list, a start outside it, a step count other than 1, 4, 8 or 16,
  or a start step outside it;
- an odd or out-of-range amplitude;
- a level with no adjustable island;
- a stone order that skips or repeats on its bridge, a stone on a missing bridge, a radius ≤ 0;
- a volume with a radius ≤ 0;
- an encoding whose fingerprint differs from its content.

### Key Entities

- **Level**: id, islands, bridges, stones, volumes, clearance, drift, budget, hold.
- **State**: the level fingerprint, each island's mode index and phase step, the moves spent, the last tick and the
  status.
- **Action**: the kind (tune mode, tune phase, set mode, set phase, undo, redo, restart or commit), the control, the
  amount, and the tick.
- **Rejection**: the reason and the cue.
- **Judgement**: the first unsatisfied tick (or none), and for that tick each bridge's stone passes with entry
  segments, the first volume contact and the first close pair, if any; the satisfied tick count 0 … 7.

## Success Criteria *(mandatory)*

- **SC-R03G0401-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03G0401-002**: At least 12 invalid-level cases are each refused with their reason code.
- **SC-R03G0401-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections. 100% of
  rejected actions leave the fingerprint unchanged.
- **SC-R03G0401-004**: The judgements of at least 8 fixed settings equal an independent evaluation in the test. They
  cover: win, stone miss by one phase step, stones out of order, grazing (uncertain) volume contact, bridge crossing,
  a shared-island exemption, a drift failure at a later tick, and a mode change that retunes two bridges at once.
- **SC-R03G0401-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases, including undo from `failed`.
- **SC-R03G0401-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 on the fixed small level, and rejects
  1 level whose witness does not solve.
- **SC-R03G0401-007**: The standing mode equals an independent evaluation at every k of M = 8, 16 and 32 for modes
  1 … 8 at 16 phases, within the kernel's error bound; the course judgement passes its own tests; the sample trace hash
  and the judgement digest of the small level are equal on 3 of 3 platforms.
- **SC-R03G0401-008**:
  - The new target's host tests run in CI.
  - Harmonic Helix's tests pass unchanged on the shared course judgement and grid point, and Ripple Clockwork's on the
    shared grid point (every pin, digest and trace hash equal).
  - The VisualCore API baseline changes only by the new standing-mode, course and grid-point declarations.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; the kernel has no random
  source, no wall clock and no shader (GLSL portability is first tested in R03-G04-04). The membrane clock is the
  level's own ticks 0 … 6, and the tick on each action is only checked for monotonicity. Replays are compared by the
  fingerprint after each action, and the trace hash and judgement digest prove that the platforms agree.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue (`shakeIsland`,
  `lockIsland`, `flashBudget` or `none`) for later presentation.
- **UI behaviour:** none in this feature. Islands, bridges, stones, volumes and status are presented in R03-G04-04 and
  later; the renderer draws the GL renderer's own screenshots there, never mockups.
- **Limits:** 8 islands, 8 bridges of at most 32 segments, 24 stones, 16 volumes. One tick of one judgement evaluates
  at most 8 · 33 samples of 8 kernel terms, 8 · 32 · (6 + 16) segment verdicts and 28 · 32 · 32 bridge-pair verdicts
  (about 34,000 in all); a judgement is at most 7 ticks and stops at the first unsatisfied one. The time is measured,
  not asserted. The judgement digest of FR-R03G0401-011 enumerates every setting and is defined only for levels of at
  most 4,096 settings, so its work is bounded too.

## Counterexamples (real cases the rules must catch)

1. **Phase as a floating-point angle.** A walkway's phase θ + n · Ω · t computed in radians drifts by rounding after
   many ticks, so a stone pass that holds at tick 6 on one platform misses on another. Phases are integers modulo
   65,536 and sines come from the integer kernel, so every platform gives the same samples.
2. **Sampling points instead of segments.** A storm capsule of radius 500 sits between samples 7 and 8 of a 32-segment
   bridge whose samples are 4,000 units apart; a sample-only test reports no contact and the player walks through the
   storm. The segment-to-capsule verdict reports the contact.
3. **The renderer as judge.** Bloom widens a walkway so that it seems to touch a stepping stone, and the eye accepts the
   bridge, but the CPU verdict for that stone is uncertain. The win is decided only by the CPU predicate, so the level
   is `blocked(.missedStone)`, never solved.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Harmonic Archipelago rules. None
exists. It never adds a second harmonic kernel, segment verdict, puzzle contract or fingerprint, and it does not copy
Harmonic Helix's ring and capsule judgement: that judgement moves once into VisualCore and both games use it. It is
distinct from:

- Harmonic Helix (R03-G01): independent spirals around one axis, tuned by per-harmonic phase dials; here bridges are
  standing waves pinned between islands, tuned by island oscillators (mode number and phase) that couple every bridge
  of an island, and bridges must also keep clear of each other;
- Ripple Clockwork (R03-G02): circular ripples timed so particles hit target nodes at exact times; here nothing is
  timed to a node and the truth is the walkway curve;
- Prism Symphony (R03-G03): discrete hues in Z_12 and chord sets, with no geometry in the truth;
- Lissajous Labyrinth and Wave Knot Keeper (R02-G02, G03): one point tracing a path of two coupled frequencies, or
  one closed knot to untie; here a graph of curves is coupled through shared island oscillators.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core and of the shared pieces (fingerprints,
  trace hash and judgement digest on both runtimes), each with run-check evidence.
- Harmonic Helix's and Ripple Clockwork's host and simulator tests pass on the shared pieces with every pin unchanged.
- CI runs the new target.
- The VisualCore API baseline and documented-API checks pass.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- A shared standing-mode source and a shared course-judgement source in `VisualCoreMath`, with their tests and README
  rows (names chosen by the plan).
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixField.swift`: its ring and capsule rules replaced by the
  shared course judgement (adoption; no change of behaviour).
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixLevel.swift` and
  `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkLevel.swift`: their `GridPoint` copies removed in
  favour of the shared one (adoption; same coding keys).
- `Packages/ExperiencesRound03/Package.swift`: targets `HarmonicArchipelagoCore` and `HarmonicArchipelagoCoreTests`
  added.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoField.swift`: bridge samples, the course
  tests per bridge, the clearance test and the judgement.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoPuzzle.swift`: the `PuzzleRules`
  conformance.
- Tests in `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/`.
- `.github/workflows/ci.yml`: unchanged unless the round-three host job filters by name.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G04 joins Harmonic Helix,
  Ripple Clockwork and Prism Symphony there. It is linked into the app only from R03-G04-10 as a candidate and
  integrated at X-R03-G04.
- Mode numbers and phase steps are readable as numbers and later as shapes; colour alone is never required.
- The traceability to the two prior completions (Harmonic Helix and Prism Symphony at X-R03-G01 and X-R03-G03) is the
  reuse of the harmonic kernel, the segment verdicts, the puzzle contract and the stored-level conventions, all
  committed and tested.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 4301–5362: the design, the level manifest, the scenarios and the
    prompts.
  - `docs/catalog/experience-catalog.json`: R03-G04 (golden seed `8d4a4d38325e`).
  - Auto-Creator.md section 9.1, the R03-G04 card.
