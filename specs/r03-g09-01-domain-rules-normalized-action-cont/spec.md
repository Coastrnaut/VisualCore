# Feature Specification: R03-G09-01 — Polar Waveglass: domain rules and normalized action contract

**Feature Branch**: `r03-g09-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G09-01 (migration ledger, game feature of experience R03-G09) · FR-R03G0901-###,
SC-R03G0901-###, T-R03G0901-###

**Input**: the archived R03-G09-01 `/speckit-specify` prompt (round3.md 5.9.7, line 9704), with the canonical overrides
of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures
and win predicates; no renderer-owned truth" for Polar Waveglass ("Tune radial and angular wave modes to turn a disk
into an iris pattern").

Canonical overrides:

- **Packaging (ADR-0009).** Polar Waveglass is experience R03-G09 (`r03-g09.polar-waveglass`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/PolarWaveglass` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `PolarWaveglassCore` with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G09 and its gate X-R03-G09.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G09`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "harmonic field config" index. The source caps solver depth per world (14, 18, … 50 moves) and the
  number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver
  are R03-G09-02 and R03-G09-03; this feature defines the state, actions and predicates those levels use.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-11; the kernel builds on them (proposal) and re-implements none of them.
  - **Integer trigonometry** (`Packages/VisualCore/Sources/VisualCoreMath/HarmonicKernel.swift`):
    `HarmonicKernel.sinCos(phase:)` gives the same Q30 sine and cosine bits on every runtime. The rim's 24-entry
    cosine table (decision 2) is derived from it once and pinned by the tests; no platform `cos` is used.
  - **Ring arithmetic** (`VisualCoreMath/RingTurns.swift`): `RingTurns.distance` and `RingTurns.plan` give the
    shorter-way distance and plan of ±1 steps on a ring; the twist dial (a ring of 24) and the petal and amplitude
    dials (rings over their allowed lists) are such rings.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G09-02 and R03-G09-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per adjustable dial (its allowed
    values) is exactly the source's "bounded integer-frequency enumeration": a finished search with solution count 1
    is a uniqueness proof and one with count 0 the impossibility certificate. This feature only makes the judgement
    usable as a prefix test (FR-R03G0901-007); the solver is R03-G09-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`), `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`) and `SteppedDrag` (`VisualCoreScenes/SteppedControls.swift`,
    for the three dials of R03-G09-06).
  - **New shared piece (proposal):** no committed VisualCore type finds strict crests on a cyclic integer profile or
    the radius interval a segment between two samples sweeps (a search for crest, local-maximum and peak helpers on
    2026-12-11 found only `DrumModes.peak`, a per-ring mode peak, and audio level peaks). The cyclic crest test and
    the swept-interval overlap of FR-R03G0901-006 are lifted into `VisualCoreMath` (name decided at plan), because
    they are game-free profile geometry a later wave game (Standing Wave Garden, Sinewave Sculptor) can reuse.

## Product meaning

A Polar Waveglass level is a glass **disk** whose edge, the **rim**, is a closed polar curve sampled at 24 **spokes**,
one every 15°. The rim's radius at spoke j is

  r(j) = base + Σ over lenses of amplitude · C[(petals · j − twist) mod 24]

where C is a pinned table of 24 integers (16 · cos(m · 15°), rounded). Each **lens** is one angular wave mode: its
**petals** (1 … 6) set how many times it ripples around the disk (the angular mode), its **amplitude** (1 … 4) how far
it pushes the rim out and in (the radial mode) and its **twist** (0 … 23, in 15° steps of the cosine's argument) where
its ripples sit. The player turns
the three dials of the adjustable lenses one step at a time.

The goal is an **iris**: the rim's **crests** (spokes strictly higher than both neighbours) must be exactly the
level's **gates**, in angle order, each crest inside its gate's radius window, and the rim must not sweep through any
**shard** (a forbidden radius band between two neighbouring spokes). Two lenses add: a 3-petal lens shifted by a
1-petal lens bends one petal longer than the others, which is how a level asks for a particular bloom. The player
commits when the pattern is right. Everything is an integer, computed on the CPU only; the renderer later draws the
rim as glasslike polar waves blooming into petals.

### Decisions recorded at specify (autonomous, owner delegation)

1. **24 spokes.** Angles are whole 15° steps (the twist dial of the prompt), so phase wrapping is integer arithmetic
   mod 24 and every rim is exact. Finer angles would need more table entries and give flat tops more often; rejected.
2. **The pinned cosine table.** C[m] for m = 0 … 23 is 16, 15, 14, 11, 8, 4, 0, −4, −8, −11, −14, −15, −16, −15, −14,
   −11, −8, −4, 0, 4, 8, 11, 14, 15: round-half-even(16 · cos(m · 15°)) computed once from `HarmonicKernel.sinCos`
   (proposal: at phase round(m · 65,536 / 24)) and pinned by the tests. The table, not a cosine call, is the truth.
3. **Amplitudes are positive.** Amplitude a with twist t equals −a with twist t + 12, and amplitude 0 makes the
   lens's other dials meaningless; allowing either would make every solution non-unique. Amplitudes are 1 … 4.
4. **Crests are strict.** Spoke j is a crest when r(j) > r(j − 1) and r(j) > r(j + 1) (indices mod 24). A flat top
   (two equal neighbouring maxima, for example a 2-petal lens at an odd twist) has no crest: it is the source's
   "singular derivative" risk, decided exactly rather than by tolerance.
5. **Gates in order.** Gates are stored by strictly increasing spoke. The crest list, read from spoke 0
   counterclockwise, must equal the gate list: each gate has a crest at its spoke, inside its window, and no crest
   lies elsewhere. This is the source's "visit target waypoints in order".
6. **Swept shards.** A shard is a sector s (between spokes s and s + 1) with a radius band lo … hi. The rim segment of
   sector s sweeps every radius between r(s) and r(s + 1); it crosses the shard when that interval meets the band,
   even if neither spoke lies in the band. Checking only the spokes would miss such a crossing (counterexample 3).
   This is the source's "adaptive swept-segment collision" made exact: the segment is linear in radius between two
   spokes, so its swept interval is exact.
7. **The 8-tick hold.** The source asks that the solved state hold for 8 fixed ticks. The truth here is a static
   setting, so a solved setting holds for every tick by construction; the outcome is decided at commit (as in
   R03-G07 and R03-G08). The rim's animated bloom is presentation only (R03-G09-04 and later).
8. **Failure.** A commit that does not solve reports the first failure in a fixed order: for each gate in order, a
   missing crest (`gateMissed`) or a crest outside the window (`crestOutsideWindow`, with the exact radius); then the
   first stray crest by spoke (`strayCrest`, with spoke and radius); then the first crossed shard in stored order
   (`shardCrossed`, with the swept interval). A level marked `certifiedImpossible` reports `impossible`. Over budget,
   dial steps are refused before they change anything.
9. **The rim never collapses.** A level is refused at load when base − 16 · Σ (largest allowed amplitude of each
   lens) < 1, so every radius of every setting is at least 1; a degenerate or inverted rim cannot occur.
10. **Settings bound.** A level has at most 1,000,000 settings (the product of the adjustable dials' domains), inside
    the shared `FairnessBudget.maxNodes`; larger levels are refused at load.

## Clarifications

### Session 2026-12-11

All five questions were answered autonomously with the recommended option (owner delegation); rendering, persistence,
catalog, camera and gesture questions belong to R03-G09-03 … 08 and are not decided here.

- Q: Does the twist rotate the whole lens by whole spokes, or shift the cosine argument? → A: It shifts the argument:
  the term is C[(petals · j − twist) mod 24], so all 24 twists of a lens give 24 different rims and a twist step moves
  the petals by 1/petals of a spoke's worth of phase. Rejected: rotation by spokes (petals · (j − twist)), under which
  twists t and t + 24/petals draw the same rim whenever petals divides 24 (2, 3, 4 or 6 petals: only 12, 8, 6 or 4
  distinct rims of 24), so most solutions would be non-unique. Checked by enumeration on 2026-12-11.
- Q: Does a dial step that makes the rim sweep through a shard get refused? → A: No. Shards, gates and windows are
  judged only at commit; a step is refused only for the reasons of "Invalid action", and the readout always shows which
  shard the current rim crosses. Rejected: refusing such steps (the player could not pass through a crossing setting
  on the way to a clean one, and dial order would matter).
- Q: What are the stable control ids and their order? → A: `lens<i>.petals`, `lens<i>.amplitude` and `lens<i>.twist`
  for lens i = 0 … 3, ordered lens by lens and petals, amplitude, twist within a lens. The same order is the product
  search's variable order and, later, the focus order. Rejected: a flat dial index (meaningless to VoiceOver and to
  replay logs).
- Q: Is a level with no adjustable dial valid? → A: Yes, at load: it has exactly one setting and its judgement is
  fixed; only `certifiedImpossible: true` is refused for it (`impossibleFlag`). Whether such a level ships (for example
  as a tutorial view) is the compiler's decision in R03-G09-03. Rejected: refusing it at load (the kernel would decide
  curriculum).
- Q: Are solutions counted by setting or by distinct rim? → A: By setting. Two settings that draw the same rim (two
  adjustable lenses swapping equal values) are two solutions, so such a level is reported non-unique through the
  certificate's solution count and refused by R03-G09-03. Rejected: counting distinct rims (the player would see two
  dial positions that both win while the level claims one).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned disk that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G09-03) writes a disk as small integer data. It loads into the
same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a level with petals 7, an amplitude 0, a twist 24, gates out of spoke order, a window with lo > hi, a
   base too small for its amplitudes or more than 1,000,000 settings, **When** it is loaded, **Then** it is refused
   with the matching reason code and nothing is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player turns a lens's petal, amplitude or twist dial one step, undoes, redoes, restarts or commits. Every input
becomes one normalized action; an illegal one is refused with a reason and a cue and leaves the state exactly as it
was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G09-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** an adjustable twist at 23, **When** the player steps it +1, **Then** it is 0 and one move is spent.
2. **Given** a lens whose petal list has one entry or whose twist is fixed, **When** the player steps that dial,
   **Then** the action is refused (`fixedDial`) with a lock cue and the fingerprint is unchanged.
3. **Given** a budget of 6 with 6 moves spent, **When** the player steps any dial, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when the rim's crests are exactly the gates, each inside its window, and no rim segment
sweeps through a shard. A petal at the right angle but too long, or a rim that grazes a shard between two spokes, is
never "close enough".

**Why this priority**: the product promise is that the blooming petals mean the real state.

**Independent Test**: judge at least 8 fixed boards and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved.
2. **Given** a setting whose crests sit at every gate but one crest is too long, **When** the player commits,
   **Then** the outcome names that gate and radius (counterexample 2).
3. **Given** a setting whose spokes avoid a shard but whose segment sweeps through it, **When** the player commits,
   **Then** the outcome names the shard and the swept interval (counterexample 3).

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

**Why this priority**: R03-G09-02 and R03-G09-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 3 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-11)

Base 72; budget 6.

- Lens 0 (adjustable): petals allowed 2, 3, 4, start 4; amplitude allowed 1, 2, 3, start 2; twist adjustable, start
  10.
- Lens 1 (fixed): petals 1, amplitude 1, twist 23, no adjustable dial.
- Gates: spoke 3 with window 94 … 98, spoke 11 with window 70 … 74, spoke 19 with window 94 … 98.
- One shard: sector 6, band 60 … 64.

At the start the rim has crests at spokes 2, 8, 15 and 21 (radii 111, 89, 92, 114): the commit fails with
`gateMissed(gate 0)`. Of the 3 · 3 · 24 = 216 settings exactly one solves: lens 0 at petals 3, amplitude 1, twist 9.
Its rim (spokes 0 … 23) is 76, 86, 94, 96, 87, 72, 57, 48, 50, 58, 68, 72, 68, 58, 50, 48, 57, 72, 87, 96, 94, 86, 76,
72: crests at spokes 3, 11 and 19 with radii 96, 72 and 96 (a three-petal iris with one short petal, bent by the fixed
1-petal lens), and sector 6 sweeps 48 … 57, clear of the shard. The fewest-move witness is petals −1, amplitude −1,
twist −1 on lens 0: 3 moves, one of each kind. The smallest radius over all 216 settings is 8. The tests pin the start
and solution fingerprints and repeat the enumeration.

### Edge Cases

- A lens at an odd twist with an even petal count can make a flat top (two equal highest spokes); it has no crest
  there (decision 4).
- Twist steps wrap on the ring of 24 (23 + 1 = 0); petal and amplitude steps wrap on their sorted allowed lists.
- Two adjustable lenses with the same allowed lists can swap values and draw the same rim, so every solution is
  non-unique; the kernel counts both, and R03-G09-03 refuses such levels.
- A crest exactly on a window's edge (radius = lo or = hi) is inside the window.
- A shard band touching a swept interval at one end (hi = r(s) or lo = r(s + 1)) is crossed: the bounds are inclusive.
- A rim with no crest at all (every lens at a flat-top setting) fails on the first gate.
- Shard sector 23 is the segment from spoke 23 back to spoke 0.
- A level with no adjustable dial has exactly one setting; it may not carry `certifiedImpossible: true`.
- Two adjustable lenses that can swap equal values give two solving settings for one rim; the solution count is per
  setting.
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with cue
  `none`.
- A level whose every setting is refuted must carry `certifiedImpossible: true`; committing then reports `impossible`.
- With the budget spent, commit, undo, redo and restart still work; only dial steps are refused.
- Restart at the start setting with no moves spent is still accepted as one undoable step (it changes nothing but the
  history and clears redo); a commit repeated without a change returns the same judgement.
- A NaN or infinite value cannot occur: there is no floating-point value in the kernel; integer overflow is excluded by
  the limits (a radius is at most 255 + 16 · 4 · 4 = 511).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0901-001**: A level MUST be versioned, integer-only data holding the base radius (1 … 255), the lenses
  (1 … 4, each with start petals and allowed petals ⊆ 1 … 6, start amplitude and allowed amplitudes ⊆ 1 … 4, start
  twist 0 … 23 and a twist-adjustable flag), the gates, the shards, the budget (1 … 60) and the `certifiedImpossible`
  flag.
- **FR-R03G0901-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G0901-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g09.<code>` per case: `version`, `id`, `base`, `lensCount`, `petals`, `amplitude`, `twist`,
  `allowed`, `gateCount`, `gateOrder`, `window`, `shardCount`, `shard`, `radius`, `budget`, `impossibleFlag` and
  `settings` (17 codes; data-model.md gives the rule of each).
- **FR-R03G0901-004**: The rim MUST be the 24 exact integer radii of the formula in "Product meaning" with the pinned
  table of decision 2; the table MUST be derived from `HarmonicKernel.sinCos` and pinned by a test that compares all
  24 entries.
- **FR-R03G0901-005**: Dial distances MUST come from `RingTurns` (twist on a ring of 24, petals and amplitude on rings
  over their allowed lists); the id check MUST use `CurriculumText.isSlug`.
- **FR-R03G0901-006**: The readout MUST give the 24 radii, the strict crests of decision 4 and, for every shard, the
  swept interval of its sector; the cyclic crest test and the swept-interval overlap are a shared VisualCoreMath piece
  (proposal), tested against an independent evaluation.
- **FR-R03G0901-007**: The win predicate MUST hold when the crest list equals the gate list, every crest lies in its
  gate's window and no shard is crossed. It depends only on the setting. A prefix form MUST judge a partial setting
  (the lenses decided so far): with the undecided lenses bounded by ± 16 · their largest allowed amplitude, a gate
  whose radius interval cannot meet its window refutes the prefix, so the product search can prune.
- **FR-R03G0901-008**: Actions MUST be normalized into `PolarWaveglassAction` (petal step, amplitude step, twist step,
  undo, redo, restart, commit) with a stable control id (`lens<i>.petals`, `lens<i>.amplitude`, `lens<i>.twist`), a
  tick and a direction ±1; rejections MUST carry a reason and a cue and leave the state unchanged. A step is never
  refused for what the new rim crosses or misses; gates, windows and shards are judged at commit only.
- **FR-R03G0901-009**: Play MUST provide undo and redo by snapshot (every lens's petals, amplitude and twist and the
  moves spent), an undoable restart to the level's start that resets the moves to 0, and a budget check before any
  dial step only; every accepted dial step and every restart clears the redo stack; a failed commit MUST leave play
  open, and a solved commit MUST end it.
- **FR-R03G0901-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g09-polar-waveglass`, moves as the
  ±1 dial steps, and the outcome of decision 8.
- **FR-R03G0901-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable boards of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G0901-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `base` | integer | 1 … 255; base − 16 · Σ (largest allowed amplitude per lens) ≥ 1 (`radius`) |
| `lenses` | array | 1 … 4 of `{petals, allowedPetals, amplitude, allowedAmplitudes, twist, twistAdjustable}`; allowed lists sorted, distinct, within 1 … 6 (petals) or 1 … 4 (amplitudes) and containing the start value; twist 0 … 23 |
| `gates` | array | 1 … 12 of `{spoke, lo, hi}`; spokes 0 … 23 strictly increasing; 1 ≤ lo ≤ hi ≤ 511 |
| `shards` | array | 0 … 24 of `{sector, lo, hi}`; sector 0 … 23; 1 ≤ lo ≤ hi ≤ 511; distinct |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which is refuted; refused at load (`impossibleFlag`) when the level has no adjustable dial; the refutation itself is proven by the solver and compiler (R03-G09-02, 03) |

### Key Entities

- **Level**: the stored disk above.
- **Setting**: every lens's petals, amplitude and twist.
- **Readout**: the 24 radii, the crests and the swept interval of every shard's sector.
- **Judgement**: solved, or the first failure (missed gate, crest outside window with radius, stray crest with spoke
  and radius, crossed shard with interval, impossible).
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G0901-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G0901-002**: At least 17 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G0901-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G0901-004**: The readouts and judgements of at least 8 fixed boards equal an independent evaluation in the
  test, and the 24 table entries equal their pinned values.
- **SC-R03G0901-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G0901-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 and one solved setting on the
  certified fixture.
- **SC-R03G0901-007**: On counterexample 1, an exhaustive `ProductSearch` over its adjustable dials finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G0901-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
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
  unknown control, bad direction, fixed dial, budget exhausted; undo and redo with an empty list are refused as nothing
  to undo or redo.
  - `shakeDial`: an unknown control (`unknownControl`: an id other than `lens<i>.petals`, `lens<i>.amplitude` or
    `lens<i>.twist` for an existing lens i) or a direction other than ±1 (`badDirection`);
  - `lockDial`: a dial with one allowed value or a fixed twist (`fixedDial`);
  - `flashBudget`: a step over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The disk, rim, petals, gates and shards are presented from R03-G09-04 on;
  the renderer's acceptance uses actual screenshots captured from the GL renderer there, never mockups, and its
  glasslike polar waves, Fourier curve meshes, interference heightfields and emissive colour are code-only procedural
  art (no image, model or generated asset).
- **Limits:** base 255, 4 lenses (12 dials; the 1,000,000-setting bound limits how many are adjustable), 12 gates,
  24 shards, budget 60. One judgement evaluates at most 4 × 24 table terms, 24 crest tests and 24 swept intervals; a
  radius is at most 511. A level has at most 1,000,000 settings. The judgement digest is defined only for levels of
  at most 4,096 reachable boards.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-11; the tests repeat that check.

1. **A single lens cannot bloom unevenly (impossibility certificate).** Base 64; one lens with petals 2 (fixed),
   amplitude allowed 1, 2 (start 1), twist adjustable (start 0); gates spoke 1 with window 90 … 94 and spoke 11 with
   window 68 … 72 (150° apart). A 2-petal lens has its crests 12 spokes apart or none at all, so all 48 settings are
   refuted. A level that keeps this disk must carry `certifiedImpossible: true`. Adding a second lens (petals 1,
   amplitude 1, twist adjustable from 0) makes it solvable, uniquely at the first lens's start with the new lens at
   twist 3, 3 moves away: two modes together bend the iris.
2. **A petal at the gate is not a petal in the window.** The certified fixture after petals −1 and twist −1 on lens 0
   (petals 3, amplitude 2, twist 9): the crests are exactly at spokes 3, 11 and 19, so a display that marks gates by
   angle shows all three gates lit. The kernel reports `failed(.crestOutsideWindow(gate: 0, radius: 112))`; the window
   is 94 … 98.
3. **A rim that passes a shard between two spokes still crossed it.** The certified fixture with a second shard,
   sector 1, band 88 … 92. At the fixture's solution, spoke 1 has radius 86 and spoke 2 radius 94, so neither spoke
   lies in the band, but the segment sweeps 86 … 94. The kernel reports `failed(.shardCrossed(shard: 1, low: 86,
   high: 94))`; with this shard all 216 settings are refuted.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Polar Waveglass rules. None
exists. It never adds a second trigonometry, ring arithmetic, puzzle contract, product search, canonical encoding or
fingerprint. It is also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing
game; the differences that make that impossible are:

- **Bessel Fountain (R03-G07),** the closest in mathematics: radial drum modes summed per ring and judged by height
  windows per ring. Here the modes are angular (petals around one closed rim), the judgement is about where crests
  are (their spokes and order) and about segments swept between spokes, and no ring or pump exists.
- **Phase Prism (R03-G08):** light packets through quarter-turn couplers with exact complex amplitudes. Here there is
  no amplitude vector, no packet and no interference between paths; one real curve is judged by its shape.
- **Harmonic Archipelago (R03-G04):** string modes on bridges judged against waypoint spheres over 7 ticks. Here the
  curve is closed and polar, and the targets are crest positions with radius windows.
- **Harmonic Helix and Ripple Clockwork (R03-G01, G02):** 3D spirals and gear-timed particles against rings and
  capsules; here no path is timed.
- **Prism Symphony, Color Alchemy Spires and Gradient Locksmith (R03-G03, G05, G06):** hue relations; no hues here.
- **Round-two pattern games (for example symmetry or tiling puzzles):** a fixed point group or lattice; here the
  petal count is a dial, and two lenses together break the symmetry on purpose.

`PolarWaveglassCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target.
- The VisualCore API baseline (only the new profile lines added) and documented-API checks pass.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/<cyclic profile>.swift` and its tests in
  `Packages/VisualCore/Tests/VisualCoreMathTests/` (name decided at plan), with the API baseline lines in
  `docs/api/visualcore-public-api.txt`.
- `Packages/ExperiencesRound03/Package.swift`: targets `PolarWaveglassCore` and `PolarWaveglassCoreTests` added.
- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassRim.swift`: the table, radii, crests, swept
  intervals, the judgement and its prefix form.
- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPlay.swift`: actions, rejections, play, undo, redo
  and restart.
- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/` (level, rim, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: the round-three host job filter gains `PolarWaveglass` if it filters by name.
- `README.md`, `Packages/VisualCore/README.md` and `docs/automatedtesting.md`: the new target, the lift and their
  tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G09 joins the eight
  round-three games there. It is linked into the app only from R03-G09-10 as a candidate and integrated at X-R03-G09.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Radii, crests and gates are readable as numbers and spoke angles as text; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they lifted or used, all committed and tested:
  Bessel Fountain (integrated at X-R03-G07; it lifted `ReachableDigest` at R03-G07-01 and used `ProductSearch` with a
  prefix judgement at R03-G07-02) and Phase Prism (R03-G08-01 … R03-G08-09 recorded, R03-G08-10 converged on
  2026-12-11; it used the same `RingTurns` dials, prefix-judgement pattern and `PuzzleRules` conformance shape at
  R03-G08-01).
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 9623–10687: the design (sections 1–6, lines 9626–9698), the prompts
    (from line 9699), the level manifest (10440–10543), the acceptance scenarios (10544–10627) and the
    cross-model and fault matrix (10628–10680); assertion outline lines 27970–27999.
  - `docs/catalog/experience-catalog.json`: R03-G09 (golden seed `d4ee0bf798a3`).
  - Auto-Creator.md section 9.1, the R03-G09 card.
