# Feature Specification: R03-G02-01 — Ripple Clockwork: domain rules and normalized action contract

**Feature Branch**: `r03-g02-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-01 (migration ledger, game feature of experience R03-G02) · FR-R03G0201-###,
SC-R03G0201-###, T-R03G0201-###

**Input**: the archived R03-G02-01 `/speckit-specify` prompt (round3.md 5.2.7, line 2249), with the canonical overrides
of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures
and win predicates; no renderer-owned truth" for Ripple Clockwork ("Synchronize circular waves so particles hit target
nodes at exact times").

Canonical overrides:

- **Packaging (ADR-0009).** Ripple Clockwork is experience R03-G02 (`r03-g02.ripple-clockwork`, premium) inside the
  one VisualCore app.
  - The source's `Apps/RippleClockwork` and `Packages/GameModules/RippleClockworkCore` become the experience module
    `Packages/ExperiencesRound03/RippleClockwork` in the existing package `Packages/ExperiencesRound03` (created by
    R03-G01-01).
  - This feature adds the game's pure Core target `RippleClockworkCore` with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G02 and its gate X-R03-G02.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's candidate bundle identifier and price ($2.99) are superseded. Entitlement comes from the shared
    purchase controller (premium, UA-F08).
- **Superseded parts of the source prompt.** The price and "no IAP" are superseded, and so are the Round 3 lock and the
  per-round device campaign (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic).
  **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G02`): 10 worlds of 10 levels, tiers 1 … 10, each with a
  seed and a "harmonic field config" index. The source caps solver depth per world (14, 18, … 50 moves) and the number
  of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are
  R03-G02-02 and R03-G02-03. This feature defines the state, actions and predicates those levels use.
- **Shared features used.**
  - R03-F03 (`HarmonicKernel`: exact integer harmonic sums; `SegmentDistance`: swept-segment distances with an error
    bound and an `uncertain` verdict).
  - R03-F07 (`LevelPipeline` and the R02-F23 puzzle contract `PuzzleRules`: the kernel is a puzzle contract, so
    R03-G02-02 can certify levels).
  - R03-F04, F05, F06 and F08 serve the renderer and controls of later features, not this kernel.
- **Model.** R03-G01-01 (Harmonic Helix) sets the pattern followed here: stored form, records, refusals, undo by
  snapshot and the plan-then-commit shape. Ripple Clockwork shares no game type with it (see "Rejection as a
  duplicate").

## Product meaning

Floating gear rings turn around a common hub. Each gear carries one circular wave: a point that circles at the gear's
radius, tilted out of the floor plane by the gear's lift, at a whole-number speed ratio and a phase. A glowing particle
rides the sum of all the gears' circles, so it traces a closed three-dimensional rosette (an epicycle curve) once
every clock cycle of 512 ticks.

Target nodes float in the scene, each with a scheduled time on the clock face. The player turns phase dials and shifts
gear ratios so that the particle sits inside every node at that node's time, and stays there for 5 ticks, in the
nodes' order around the clock, while its whole path keeps clear of forbidden gear teeth. When that holds, the clock
"chimes" and the level is solved.

The truth is CPU integer arithmetic. The renderer only portrays snapshots.

## Clarifications

### Session 2026-12-03

Answered autonomously under the owner's standing delegation, taking the safest well-supported option each time, as in
R03-G01-01. Facts checked read-only in committed code: `HarmonicKernel.sum(_:tick:)` returns Q30 sums of
amplitude · sin(2π(frequency · tick + phase) / 65,536), with amplitudes in −32,768 … 32,768, frequencies in
0 … 1,024 and phases in 0 … 65,535; `SegmentDistance` works in `Double` on coordinates of at most 1,000,000.

- Q: What is the particle's position at a tick? → A: The sum over gears *i* of (A_i · cos θ_i, A_i · sin θ_i,
  V_i · sin θ_i), with θ_i = 2π(128 · r_i · t + φ_i) / 65,536.
  - A_i is the gear radius (1 … 32,768 grid units), V_i its lift (−32,768 … 32,768), r_i its ratio (1 … 8) and φ_i
    its phase (65,536 units per turn). Cosine is the kernel's sine with a quarter-turn (16,384) added to the phase.
  - Each axis sum is rounded half away from zero from Q30 to whole grid units (1,024 per world unit), so positions
    are integers with |x|, |y|, |z| ≤ 8 · 32,768 = 262,144.
  - Rejected: floating-point `sin` (platform-dependent); free real frequencies (the path would not close).
- Q: Why 512 ticks? → A: With kernel frequency 128 · r, gear *i* turns r_i whole times in 512 ticks (128 · r · 512 =
  65,536 · r), so the path closes exactly after one clock cycle of 512 ticks for every ratio 1 … 8. Ticks are indices
  0 … 511; at the source's fixed 1/120 s logic step one cycle lasts about 4.3 s of animation.
- Q: How is "hit a node at its time" judged? → A: Node *j* has a centre, a radius and a scheduled tick T_j. It is hit
  when the particle's position at every tick T_j, T_j + 1, … T_j + 4 (hold 5, taken modulo 512) has a squared
  distance to the centre of at most radius² — an exact integer comparison, with no error bound needed.
  - Nodes are hit in order when the scheduled ticks strictly increase with node order (checked on load).
  - Rejected: a window of "some tick near T_j" (the source asks for exact times).
- Q: How are forbidden volumes tested between ticks? → A: A forbidden volume is a capsule (segment a–b and a radius).
  The path between consecutive ticks is a curve, not a chord, so the test is adaptive:
  - for each tick, the chord to the next tick is tested against each capsule with `SegmentDistance`, its radius
    enlarged by a sagitta bound S that covers how far the curve can bow away from the chord;
  - when S exceeds a quarter of the smallest capsule radius, the tick interval is split into 2, 4 or 8 exact
    sub-ticks (kernel frequency 128 · r / 2^k at tick 2^k · t + j, still whole numbers for k ≤ 3) and the bound is
    recomputed per sub-chord;
  - an `inside` or `uncertain` verdict counts as touching; the first touch in the order tick, sub-tick, volume is
    reported.
  - Rejected: testing only the tick positions (a fast gear could pass through a thin tooth between ticks).
- Q: What can the player change, and what does a move cost? → A: An adjustable gear has a phase dial (*n* steps, *n* a
  power of two 4 … 1,024; a step adds 65,536 / *n* to φ, modulo 65,536) and, when the level allows it, a ratio
  selector (a sorted list of allowed ratios from 1 … 8).
  - Turning a dial by ±1 step, setting a dial, and shifting a ratio by one place each cost 1 move. Undo, redo,
    restart and commit are free.
  - A commit that solves sets `solved`; a commit that does not solve sets `blocked(reason)` while moves remain and
    `failed(.noMovesLeft)` when none remain.
  - A level may carry `certifiedImpossible: true` only in negative fixtures; committing on it fails with `.impossible`.
  - Rejected: charging moves for undo (against the storyboard's "a wrong action gets a preview and undo").

Second pass (`/speckit-clarify`, 2026-12-03), after reading the public signatures: `Segment3(_:_:)` throws beyond
±1,000,000; `SegmentDistance.squared(_:_:)` (segment to segment), `bound(_:)` and `verdict(distanceSquared:radius:
bound:)`; `PuzzleRules` has `rulesID`, `moves(in:)`, `apply(_:to:) -> State?` and `isSolved(_:)`.

- Q: What is the sagitta bound S, exactly? → A: An integer upper bound on how far the curve can leave the chord of
  one (sub-)tick interval of 1/2^k tick:
  S_k = ⌈10 · Σ_i (A_i + |V_i|) · r_i² / (8 · 65,536 · 4^k)⌉ + 1.
  - It follows from sagitta ≤ max|p″| · h² / 8 with |p″| ≤ Σ (A_i + |V_i|) · (π r_i / 256)² per tick², using π² < 10;
    the + 1 covers rounding each endpoint to whole grid units.
  - k is the smallest of 0 … 3 with S_k ≤ ⌊r_min / 4⌋ (r_min the smallest capsule radius); if even S_3 is larger, k
    = 3 and the bound is still added, so the test stays conservative (it can only block, never let a graze through).
  - Rejected: a floating-point bound (platform-dependent); unbounded subdivision (no fixed work limit).
- Q: When a commit does not solve, which reason is reported? → A: The first missed node in node order
  (`missedNode(order, tick)`, the first hold tick outside the node), otherwise the first volume contact
  (`touchedVolume(volume, tick, subTick)`). One reason only, chosen deterministically.
  - Rejected: a list of every reason (unbounded text for later UI; the judgement still carries all per-node facts).
- Q: What are the puzzle contract's state and moves? → A: The `PuzzleRules` state is the control settings only (dial
  steps and ratio indices); moves are every control's −1 and +1 in level order, always listed; `apply` returns nil for
  a ratio shift past an end (dials wrap). The move budget is not part of the puzzle state; the validator's fairness
  budget bounds the search length instead.
  - Rejected: dropping illegal moves from the list per state (the order would depend on the state).
- Q: Which parts of the archived clarify list (camera and gesture timing, geometry, normals, shading, persistence,
  level catalog, fallback paths, D3 resource caps) does this feature decide? → A: Only the stored level schema (schema
  1, canonical JSON). The others belong to later R03-G02 features (levels 02–03, renderer 04–05, controls 06,
  persistence 08, packaging 10) and are not decided here; the kernel exposes the 512 positions and per-node facts they
  will read.
  - Rejected: fixing a camera or mesh format in the rule kernel (renderer-owned choices in the truth layer).
- Q: Is a level without forbidden volumes or without a ratio selector valid? → A: Yes; volumes may be 0 and ratio
  selectors 0, but a level needs at least one control (a dial or a ratio selector), so every level has moves.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned state that loads the same everywhere (Priority: P1)

A level is stored as versioned data. It holds:

- the gears, each with a radius, a lift, a ratio and a phase;
- the controls: phase dials and ratio selectors, as references to gears;
- the target nodes (centre, radius, scheduled tick, order);
- the forbidden volumes (capsules);
- the move budget and the hold length (5).

Loading a level and reading back its canonical form gives the same bytes and the same fingerprint on every platform.

**Independent Test**: a fixed level round-trips through encode and decode byte for byte, and its fingerprint equals a
pinned value on the host and both simulators. A level with any field out of range is refused, and the refusal names
that field.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded, decoded and encoded again, **Then** the bytes are equal and the
   fingerprints match.
2. **Given** a level with a ratio of 0 or 9, a node radius ≤ 0, scheduled ticks that do not increase with node order,
   or a dial step count that does not divide 65,536, **Then** loading is refused with a typed error and a reason code.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

Every input becomes a `RippleClockworkAction`: turn dial *d* by ±*k* steps, set dial *d* to step *s*, shift ratio
selector *g* by ±1 place, undo, redo, restart or commit. Each action carries a stable control id and the tick it was
made on. An illegal action is rejected with a typed reason and a visual cue, and the state is unchanged. The illegal
cases are:

- an unknown control;
- a step outside the dial's range, or a ratio shift past either end of the allowed list;
- an action after the level has ended;
- an action over budget;
- a stale tick.

**Independent Test**: a fixed script of actions produces a fixed sequence of states and rejections. Every rejected
action leaves the state fingerprint unchanged and gives the expected reason.

**Acceptance Scenarios**:

1. **Given** a dial with 32 steps at step 31, **When** the player turns it +1, **Then** it wraps to step 0 (phase is
   circular). A "set" to step 32 is rejected with `stepOutOfRange`.
2. **Given** a ratio selector with allowed ratios [1, 2, 3] at ratio 3, **When** the player shifts it +1, **Then** the
   shift is rejected with `ratioOutOfRange` (ratios do not wrap; a gear ratio is not circular).
3. **Given** a budget of 14 moves with 14 spent, **When** the player turns a dial, **Then** the turn is rejected with
   `budgetExhausted`. Undo and restart still work.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The level is won when, over one clock cycle of 512 ticks:

- the particle is inside every target node at each of the node's 5 hold ticks, the nodes taken in their order;
- the particle's path never touches a forbidden volume (sub-tick adaptive test).

Contacts too close to call within `SegmentDistance`'s error bound count as touching a forbidden volume. Node hits are
exact integer comparisons. Rounding therefore never makes a level easier.

**Independent Test**: fixed configurations are each judged against an independent brute-force evaluation in the test
(dense sub-tick sampling at 1/8 tick with exact integer distances):

- one that wins;
- one that misses a node by one phase step;
- one that reaches a node one tick late (holds only 4 of 5 ticks);
- one that grazes a forbidden capsule between two ticks but not at any tick;
- one that wins with a different ratio choice.

**Acceptance Scenarios**:

1. **Given** the controls at the level's witness setting, **When** the player commits, **Then** the result is `solved`
   with every node's hold ticks reported.
2. **Given** a setting that hits every node but sweeps through a forbidden capsule between ticks *t* and *t* + 1,
   **Then** the result is `blocked(volume:tick:)`, never `solved`.

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

The level reports `failed` with a reason in two cases:

- a commit that does not win when no moves remain;
- an impossible state certificate (no control setting can satisfy the nodes), when the level carries one.

An action over budget is rejected, not failed (clarification 5). Undo restores the exact previous state, including the
moves spent. Undo also works from `failed`. Restart returns to the level's start.

**Independent Test**: a scripted sequence reaches `failed`, then undo returns the exact earlier fingerprint, and
restart returns the start fingerprint. A failure never changes the stored level.

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the R03-F07 pipeline and its validator can generate and certify
Ripple Clockwork levels in R03-G02-02.

- The moves are the dial turns of ±1 step and the ratio shifts of ±1 place, always listed in the same order (controls
  in level order; for each, −1 before +1).
- The solved state is the win predicate.
- `rulesID` is `r03-g02-ripple-clockwork`.

**Independent Test**: on a small fixed level, `PuzzleValidator.certify` with a known 3-move solution reports `valid`,
with shortest length 3.

### Edge Cases

- **Phase wrap:** a dial wraps from its last step to 0. The phase is a step times 65,536 / steps, exact when the step
  count divides 65,536; other step counts are refused.
- **Ratio ends:** a ratio selector stops at its first and last allowed ratio; a shift past either end is rejected.
- **Hold across the cycle end:** a node scheduled at tick 510 is held at ticks 510, 511, 0, 1, 2 (modulo 512). The last
  node's hold may wrap, but no two nodes' hold windows may overlap (refused on load).
- **Singular derivative (source numeric risk):** the particle's velocity can be zero at a cusp of the rosette. The
  rules never divide by the velocity or normalize a tangent; the sagitta bound uses only radii and ratios.
- **Degenerate geometry:** a gear of lift 0 circles in the floor plane; a forbidden capsule of zero length is a sphere;
  non-finite values are impossible, because everything is integer.
- **Grazing contact:** within the error bound the volume verdict is `uncertain` and counts against the player.
- **Too many elements:** more than 8 gears, 8 dials, 4 ratio selectors, 12 nodes or 16 volumes is refused on load.
- **Stale actions:** an action whose tick is older than the last applied action is rejected (`staleTick`). Equal ticks
  are allowed.
- **Accessibility:** this kernel has no UI. Its status values (solved, blocked and failed, each with a reason, and
  per-node "hit at tick t" facts) are text-describable for later features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0201-001**: A level MUST be versioned, integer-only data holding the gears (radius, lift, ratio, phase),
  the controls (phase dials and ratio selectors), the target nodes, the forbidden volumes, the move budget and the hold
  length (5), within the limits of the input schema.
- **FR-R03G0201-002**: A level's canonical encoding MUST be deterministic: sorted keys, LF line endings, integers only.
  Its fingerprint is the SHA-256 of that encoding (`StableHash`).
- **FR-R03G0201-003**: Loading MUST refuse invalid data with a typed error and a reason code (`r3-g02.*`), naming the
  first bad field in a stated order.
- **FR-R03G0201-004**: The particle's position at tick *t* (and at exact sub-ticks) MUST be computed with
  `HarmonicKernel` as the per-axis gear sums of clarification 1, rounded half away from zero to whole grid units, and
  MUST repeat exactly after 512 ticks.
- **FR-R03G0201-005**: A node test MUST decide by exact integer squared distance whether the particle is inside the
  node at each of its 5 hold ticks (modulo 512).
- **FR-R03G0201-006**: A volume test MUST decide, by the adaptive sub-tick chord test of clarification 4 with the
  integer sagitta bound S_k of the second pass, whether the path over the whole cycle comes within a capsule's radius
  plus S_k; `uncertain` counts as touching.
- **FR-R03G0201-007**: The win predicate MUST hold when every node is hit at its scheduled ticks and no volume is
  touched; it depends only on the control settings, never on the commit tick. A non-solving judgement names one
  reason: the first missed node in order, otherwise the first volume contact (second pass).
- **FR-R03G0201-008**: Actions MUST be normalized into `RippleClockworkAction` (turn, set, shift, undo, redo, restart,
  commit, with a control id and a tick) and validated in the order: level ended, stale tick, control id, amount, range,
  budget. Rejection returns `ActionRejected(reason, cue)` and leaves the state unchanged.
- **FR-R03G0201-009**: Play MUST provide undo and redo by snapshot (moves spent included), restart, and the result
  states `playing`, `solved`, `blocked(reason)` and `failed(reason)`.
- **FR-R03G0201-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g02-ripple-clockwork`, moves of ±1
  per control in a fixed order, and solved equal to the win predicate. `PuzzleValidator.certify` MUST certify a small
  fixed level.
- **FR-R03G0201-011**:
  - A replay of an action list MUST reproduce the same state fingerprints on every platform.
  - A trace of the final state's 512 particle positions MUST hash equal on the host and both simulators.
- **FR-R03G0201-012**:
  - The target `RippleClockworkCore` and its tests MUST be added to `Packages/ExperiencesRound03`.
  - Its host tests MUST run in CI with the package's existing job.
  - No app target or scheme is added, and no existing target changes behaviour.

### Input schema (the stored level, proposal)

```text
schema: 1
id: "r03-g02-L001" (lowercase slug)
gears: [ { radius: 1…32,768, lift: −32,768…32,768, ratio: 1…8, phase: 0…65,535 } ] (1…8; grid units)
dials: [ { gear: index, steps: power of two 4…1,024, start: 0…steps−1 } ] (0…8; at most one per gear)
ratios: [ { gear: index, allowed: sorted distinct 1…8 (2…8 entries), start: index into allowed } ] (0…4)
        (at least one dial or ratio selector; the gear's stored ratio and phase are ignored where a control owns them)
nodes: [ { order: 0…, centre: (x, y, z) grid units, radius: 1…262,144, tick: 0…511 } ]
       (1…12; orders 0,1,2… without gaps; ticks strictly increasing with order; hold windows disjoint mod 512)
volumes: [ { a: (x, y, z), b: (x, y, z) grid units, radius: 1…262,144 } ] (0…16)
(every stored coordinate of a node centre or capsule end within ±1,000,000 grid units, else refused with
 r3-g02.node or r3-g02.volume; analyze U1)
budget: 1…50 moves; hold: 5; certifiedImpossible: false (true only in negative fixtures)
```

Impossible states, each refused:

- a control pointing to a missing gear, or two controls of one kind on one gear;
- a dial step count that does not divide 65,536, or a start outside its range;
- a ratio list that is unsorted, repeats a ratio or leaves 1 … 8;
- node ticks that do not increase with order, or overlapping hold windows;
- an encoding whose fingerprint differs from its content.

### Key Entities

- **Level**: id, gears, dials, ratio selectors, nodes, volumes, budget, hold.
- **State**: the level fingerprint, the dial steps, the ratio indices, the moves spent, the last tick and the status.
- **Action**: the kind (turn, set, shift, undo, redo, restart or commit), the control, the amount, and the tick.
- **Rejection**: the reason and the cue.
- **Judgement**: for each node, the hold ticks inside; the first volume contact (tick, sub-tick, volume) if any.

## Success Criteria *(mandatory)*

- **SC-R03G0201-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03G0201-002**: At least 12 invalid-level cases are each refused with their reason code.
- **SC-R03G0201-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections. 100% of
  rejected actions leave the fingerprint unchanged.
- **SC-R03G0201-004**: The judgements of at least 8 fixed configurations equal an independent dense brute-force
  evaluation in the test. They cover: win, node miss by one step, one tick late, graze between ticks, graze at a tick,
  uncertain volume, hold wrapping the cycle end, and a win through a ratio shift.
- **SC-R03G0201-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases, including undo from `failed`.
- **SC-R03G0201-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 on the fixed small level, and rejects
  1 level whose witness does not solve.
- **SC-R03G0201-007**: A 512-position trace hash is equal on 3 of 3 platforms.
- **SC-R03G0201-008**:
  - The new target's host tests run in CI.
  - The API check is unchanged, because the game modules are not part of the VisualCore public API.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; the kernel has no random
  source, no clock and no shader (GLSL portability is first tested in R03-G02-04). The tick on each action is
  only checked for monotonicity and never read as a clock. Clock ticks are integer indices 0 … 511. Replays are
  compared by the fingerprint after each action, and the trace hash proves that the platforms agree.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue (`shakeDial`, `lockGear`,
  `flashBudget` or `none`) for later presentation.
- **UI behaviour:** none in this feature. Gears, nodes and status are presented in R03-G02-04 and later.
- **Limits:** 8 gears, 8 dials, 4 ratio selectors, 12 nodes, 16 volumes; one judgement evaluates at most
  512 · 8 positions and 512 · 8 · 16 sub-chord capsule tests, which is integer work well under a few milliseconds.
  This is measured, not asserted.

## Counterexamples (real cases the rules must catch)

1. **Phase wrap in floating point.** A dial at step 31 of 32 turned +1 is computed in floating point as 2π·32/32; a
   value just under 2π puts the particle a unit off and it misses a node of radius 1. The integer phase wraps exactly to
   0, so the node is hit.
2. **Tunnelling through a tooth.** A ratio-8 gear of radius 32,768 moves the particle about 3,200 grid units per
   tick; a forbidden capsule of radius 300 lies between the positions at ticks *t* and *t* + 1 but near neither. A
   tick-only check calls it clear. The adaptive sub-tick chord test with the sagitta bound reports
   `blocked(volume:tick:)`.
3. **The renderer as judge.** An interpolated frame shows the particle inside a node at its time, but the CPU position
   at one of the 5 hold ticks is one unit outside. The win is decided only by the CPU predicate at integer ticks, so it
   does not win.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Ripple Clockwork rules. None
exists. It never adds a second harmonic kernel, distance function or puzzle contract. It is distinct from Harmonic
Helix (R03-G01): there, three spirals must pass static rings at any time and the clock only spins the picture; here,
one particle must be inside each node at its scheduled tick, gear ratios are part of the puzzle, and the path is a
closed epicycle cycle tested between ticks.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints and trace hash on both
  runtimes), each with run-check evidence.
- CI runs the new target.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `RippleClockworkCore` and `RippleClockworkCoreTests` added.
- `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkLevel.swift`: the level, its encoding, validation
  and errors.
- `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkField.swift`: positions, sub-ticks, sagitta bound,
  node and volume tests, and the judgement.
- `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkPlay.swift`: actions, rejections, play, undo, redo
  and restart.
- `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/RippleClockwork/CoreTests/`.
- `.github/workflows/ci.yml`: unchanged unless the round-three host job filters by name (it runs the whole package;
  plan §Summary, analyze I1).

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G02 joins Harmonic Helix there.
  It is linked into the app only from R03-G02-10 as a candidate and integrated at X-R03-G02.
- The kernel's 65,536-unit circle and Q30 output are precise enough for gameplay; positions are exact integers, so node
  hits need no tolerance, and the volume tolerance is honoured by the `uncertain` rule.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 2168–2984: the design, the level manifest, the scenarios and the
    prompts.
  - `docs/catalog/experience-catalog.json`: R03-G02.
  - Auto-Creator.md section 9.1, the R03-G02 card.
