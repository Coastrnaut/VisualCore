# Feature Specification: R03-G14-01 — Surface Sonata: domain rules and normalized action contract

**Feature Branch**: `r03-g14-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-22

**Status**: Draft

**Ledger gate**: R03-G14-01 (migration ledger, game feature of experience R03-G14) · FR-R03G1401-###,
SC-R03G1401-###, T-R03G1401-###

**Input**: the archived R03-G14-01 `/speckit-specify` prompt (round3.md 5.14.7, line 15029), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Surface Sonata ("Tune vibrating heightfield patches to
balance rolling beads").

Canonical overrides:

- **Packaging (ADR-0009).** Surface Sonata is experience R03-G14 (`r03-g14.surface-sonata`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/SurfaceSonata` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `SurfaceSonataCore` (the fourteenth round-three core target) with
    its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G14 and its gate X-R03-G14.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($2.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G14`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "harmonic field config" index. The source caps solver depth per world (14, 18, … 50 moves) and the
  number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver
  are R03-G14-02 and R03-G14-03; this feature defines the state, actions and predicates those levels use.
- **The source's generic predicate.** The source's win predicate reads "a sampled curve must visit target waypoints in
  order while avoiding forbidden volumes" and its failure predicate names "invalid component collisions". Here the
  sampled curve is each bead's descent path over the membrane's samples, its waypoint is its cradle, and the
  collision is two beads coming to rest on one sample (decisions 4 and 5).
- **Faster gates.** Started on 2026-12-22 while R03-G10-01 … R03-G13-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-22; the kernel builds on them (proposal) and re-implements none of them.
  - **The pinned cosine table** (`Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile.swift`):
    `CyclicProfile.cosineTable(steps:scale:)` gives integer cosines on a ring of `steps` samples; at 24 steps and
    scale 16 it is 16, 15, 14, 11, 8, 4, 0, −4, −8, −11, −14, −15, −16, … (entry m = round(16 · cos(15° · m))).
    `CyclicProfile` also holds the cyclic crest and sweep helpers of closed profiles.
  - **Dial steps** (`VisualCoreMath/RingTurns.swift`, `VisualCoreMath/DialTurn.swift`): `RingTurns.stepped` for one
    turn of a phase dial on the 12-step ring, `RingTurns.distance` for the fewest steps, and the shared `DialTurn`
    (one ±1 step of an indexed dial, lifted at R03-G13-01) as the move.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G14-02 and R03-G14-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per turnable patch, its value
    one of the patch's 48 dial settings, is the source's "bounded integer-frequency enumeration": a finished search
    with solution count 1 is the uniqueness proof and one with count 0 the impossibility certificate. This feature only
    makes the judgement usable as a constraint test (FR-R03G1401-007); the solver is R03-G14-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest; `SnapshotHistory` for
    undo and redo.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`) and `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`).
  - **Lifts (decided by the plan's copy check, research S1 and S2).** Two game-free pieces join `CyclicProfile` in
    `VisualCoreMath`, each in its own file with its tests: `CyclicProfile.harmonicSum(table:amplitudes:frequencies:
    offsets:)` (`CyclicProfile+Harmonics.swift`), the summed table profile Polar Waveglass and Sinewave Sculptor each
    write by hand, and `CyclicProfile.descent(_:from:)` with `CyclicDescent` (`CyclicProfile+Descent.swift`), the
    steepest strict descent of a marker on a closed integer profile (decisions 2 and 3), which no committed code does.

## Product meaning

A Surface Sonata level is a **membrane**: a closed ring of 24 **samples** (numbered 0 … 23, sample 23 followed by
sample 0), drawn as a shimmering surface under a dark ceiling. The membrane's height at each sample is the sum of a few
**patches** (oscillators). A patch has an **amplitude** A (1 … 4, fixed by the level), a **frequency** f (1 … 4) and a
**phase** φ (0 … 11, in twelfths of a turn); its height at sample x is A · C[(f · x + 2φ) mod 24], where C is the
pinned 24-step cosine table at scale 16. The membrane height is the sum over the patches, an integer in −256 … 256.

**Beads** sit on samples. A bead **rolls**: from its sample it looks at its two neighbours; if neither is strictly
lower it **rests**; if exactly one is strictly lower it moves there; if both are strictly lower it moves to the lower
one (the steeper drop). If both are strictly lower by the same amount it **teeters**: it has no deterministic way
down, and the level fails. Rolling repeats until the bead rests or teeters; each step goes strictly down, so a bead
rolls at most 23 steps. Each bead has a **cradle**: a window of 1 … 6 consecutive samples on the ring.

The player turns **patch dials**: a frequency dial (+1 or −1, stopping at 1 and 4) or a phase dial (+1 or −1, wrapping
11 ↔ 0). Some patches are **pinned** and never turn. Every step spends one move of the level's budget. The level is
solved when every bead rests inside its cradle, no two beads rest on the same sample, and no bead teeters. Everything
is an integer computed on the CPU only; the renderer later draws the membrane, the beads' descent and the glow.

### Decisions recorded at specify (autonomous, owner delegation)

1. **An exact integer membrane.** The height is a sum of table lookups, never a sine evaluated in floating point; the
   source's u(t) = Σ A_i sin(ω_i t + φ_i) is quantized to integer frequencies, phases in twelfths and the pinned
   24-step table (the source's "quantize ω_i ratios and phases"). The surface does not change with time in the truth:
   the shimmer is presentation only.
2. **The steepest strictly lower neighbour.** A bead moves only to a strictly lower sample, and to the lower of the two
   when both are lower. A flat neighbour (equal height) does not move it, so every roll ends within 23 steps.
3. **A teeter fails.** A bead whose two neighbours are lower by the same amount teeters; the judgement reports it and
   the level is not solved. No tie-break (left, right, earlier) is invented (counterexample 1).
4. **Distinct rests.** Two beads that rest on the same sample collide (the source's "invalid component collisions");
   the level is not solved even if both cradles hold them (counterexample 2).
5. **Failure.** A commit that does not solve reports `unsettled` with the teetering beads (`teetering`), the resting
   beads outside their cradles (`outside`) and the beads that share a rest sample with another resting bead
   (`colliding`), each sorted by bead index. A level marked `certifiedImpossible` reports `impossible`. Over budget,
   turns are refused before they change anything.
6. **The 8-tick hold.** The source asks that the solved state hold for 8 fixed ticks. The truth here is a static
   setting of the dials and the beads' rests are a function of it, so a solved setting holds for every tick by
   construction; the outcome is decided at commit (as in R03-G07 … R03-G13). The beads' rolling animation and the
   membrane's shimmer are presentation only (R03-G14-04 and later).
7. **Solutions are counted per setting.** A setting is the frequency and phase of every patch. A level is unique when
   exactly one setting solves; every setting of the turnable patches is reachable, so reachable and possible settings
   agree.
8. **Bounds.** A level has 1 … 4 patches, 1 … 3 of them turnable (48³ = 110,592 settings, inside the shared
   `FairnessBudget.maxNodes`), and 1 … 4 beads; more are refused at load. A level whose start already solves is
   refused: it would need no move.

## Clarifications

### Session 2026-12-22

Five questions, each resolved autonomously under the owner's standing delegation with the recommended option and
checked against committed code or an enumeration of every setting (the independent model of the specify step).

- Q: Does an equal-height (flat) neighbour stop a bead, or may the bead slide onto it? → A: It stops the bead: only a
  strictly lower neighbour moves it (decision 2). Rejected alternative: sliding onto equal neighbours. A bead between
  two equal samples would then slide back and forth for ever, so the roll would need an invented step limit or
  direction memory; on the fixture 338 of the 2,304 settings have a bead meeting an equal neighbour on its way, so the
  rule is not a corner case. With strict descent every roll ends within 23 steps.
- Q: When a bead's two neighbours are lower by the same amount, does it fail (teeter) or break the tie to one side? →
  A: It teeters and the level is not solved (decision 3). Rejected alternatives: roll right, roll left, roll toward
  the lower-numbered sample. Any tie-break is a hidden rule the membrane cannot show; on counterexample 1 the
  roll-right rule would solve one setting of 48 where the rule here proves the level impossible. On the fixture both
  give the same one solution, so the choice costs no fixture.
- Q: May two beads rest on the same sample, or does that count as a collision? → A: It is a collision and the level
  is not solved (decision 4; the source's "invalid component collisions"). Rejected alternative: beads may share a
  rest. On counterexample 2 sharing would solve 5 of 48 settings instead of 0; on the fixture both rules give the one
  solution.
- Q: Does the frequency dial stop at 1 and 4, or wrap from 4 back to 1? → A: It stops, and a turn past a stop is
  refused (`frequencyStop`). Rejected alternative: wrapping. A frequency is a count of waves around the ring, not an
  angle: wrapping 4 → 1 would jump the membrane from its busiest shape to its calmest in one step. On the fixture the
  shortest witness stays 4 steps either way, and the farthest setting is 18 steps with stops (16 with wrapping). The
  phase dial wraps because a phase is an angle (`RingTurns.stepped`).
- Q: Do beads roll independently, or does a resting bead block the beads that roll after it? → A: Independently: each
  bead's descent depends only on the membrane, and beads are compared only where they rest (decision 4). Rejected
  alternative: blocking in bead order (a bead stops before a sample where an earlier bead rests). Blocking makes the
  result depend on the order beads are listed, which the player cannot see; on the fixture it would let 12 of 2,304
  settings solve (no longer unique) and on counterexample 2 it would solve 6 of 48.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned membrane that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G14-03) writes a membrane as small integer data. It loads into
the same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a level with no patch, five patches, an amplitude 5, a frequency 0, a phase 12, every patch pinned, four
   turnable patches, a bead on sample 24, two beads on one sample, a cradle of length 0 or 7, budget 0 or a start that
   already solves, **When** it is loaded, **Then** it is refused with the matching reason code and nothing is
   half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player turns a patch dial, undoes, redoes, restarts or commits. Every input becomes one normalized action; an
illegal one is refused with a reason and a cue and leaves the state exactly as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G14-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** an unpinned patch of phase 11, **When** the player turns its phase dial +1, **Then** its phase is 0 and
   one move is spent; turning it −1 brings it back to 11.
2. **Given** an unpinned patch of frequency 4, **When** the player turns its frequency dial +1, **Then** the action
   is refused (`frequencyStop`) with a bump cue and the fingerprint is unchanged; frequency 1 turned −1 likewise.
3. **Given** a pinned patch, **When** the player turns either of its dials, **Then** the action is refused
   (`pinnedPatch`) with a lock cue.
4. **Given** a dial id that names no dial of the level, **When** the player turns it, **Then** the action is refused
   (`unknownDial`) with a shake cue; a direction other than +1 or −1 is refused (`badDirection`).
5. **Given** a budget of 8 with 8 moves spent, **When** the player turns any dial, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when every bead rests in its cradle, no two beads share a rest and none teeters. A bead
"almost" in its cradle, or two beads sharing one dip, is never "close enough".

**Why this priority**: the product promise is that the resting beads mean the real state.

**Independent Test**: judge at least 8 fixed membranes and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved.
2. **Given** a bead on a crest whose two neighbours are equally lower, **When** the player commits, **Then** the
   outcome is `unsettled` with that bead teetering (counterexample 1).
3. **Given** two beads whose descents end on the same sample inside both cradles, **When** the player commits,
   **Then** the outcome is `unsettled` with both beads colliding (counterexample 2).
4. **Given** a bead with two lower neighbours of different depth, **When** it rolls, **Then** it takes the steeper
   side (counterexample 3).

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit ends nothing silently: the player sees which beads are wrong, can undo, redo or restart, and the state
after undo is exactly the earlier one.

**Why this priority**: trust; the source requires pause, undo and retry always.

**Independent Test**: undo and restart restore the exact earlier fingerprints for a fixed set of at least 10 cases.

**Acceptance Scenarios**:

1. **Given** three accepted turns, **When** the player undoes three times, **Then** the fingerprint equals the start's
   and redo replays them.
2. **Given** a solved commit, **When** the player tries another turn, **Then** it is refused (`levelEnded`).

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the shared validator certifies a level's shortest solution and
the shared product search proves uniqueness or impossibility.

**Why this priority**: R03-G14-02 and R03-G14-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 4 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-22)

`r03-g14-fx-small`: budget 8, three patches and three beads.

| Patch | Amplitude | Frequency | Phase | Turnable |
|---|---|---|---|---|
| 0 | 2 | 4 | 2 | yes |
| 1 | 1 | 1 | 3 | yes |
| 2 | 4 | 2 | 1 | no (pinned) |

Beads start on samples 7, 14 and 20; their cradles are samples 8 … 11, 13 … 16 and 17 … 19. At the start the heights
are 72, 12, −40, −59, −54, −47, −56, −63, −46, 5, 64, 92, 72, 20, −24, −37, −26, −17, −24, −33, −18, 27, 80, 100.
Bead 0 rests at once on sample 7 (−63, below both neighbours), outside its cradle; bead 1 rolls 14 → 15 and rests
there; bead 2 rolls 20 → 19 and rests there. A commit reports `unsettled(teetering: [], outside: [0], colliding: [])`.

The two turnable patches give 48² = 2,304 settings, all reachable by dial steps, and exactly one solves: patch 0
frequency 4 phase 1, patch 1 frequency 3 phase 2 (patch 2 unchanged). Bead 0 rolls 7 → 8, bead 1 14 → 15 → 16 and
bead 2 20 → 19, each into its cradle on distinct samples. The fewest-move witness is 4 steps (patch 0 phase −1;
patch 1 frequency +1 twice and phase −1), reached by 12 shortest sequences (the orders of those steps). The farthest
setting is 18 steps from the start. Over the 2,304 settings the outcomes are: solved 1; a bead outside its cradle and
no collision 410; a bead outside and a collision 1,882; a teetering bead 11 (8 of them with a bead outside, 3 with a
collision as well). The tests pin the start and solution fingerprints and repeat the enumeration.

### Edge Cases

- A phase turn of +1 on phase 11 gives 0, and −1 on phase 0 gives 11 (`RingTurns.stepped`); a frequency turn past 1
  or 4 is refused (`frequencyStop`), never clamped silently.
- A bead whose neighbours are equal to its own height, or higher, rests; a flat stretch never moves a bead.
- A bead teeters only when both neighbours are strictly lower by the same amount; one lower and one equal neighbour
  moves it to the lower one.
- A bead rolls around the ring past sample 23 to sample 0 and back; a cradle may wrap too (start 22, length 4 holds
  samples 22, 23, 0 and 1).
- Two beads may start on neighbouring samples and roll into one rest: that is a collision, never a merge.
- A teetering bead is not also reported as outside or colliding; the other beads are judged as usual.
- A level whose start already solves is refused (`startSolved`).
- A level whose every setting fails must carry `certifiedImpossible: true`; committing then reports `impossible`.
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with
  cue `none`.
- With the budget spent, commit, undo, redo and restart still work; only turns are refused.
- Restart at the start with no moves spent is still accepted as one undoable step (it changes nothing but the history
  and clears redo); a commit repeated without a change returns the same judgement.
- No floating-point value exists in the kernel; every height is a sum of at most 4 products of at most 4 · 16, so no
  integer overflow is possible.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1401-001**: A level MUST be versioned, integer-only data holding 1 … 4 patches (amplitude 1 … 4,
  frequency 1 … 4, phase 0 … 11 each), the pinned patches (1 … 3 patches turnable), 1 … 4 beads on distinct samples
  0 … 23, one cradle per bead (start 0 … 23, length 1 … 6), the budget (1 … 60) and the `certifiedImpossible` flag.
- **FR-R03G1401-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G1401-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g14.<code>` per case: `version`, `id`, `patches`, `amplitude`, `frequency`, `phase`,
  `pinned`, `beads`, `cradle`, `budget` and `startSolved` (11 codes; the plan's data model gives the rule of each).
  The id check MUST use `CurriculumText.isSlug`.
- **FR-R03G1401-004**: Every height MUST come from the shared pinned cosine table
  (`CyclicProfile.cosineTable(steps: 24, scale: 16)`) and every phase step from the shared `RingTurns`; no second
  cosine table, float sine or ring arithmetic is written.
- **FR-R03G1401-005**: The membrane and the roll MUST follow decisions 1 … 3 exactly: the height at sample x is
  Σ A · C[(f · x + 2φ) mod 24] over the patches; a bead moves to the strictly lower neighbour, the lower of two lower
  neighbours, rests when neither is lower and teeters when both are lower by the same amount.
- **FR-R03G1401-006**: The readout MUST give every sample's height; each patch's amplitude, frequency, phase and
  whether it is pinned; each bead's start, descent path, rest sample, cradle, whether it teeters, whether it rests in
  its cradle and whether it collides. It MUST equal an independent evaluation written in the tests.
- **FR-R03G1401-007**: The win predicate MUST hold exactly when no bead teeters, every bead rests in its cradle and no
  two beads rest on the same sample; it depends only on the setting. A constraint form MUST judge a setting given as
  the dial values of the turnable patches decided so far (in patch order): a setting is judged only when every
  turnable patch is decided (every height depends on every patch), and then constraint 0 refutes a teetering bead,
  constraint 1 a bead outside its cradle and constraint 2 a collision. A setting that solves is never refuted.
- **FR-R03G1401-008**: Actions MUST be normalized into `SurfaceSonataAction` (turn, undo, redo, restart, commit) with
  stable dial ids (`f<patch>` for a frequency dial and `p<patch>` for a phase dial, canonical: no sign, no leading
  zero), a direction (+1 or −1) for a turn and a tick; rejections MUST carry a reason and a cue and leave the state
  unchanged. A turn is never refused for what the membrane then shows; it is judged at commit only.
- **FR-R03G1401-009**: Play MUST provide undo and redo by snapshot (every patch's dials and the moves spent), an
  undoable restart to the level's start that resets the moves to 0, and a budget check before any turn only; every
  accepted turn and every restart clears the redo stack; a failed commit MUST leave play open, and a solved commit MUST
  end it.
- **FR-R03G1401-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g14-surface-sonata`, moves (the
  shared `DialTurn`, control 2k for patch k's frequency dial and 2k + 1 for its phase dial) as the turns the level
  allows (each turnable patch in order, frequency before phase, +1 before −1, a frequency turn past a stop left out),
  and the outcome of decision 5.
- **FR-R03G1401-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable settings of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G1401-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `amplitudes` | array | one amplitude 1 … 4 per patch, 1 … 4 patches |
| `frequencies` | array | one frequency 1 … 4 per patch, the start values |
| `phases` | array | one phase 0 … 11 per patch, the start values |
| `pinned` | array | sorted, distinct patch indices; 1 … 3 patches not pinned |
| `beads` | array | 1 … 4 distinct start samples 0 … 23, in bead order |
| `cradleStarts` | array | one cradle start sample 0 … 23 per bead |
| `cradleLengths` | array | one cradle length 1 … 6 per bead |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which fails (see below) |

The settings of the turnable patches number 48^m for m turnable patches, at most 110,592 (`pinned` refuses m = 0 or
m > 3). A level whose start setting already solves is refused (`startSolved`). The refutation behind
`certifiedImpossible` is proven by the solver and compiler (R03-G14-02, 03).

### Key Entities

- **Level**: the stored membrane above.
- **Setting**: the frequency and phase of every patch.
- **Readout**: each sample's height, each patch's dials and pin, each bead's path, rest, cradle and flags.
- **Judgement**: solved, or `unsettled` (the teetering, outside and colliding beads), or impossible.
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G1401-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1401-002**: At least 11 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1401-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1401-004**: The readouts and judgements of at least 8 fixed membranes equal an independent evaluation in
  the test, including a teeter, a collision, a wrapped cradle and a full solution.
- **SC-R03G1401-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1401-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 and one solved setting on the
  certified fixture.
- **SC-R03G1401-007**: On counterexample 1, an exhaustive `ProductSearch` over its turnable patch finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G1401-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same setting with the same fingerprint or is
  rejected at its first stale tick or first refused turn. The fingerprint of play covers the setting, the moves spent
  and the outcome but not the last tick, so the same accepted actions on different ticks give the same fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown dial,
  bad direction, pinned patch, frequency stop, budget exhausted; undo and redo with an empty list are refused as
  nothing to undo or redo.
  - `shakeDial`: an unknown dial (`unknownDial`: an id that is not a canonical `f<k>` or `p<k>` of a patch of the
    level) or a direction other than +1 or −1 (`badDirection`);
  - `lockDial`: a dial of a pinned patch (`pinnedPatch`);
  - `bumpStop`: a frequency turn past 1 or 4 (`frequencyStop`);
  - `flashBudget`: a turn over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The membrane, the patches' dials, the beads, their descent and the glow are
  presented from R03-G14-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer there,
  never mockups, and its Fourier curve meshes, interference heightfields, ribbons and emissive colour are code-only
  procedural art (no image, model or generated asset). Every bead and cradle is also shown by a number and a symbol
  (resting, outside, teetering, colliding), so colour is never required.
- **Limits:** 24 samples, at most 4 patches and 3 turnable (110,592 settings), at most 4 beads, budget 60, cradles of
  at most 6 samples. One judgement sums at most 4 terms per sample over 24 samples and rolls at most 4 beads 23 steps
  each. The judgement digest is defined only for levels of at most 4,096 reachable settings (at most 2 turnable
  patches).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-22; the tests repeat that check.
Each has one turnable patch (patch 0, 48 settings) and one pinned patch (patch 1), budget 6.

1. **A bead balanced on a crest (impossibility certificate).** `r03-g14-cx-teeter`: patch 0 amplitude 4, frequency
   3, phase 2; patch 1 amplitude 4, frequency 3, phase 9; one bead on sample 2 with cradle 7 … 8. All 48 settings
   fail: 42 leave the bead outside its cradle and 6 make it teeter (the start reports `unsettled(teetering: [],
   outside: [0], colliding: [])`); the level must carry `certifiedImpossible: true`, and an exhaustive search finds 0
   solutions. At patch 0 frequency 2 phase 10 (5 steps from the start) the bead sits at height 128 between two
   neighbours at 100: a rule that broke the tie to the right would roll it down into sample 7 and call the level
   solved.
2. **Two beads in one dip (collision).** `r03-g14-cx-clash`: patch 0 amplitude 3, frequency 1, phase 10; patch 1
   amplitude 4, frequency 1, phase 7; beads on samples 3 and 16 with cradles 22 … 23 and 21 … 22. In 5 of the 48
   settings both beads roll into sample 22, inside both cradles, and collide (`unsettled(teetering: [], outside: [],
   colliding: [0, 1])`); no setting solves. A check that ignored collisions would call those 5 solved (the nearest,
   frequency 1 phase 8, is 2 steps from the start; corrected at implement, 2026-12-22).
3. **The steeper side decides (unique puzzle).** `r03-g14-cx-steep`: patch 0 amplitude 2, frequency 4, phase 1;
   patch 1 amplitude 3, frequency 2, phase 5; one bead on sample 2 with cradle 4 … 5. Exactly one setting solves:
   frequency 4 phase 9 (4 phase steps from the start, wrapping 1 → 0 → 11 → 10 → 9). There the bead's neighbours are
   −20 (left) and −24 (right) below its −14; it rolls right to 3 and rests on 4 (−28). A rule that took the first
   lower neighbour (left) would roll it to sample 23 instead and find no solving setting at all.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Surface Sonata rules. None exists. It never
adds a second cosine table, ring arithmetic, puzzle contract, product search, canonical encoding or fingerprint. It is
also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the
differences that make that impossible are (only here do pieces move by descent on the surface):

- **Standing Wave Garden (R03-G10):** walls split a garden into beds whose standing modes lift seeds in place to
  socket windows; a seed never moves along the surface.
- **Sinewave Sculptor (R03-G11):** a loop of summed harmonics must visit windows in cyclic order around voids; the
  profile itself is judged, nothing rolls on it.
- **Polar Waveglass (R03-G09):** lens modes summed into a rim whose crests must sit at gate spokes; crests are judged,
  not descents.
- **Bessel Fountain (R03-G07):** radial drum modes raise a fountain to a target sculpture; no markers, no rolling.
- **Harmonic Helix (R03-G01), Ripple Clockwork (R03-G02), Harmonic Archipelago (R03-G04):** phase offsets for spirals
  touching rings, timed circular waves hitting nodes, and waves building bridges between islands; none has beads that
  descend a summed profile.
- **Amethyst Escape (R02-G07):** a pearl advances through openings of rotating crystal shells; its route is a maze of
  openings, not a descent on heights.

`SurfaceSonataCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `SurfaceSonata`).
- The VisualCore API baseline (only the `harmonicSum`, `descent` and `CyclicDescent` lines added) and the
  documented-API checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `SurfaceSonataCore` and `SurfaceSonataCoreTests` added.
- `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataMembrane.swift`: settings, heights, the roll, the
  readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataPlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/` (level, membrane, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Harmonics.swift` and `CyclicProfile+Descent.swift` with
  `CyclicProfileHarmonicSumTests` and `CyclicProfileDescentTests`, and their lines in
  `docs/api/visualcore-public-api.txt`.
- `.github/workflows/ci.yml`: round-three host group c gains `SurfaceSonata`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G14 joins the thirteen
  round-three games there. It is linked into the app only from R03-G14-10 as a candidate and integrated at X-R03-G14.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Beads, samples, patches and cradles are readable as numbers and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence. The table values used by that enumeration are
  round(16 · cos(15° · m)), none of them within 0.1 of a rounding tie, so they equal the shared table's documented
  rounding.
- The traceability to the two prior completions is the reuse of pieces they used or lifted, all committed and tested:
  Neon Mosaic Route (R03-G12-01, its core and the lifted `TileArrangements` and `CellGrid.isConnected` committed with
  59 + 9 host tests passing; its record waits on the simulator checks) and Spectrum Garden (R03-G13-01, its core and
  the lifted `CellGrid.pairs(between:and:)` and `DialTurn` committed with 57 + 9 host tests passing; its record waits
  on the simulator checks), whose play, rejection, constraint and pinning shapes this kernel follows and whose
  `DialTurn` it uses as its move.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 14948–16012: the design (sections 1–6, lines 14948–15023), the
    prompts (from line 15024), the level manifest (15765–15867), the acceptance scenarios (15869–15952) and the
    cross-model and fault matrix (15953–16005); the argument lines 28120–28138.
  - `docs/catalog/experience-catalog.json`: R03-G14 (golden seed `39f215dcc95b`).
  - Auto-Creator.md section 9.1, the R03-G14 card.
