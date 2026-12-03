# Feature Specification: R03-G01-01 — Harmonic Helix: domain rules and normalized action contract

**Feature Branch**: `r03-g01-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-01 (migration ledger, game feature of experience R03-G01) · FR-R03G0101-###,
SC-R03G0101-###, T-R03G0101-###

**Input**: the archived R03-G01-01 `/speckit-specify` prompt (round3.md 5.1.7), with the canonical overrides of the
invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures and
win predicates; no renderer-owned truth" for Harmonic Helix ("Adjust phase offsets so three spirals touch fixed target
rings").

Canonical overrides:

- **Packaging (ADR-0009).** Harmonic Helix is experience R03-G01 (`r03-g01.harmonic-helix`, premium) inside the one
  VisualCore app.
  - The source's `Apps/HarmonicHelix` and `Packages/GameModules/HarmonicHelixCore` become the experience module
    `Packages/ExperiencesRound03/HarmonicHelix`.
  - This feature creates the new package `Packages/ExperiencesRound03` (Auto-Creator.md section 16, the Round 3 row)
    and adds the game's pure Core with tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G01 and its gate X-R03-G01.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's candidate bundle identifier and price are superseded. Entitlement comes from the shared purchase
    controller (premium, UA-F08).
- **Superseded parts of the source prompt.** The price and "no IAP" are superseded, and so are the Round 3 lock and the
  per-round device campaign (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic).
  **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G01`): 10 worlds of 10 levels, tiers 1 … 10, each with a
  seed and a "harmonic field config" index 0 … 10. The source caps solver depth per world (14, 18, … 50 moves) and the
  number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels themselves, their generator and
  their solver are R03-G01-02. This feature defines the state, actions and predicates those levels use.
- **Shared features used.**
  - R03-F03 (`HarmonicKernel`, `HarmonicPath`: exact integer harmonic sums; `SegmentDistance`: swept-segment distances
    with an error bound and an `uncertain` verdict).
  - R03-F07 (`LevelPipeline` and the R02-F23 puzzle contract `PuzzleRules`: the kernel is a puzzle contract, so
    R03-G01-02 can certify levels).
  - R03-F04 (`HarmonicCurves`) and R03-F05/F06/F08 serve the renderer and controls of later features, not this
    kernel.
- **Model.** The Round 2 rule kernels (features 531 and 541) set the pattern followed here: stored form, records,
  refusals, undo by snapshot and the plan-then-commit shape.

## Clarifications

### Session 2026-12-03

Answered autonomously under the owner's standing delegation, taking the safest well-supported option each time, as in
the Round 2 kernels (features 531, 541). Facts checked read-only in committed code:

- `HarmonicKernel.sum(_:tick:)` returns Q30 sums of amplitude · sin(2π(frequency · tick + phase) / 65,536), with
  amplitudes in −32,768 … 32,768, frequencies in 0 … 1,024 and phases in 0 … 65,535.
- `SegmentDistance` works in `Double` on coordinates of at most 1,000,000, with `bound` and
  `verdict(distanceSquared:radius:bound:)` returning `inside`, `outside` or `uncertain`.

The answers:

- Q: In what units are spiral coordinates, and how does a sample become a point? → A: In integer grid units, where
  1,024 grid units make one world unit.
  - Harmonic amplitudes are given in grid units. A sample's x and y are `HarmonicKernel.sum` over the axis's
    harmonics, with the curve parameter equal to the sample index *k*, rounded half away from zero from Q30 to grid
    units: round(n, 2³⁰).
  - z = *k* · rise, with rise 1 … 1,953 grid units, so 512 samples stay under 1,000,000.
  - Coordinates are therefore whole numbers with |x|, |y| ≤ 8 · 32,768 = 262,144, which `Double` and `Segment3`
    represent exactly. The kernel is integer CORDIC, so every platform rounds the same way.
  - Rejected: Q30 coordinates passed straight to `SegmentDistance` (beyond its 1,000,000 limit); floating-point
    `sin` (platform-dependent).
- Q: How do dials, spin and hold change the phases? → A: A dial with *n* steps (*n* a power of two, 4 … 1,024, so that
  it divides 65,536) adds step · 65,536 / *n* to its harmonic's phase, modulo 65,536.
  - The spin adds spin · *t* to every harmonic's phase at spin tick *t*.
  - The win is judged at spin ticks 0 … hold − 1 (hold = 6), independent of when the player commits, so a dial
    setting is solved or not by itself. That is what `PuzzleRules.isSolved` needs.
  - Rejected: judging from the commit tick (the solved state would depend on timing, which breaks the puzzle
    contract and replay).
- Q: What exactly is a ring pass, and how is order judged? → A: A ring is a sphere of the given radius around its
  centre.
  - A spiral passes a ring when some segment between consecutive samples has `verdict(squared(point: centre, segment:),
    radius:, bound:) == .inside`. `uncertain` does not count.
  - The entry index of a ring is the first such segment index. A spiral's rings are in order when the entry indices
    strictly increase with ring order.
  - Rejected: a flat torus ring (a harder exact test, with no player-visible benefit at this zoom); counting
    `uncertain` as a pass (rounding would make levels easier).
- Q: What is a forbidden volume test? → A: A capsule (segment a–b with a radius). A spiral touches it when any of its
  segments gives `verdict(squared(segment, capsuleAxis), radius:, bound:)` equal to `inside` or `uncertain`. The first
  touch, in the order spiral, segment, volume, is reported.
  - Rejected: spheres only (cannot model the source's forbidden bars).
- Q: How do moves, commits and failure interact? → A: Turn and set cost 1 move each. Undo, redo, restart and commit
  are free.
  - A commit that solves sets `solved`.
  - A commit that does not solve sets `blocked(reason)` while moves remain (play continues), and
    `failed(.noMovesLeft)` when none remain.
  - An action that needs a move when none remain is rejected (`budgetExhausted`) and does not fail the level by
    itself.
  - The source's "impossible state certificate" is a property of a level, proven by R03-G01-02's solver. A level may
    carry `certifiedImpossible: true` only in negative fixtures, and committing on such a level fails with
    `.impossible`.
  - Rejected: charging moves for undo (it would punish exploration, against the storyboard's "wrong action gets
    preview and undo").

## Product meaning

Three luminous spirals (helices) wind around a vertical axis. Each spiral is drawn by a few harmonics, sine terms with
an amplitude, an integer frequency and a phase. The player turns phase dials, one per adjustable harmonic, in fixed
steps. Each spiral must pass through its fixed target rings, in order up the axis, without touching forbidden volumes.
When every spiral touches all its rings at once and stays clear of the volumes for 6 consecutive ticks of the spirals'
slow spin, the level is solved.

The truth is CPU integer arithmetic. The renderer only portrays snapshots.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned state that loads the same everywhere (Priority: P1)

A level is stored as versioned data. It holds:

- the spirals, each with harmonics in x and y, a base radius and a rise per sample;
- the adjustable dials, as references to harmonics with a step count;
- the target rings (centre, radius, which spiral, order);
- the forbidden volumes (capsules);
- the move budget;
- the hold length.

Loading a level and reading back its canonical form gives the same bytes and the same fingerprint on every platform.

**Independent Test**: a fixed level round-trips through encode and decode byte for byte, and its fingerprint equals a
pinned value on the host and both simulators. A level with any field out of range is refused, and the refusal names
that field.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded, decoded and encoded again, **Then** the bytes are equal and the
   fingerprints match.
2. **Given** a level with a dial step count of 0, a ring radius ≤ 0, or a ring order that skips, **Then** loading is
   refused with a typed error and a reason code.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

Every input becomes a `HarmonicHelixAction`: turn dial *d* by ±*k* steps, set dial *d* to step *s*, undo, redo,
restart or commit. Each action carries a stable control id and the tick it was made on. An illegal action is rejected
with a typed reason and a visual cue, and the state is unchanged. The illegal cases are:

- an unknown dial;
- a step outside the dial's range;
- an action after the level has ended;
- an action over budget;
- a stale tick.

**Independent Test**: a fixed script of actions produces a fixed sequence of states and rejections. Every rejected
action leaves the state fingerprint unchanged and gives the expected reason.

**Acceptance Scenarios**:

1. **Given** a dial with 64 steps at step 63, **When** the player turns it +1, **Then** it wraps to step 0 (phase is
   circular). A "set" to step 64 is rejected with `stepOutOfRange`.
2. **Given** a level with a budget of 14 moves and 14 moves spent, **When** the player turns a dial, **Then** the turn
   is rejected with `budgetExhausted`. Undo and restart still work.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The level is won when, for each of 6 consecutive spin ticks:

- every spiral passes through each of its target rings, in order up the axis;
- no spiral touches any forbidden volume.

Contacts that are too close to call within the stated error bound count as not touching for rings and as touching for
forbidden volumes. Rounding therefore never makes a level easier.

**Independent Test**: fixed configurations are each judged against independent brute-force evaluation in the test,
using exact integer distance comparisons:

- one that wins;
- one that misses a ring by one step;
- one that visits rings out of order;
- one that grazes a forbidden volume;
- one that wins for only 5 ticks.

**Acceptance Scenarios**:

1. **Given** the dials at the level's witness setting, **When** the player commits, **Then** the result is `solved`
   with the hold ticks reported.
2. **Given** a setting that touches every ring but grazes a forbidden capsule within the error bound, **Then** the
   result is `blocked(volume:)`, never `solved`.

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

The level reports `failed` with a reason in three cases:

- a commit that does not win when no moves remain;
- an impossible state certificate (no dial setting can satisfy the rings), when the level carries one;
- a budget overrun.

Undo restores the exact previous state, including the moves spent. Undo also works from `failed`. Restart returns to
the level's start.

**Independent Test**: a scripted sequence reaches `failed`, then undo returns the exact earlier fingerprint, and
restart returns the start fingerprint. A failure never changes the stored level.

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the R03-F07 pipeline and its validator can generate and certify
Harmonic Helix levels in R03-G01-02.

- The moves are the dial turns of ±1 step, always listed in the same order.
- The solved state is the win predicate.
- `rulesID` is `r03-g01-harmonic-helix`.

**Independent Test**: on a small fixed level, `PuzzleValidator.certify` with a known 3-move solution reports
`valid`, with shortest length 3.

### Edge Cases

- **Phase wrap:** a dial wraps from its last step to 0. The phase is a step times 65,536 / steps, which is exact when
  the step count divides 65,536. Step counts that do not divide 65,536 are refused.
- **Degenerate geometry:**
  - a ring whose centre lies on the axis with a radius larger than the spiral can reach is allowed (the level is
    simply hard);
  - a forbidden capsule of zero length is a sphere;
  - non-finite values are impossible, because everything is integer.
- **Grazing contact:** within `SegmentDistance`'s error bound the verdict is `uncertain`. Uncertain counts against the
  player for both rings and volumes.
- **Out-of-order rings:** a spiral that touches ring 2 before ring 1 does not satisfy the order. Order is judged on the
  first sample index that enters each ring.
- **Too many elements:** more than 3 spirals, 8 harmonics per axis, 8 dials, 12 rings or 16 volumes, or more than 512
  samples per spiral, is refused on load.
- **Stale actions:** an action whose tick is older than the last applied action is rejected (`staleTick`). Equal ticks
  are allowed.
- **Accessibility:** this kernel has no UI. Its status values (solved, blocked and failed, each with a reason) are
  text-describable for later features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0101-001**: A level MUST be versioned, integer-only data. It holds the spirals (harmonics for x and y as
  R03-F03 `Harmonic` values, each carrying its own phase, and a rise per sample in z), the dials, the rings, the
  volumes, the move budget, the hold length (6) and the spin rate, with the limits stated under the input schema.
- **FR-R03G0101-002**: A level's canonical encoding MUST be deterministic: sorted keys, LF line endings, and integers
  only. Its fingerprint is the SHA-256 of that encoding (`StableHash`).
- **FR-R03G0101-003**: Loading MUST refuse invalid data with a typed error and a reason code (`r3-g01.*`), naming the
  first bad field in a stated order.
- **FR-R03G0101-004**: A spiral's sample *k* at spin tick *t* MUST be computed exactly:
  - x and y are the harmonic sums, with dial phases added and the spin applied as a phase offset, taken from
    `HarmonicKernel`;
  - z is *k* · rise;
  - the Q30 sums are rounded half away from zero to integer grid units (1,024 per world unit; clarification 1).
- **FR-R03G0101-005**: A ring test MUST decide whether the polyline of a spiral passes within the ring's radius of the
  ring centre. It uses `SegmentDistance` with its error bound, and an `uncertain` verdict counts as not passing.
- **FR-R03G0101-006**: A volume test MUST decide whether the polyline comes within a capsule's radius. An `uncertain`
  verdict counts as touching.
- **FR-R03G0101-007**: The win predicate MUST hold when every spiral passes its rings in ascending order and touches no
  volume, at each of the `hold` spin ticks 0 … hold − 1 (clarification 2: a dial setting is solved or not by itself).
- **FR-R03G0101-008**: Actions MUST be normalized into `HarmonicHelixAction` (turn, set, undo, redo, restart and
  commit, with a control id and a tick) and validated in the contract's order: level ended, stale tick, dial id,
  amount, step range, budget. Rejection returns `ActionRejected(reason, cue)` and leaves the state unchanged.
- **FR-R03G0101-009**: Play MUST provide undo and redo by snapshot (moves spent included), restart, and the result
  states `playing`, `solved`, `blocked(reason)` and `failed(reason)`.
- **FR-R03G0101-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g01-harmonic-helix`, moves of ±1 per
  dial in a fixed order, and solved equal to the win predicate. `PuzzleValidator.certify` MUST certify a small fixed
  level.
- **FR-R03G0101-011**:
  - A replay of an action list MUST reproduce the same state fingerprints on every platform.
  - A trace of the final state's spiral samples MUST hash equal on the host and both simulators.
- **FR-R03G0101-012**:
  - The new package `Packages/ExperiencesRound03` MUST be created with a `HarmonicHelixCore` target and its tests.
  - Its host tests MUST be added to CI.
  - No app target or scheme is added, and no existing package changes behaviour.

### Input schema (the stored level, proposal)

```text
schema: 1
id: "r03-g01-L001" (lowercase slug)
spirals: [ { x: [Harmonic], y: [Harmonic] (amplitude in grid units), rise: 1…1,953 grid units, samples: 2…512 } ] (1…3)
dials: [ { spiral: 0…2, axis: x|y, harmonic: index, steps: power of two 4…1,024, start: 0…steps−1 } ] (1…8)
rings: [ { spiral, order: 0…, centre: (x, y, z) grid units, radius: 1…262,144 } ]
       (1…12; orders 0,1,2… without gaps per spiral)
volumes: [ { a: (x, y, z), b: (x, y, z) grid units, radius: 1…262,144 } ] (0…16)
budget: 1…50 moves; hold: 6; spin: phase units per tick 0…1,024; certifiedImpossible: false (true only in
negative fixtures)
```

Impossible states, each refused:

- a duplicate ring order on one spiral;
- a dial pointing to a missing harmonic;
- a dial step count that does not divide 65,536;
- a start step outside its range;
- an encoding whose fingerprint differs from its content.

### Key Entities

- **Level**: id, spirals, dials, rings, volumes, budget, hold, spin.
- **State**: the level fingerprint, the dial steps, the moves spent, the current tick and the status.
- **Action**: the kind (turn, set, undo, redo, restart or commit), the dial, the amount, and the tick.
- **Rejection**: the reason and the cue.
- **Judgement**: for each spiral, the ring passes and the volume contacts, plus the hold ticks achieved.

## Success Criteria *(mandatory)*

- **SC-R03G0101-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03G0101-002**: At least 12 invalid-level cases are each refused with their reason code.
- **SC-R03G0101-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections. 100%
  of rejected actions leave the fingerprint unchanged.
- **SC-R03G0101-004**: The judgements of at least 8 fixed configurations equal an independent brute-force evaluation
  in the test. The configurations cover: win, ring miss by one step, out of order, volume graze, uncertain ring,
  uncertain volume, hold of 5, and win.
- **SC-R03G0101-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases, including undo from `failed`.
- **SC-R03G0101-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 on the fixed small level, and
  rejects 1 level whose witness does not solve.
- **SC-R03G0101-007**: A spiral sample trace hash is equal on 3 of 3 platforms.
- **SC-R03G0101-008**:
  - The new package's host tests run in CI.
  - The API check is unchanged, because the game modules are not part of the VisualCore public API.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list. The tick on each action is
  only checked for monotonicity and never read as a clock. Spin ticks are integer indices. Replays are compared by the
  fingerprint after each action, and the sample-trace hash proves that the platforms agree.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue (`shakeDial`,
  `flashBudget` or `none`) for later presentation.
- **UI behaviour:** none in this feature. Dials, rings and status are presented in R03-G01-03 and later.
- **Limits:**
  - 3 spirals, 8 harmonics per axis, 8 dials, 12 rings, 16 volumes, 512 samples per spiral;
  - judging a level costs at most 3 · 511 · (12 + 16) segment tests per tick × 6 ticks, which is well under 1 ms of
    integer work. This is measured, not asserted.

## Counterexamples (real cases the rules must catch)

1. **Phase wrap in floating point.** A dial at step 63 of 64 turned +1 is computed in floating point as 2π·64/64. A
   value just under 2π lands the spiral 1 unit off and misses a ring by rounding. The integer phase wraps exactly to
   0, so the ring is reached.
2. **Grazing a volume.** A spiral passes a forbidden capsule at a distance within the error bound. A floating-point
   check calls it clear on one device and touching on another. The `uncertain` verdict counts as touching on every
   platform.
3. **The renderer as judge.** A renderer-side check reports a ring "lit" because an interpolated frame showed contact
   between ticks. The win is decided only by the CPU predicate at integer spin ticks, so it does not win.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Harmonic Helix rules. None exists
(`Packages/ExperiencesRound03` is new). It never adds a second harmonic kernel, distance function or puzzle contract.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints and trace hash on both
  runtimes), each with run-check evidence.
- CI runs the new package.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: the new package (iOS 26, macOS 15), with targets `HarmonicHelixCore`
  and `HarmonicHelixCoreTests`.
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixField.swift`: samples, ring and volume tests, and the
  judgement.
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixPlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/HarmonicHelix/CoreTests/`.
- `.github/workflows/ci.yml`: a host-test step for the new package.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, mirroring `ExperiencesRound02`. They are linked into the
  app only at their X gates.
- The harmonic kernel's 65,536-unit circle and Q30 output are precise enough for gameplay. The error bound is honoured
  by the `uncertain` rule.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 1103–2167: the design, the level manifest, the scenarios and the
    prompts.
  - `docs/catalog/experience-catalog.json`: R03-G01.
  - Auto-Creator.md section 9.1, the R03-G01 card.
