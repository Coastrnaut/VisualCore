# Feature Specification: R03-G15-01 — Interference Orchard: domain rules and normalized action contract

**Feature Branch**: `r03-g15-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-22

**Status**: Draft

**Ledger gate**: R03-G15-01 (migration ledger, game feature of experience R03-G15) · FR-R03G1501-###,
SC-R03G1501-###, T-R03G1501-###

**Input**: the archived R03-G15-01 `/speckit-specify` prompt (round3.md 5.15.7, line 16094), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Interference Orchard ("Coordinate emitter phases so
growth spots light up on distant trees").

Canonical overrides:

- **Packaging (ADR-0009).** Interference Orchard is experience R03-G15 (`r03-g15.interference-orchard`, premium)
  inside the one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/InterferenceOrchard` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `InterferenceOrchardCore` (the fifteenth round-three core target)
    with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G15 and its gate X-R03-G15.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($2.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G15`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed. The source caps solver depth per world (14, 18, … 50 moves) and the number of distinct controls per world
  (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are R03-G15-02 and R03-G15-03; this
  feature defines the state, actions and predicates those levels use.
- **The source's generic predicate.** The source's win predicate reads "a sampled curve must visit target waypoints in
  order while avoiding forbidden volumes … held for 6 fixed ticks" and its failure predicate names "invalid component
  collisions". Here the waypoints are the growth spots every wave must light together, the forbidden volumes are the
  dormant spots that must stay dark, and the invalid collision is a spot scorched by waves that add up too strongly
  (decisions 3 … 5).
- **Faster gates.** Started on 2026-12-22 while R03-G10-01 … R03-G14-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-22; the kernel builds on them (proposal) and re-implements none of them.
  - **The pinned cosine table** (`Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile.swift`):
    `CyclicProfile.cosineTable(steps:scale:)` gives integer cosines on a ring of `steps` samples; at 24 steps and
    scale 16 it is 16, 15, 14, 11, 8, 4, 0, −4, −8, −11, −14, −15, −16, … (entry m = round(16 · cos(15° · m))).
    `CyclicProfile.harmonicSum` (lifted at R03-G14-01) sums table terms whose index is f · x + offset for one sample
    index x.
  - **Grid cells** (`VisualCoreMath/GridPoint.swift`, `VisualCoreMath/CellGrid.swift`): `GridPoint` holds integer
    coordinates and `CellGrid` rectangular grids with orthogonal neighbours; neither offers a public distance between
    two cells (`GridGraph` in VisualCoreSimulation keeps its Manhattan estimate internal).
  - **Dial steps** (`VisualCoreMath/RingTurns.swift`, `VisualCoreMath/DialTurn.swift`): `RingTurns.stepped` for one
    turn of a phase dial on the 12-step ring, `RingTurns.distance` for the fewest steps, and the shared `DialTurn`
    (one ±1 step of an indexed dial) as the move.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G15-02 and R03-G15-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per turnable emitter, its value
    one of the emitter's 48 dial settings, is the source's "bounded integer-frequency enumeration": a finished search
    with solution count 1 is the uniqueness proof and one with count 0 the impossibility certificate. This feature only
    makes the judgement usable as a constraint test (FR-R03G1501-007); the solver is R03-G15-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest; `SnapshotHistory` for
    undo and redo.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`) and `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`).
  - **Lifts (named at checklist, as the plan's copy check decided).**
    `CyclicProfile.weightedSum(table:weights:indices:)` (`VisualCoreMath/CyclicProfile+WeightedSum.swift`), the sum
    of table terms at arbitrary indices that `CyclicProfile.harmonicSum` and Sinewave Sculptor already write by hand,
    and `GridPoint.manhattanDistance(to:)`
    (`VisualCoreMath/GridPoint+Distance.swift`), the distance `GridGraph` keeps internal and Chrono Constellator writes
    by hand; each with `///` docs, its own tests and its lines in the API baseline (proposal).

## Product meaning

An Interference Orchard level is an **orchard**: a grid of W × H cells (1 … 8 each), drawn as dark ground with fruit
trees under overlapping beams of light. On some cells stand **emitters** (1 … 4); on others stand **spots** (1 … 12),
each a **growth** spot (a bud that must light) or a **dormant** spot (a bud that must stay dark). An emitter has a
**power** p (0 … 3; 0 is off) and a **phase** φ (0 … 11, in twelfths of a turn). The level fixes a **wave number**
k (1 … 6), a **light threshold** T and a **scorch cap** S (1 ≤ T ≤ S ≤ 192).

Every emitter's wave reaches every spot. Its **travel distance** d is the Manhattan distance between the two cells
(|Δx| + |Δy|), and its contribution there is p · C[(k · d + 2φ) mod 24], where C is the pinned 24-step cosine table
at scale 16: the wave's phase at the spot is its emitter's phase delayed by the distance it travelled. A spot's
**intensity** is the sum of the contributions of all emitters, an integer in −192 … 192.

A spot is **scorched** when its intensity is above S, **lit** when it is at least T and at most S, and **dark** when
it is below T. The player turns **emitter dials**: a power dial (+1 or −1, stopping at 0 and 3) or a phase dial (+1
or −1, wrapping 11 ↔ 0). Some emitters are **pinned** and never turn. Every step spends one move of the level's
budget. The level is solved when every growth spot is lit, every dormant spot is dark and no spot is scorched.
Everything is an integer computed on the CPU only; the renderer later draws the beams, the interference field over
the ground and the glowing trees.

### Decisions recorded at specify (autonomous, owner delegation)

1. **An exact integer interference sum.** An intensity is a sum of table lookups, never a sine evaluated in floating
   point; the source's u(t) = Σ A_i sin(ω_i t + φ_i) is quantized to integer powers, phases in twelfths, an integer
   wave number and the pinned 24-step table (the source's "quantize ω_i ratios and phases"). The field does not change
   with time in the truth: the travelling shimmer of the beams is presentation only.
2. **Travel delay by Manhattan distance.** The phase a wave carries to a spot is delayed by k · d table steps, d the
   Manhattan distance on the grid. Distance on the grid is exact and needs no square root; the source's "3D path
   sampling" is the straight-line path of R03-G15-04's beams, which draws the same integer delay.
3. **Inclusive thresholds.** A growth spot lights at exactly T and stays lit up to exactly S; a dormant spot is dark
   only strictly below T. No tolerance band is added (the fixture's solution sits on both bounds: 40 = S and 24 = T).
4. **Scorch fails.** A spot above S is scorched whatever its kind; the judgement reports it and the level is not
   solved (counterexample 1). A scorched spot is reported only as scorched.
5. **Failure.** A commit that does not solve reports `unripe` with the scorched spots (`scorched`), the growth spots
   below T (`unlit`) and the dormant spots at or above T (`woken`), each sorted by spot index. A level marked
   `certifiedImpossible` reports `impossible`. Over budget, turns are refused before they change anything.
6. **The 6-tick hold.** The source asks that the solved state hold for 6 fixed ticks. The truth here is a static
   setting of the dials and the intensities are a function of it, so a solved setting holds for every tick by
   construction; the outcome is decided at commit (as in R03-G07 … R03-G14). The beams' travel animation is
   presentation only (R03-G15-04 and later).
7. **Solutions are counted per setting.** A setting is the power and phase of every emitter. An emitter at power 0
   adds nothing, so its 12 phases give the same intensities; they still count as 12 settings. A level is unique when
   exactly one setting solves, so a level solved only with a turnable emitter off has 12 solving settings and is not
   unique (counterexample 3); the compiler (R03-G15-03) never ships such a level as unique. Every setting of the
   turnable emitters is reachable, so reachable and possible settings agree.
8. **Bounds.** A level has 1 … 4 emitters, 1 … 3 of them turnable (48³ = 110,592 settings, inside the shared
   `FairnessBudget.maxNodes`), and 1 … 12 spots with at least one growth spot; more are refused at load. A level whose
   start already solves is refused: it would need no move.

## Clarifications

### Session 2026-12-22

Resolved autonomously under the owner's standing delegation with the recommended option; each count below was
checked by the independent model of the fixture (2,304 settings).

- Q: Is a wave's travel distance the Manhattan distance, the Chebyshev distance or the squared Euclidean distance
  between the two cells? → A: Manhattan (|Δx| + |Δy|), decision 2. It is the grid's own step count and stays at most
  14, so k · d never needs more than 84 table steps. Rejected: Chebyshev (the fixture would have 2 solving settings,
  so it would not be unique) and squared Euclidean (210 solving settings; squared distances up to 98 alias the delay
  heavily and do not match the straight beams the renderer draws).
- Q: Are the light threshold and the scorch cap inclusive (lit at exactly T and at exactly S) or strict? → A:
  Inclusive, decision 3. The fixture's solution sits on both bounds (40 = S, 24 = T); a strict light threshold would
  leave it with no solving setting. Dormant spots are dark strictly below T, so one integer T separates lit from dark
  with no gap.
- Q: Does the scorch cap apply to every spot, or only to growth spots? → A: Every spot, decision 4; a dormant spot
  above S is reported as scorched, not as woken. The solving set is the same either way (1 on the fixture), but 1,110
  fixture settings put a dormant spot above S, and one rule per intensity range (dark, lit, scorched) keeps the
  readout and the glyphs the same for both kinds of spot.
- Q: Does the power dial stop at 0 and 3, or wrap from 3 to 0? → A: It stops (`powerStop`), like the frequency dial
  of R03-G14. A wrap would put full power one step from off, a jump no single step of light shows; on the fixture it
  would shorten the farthest setting from 17 to 16 steps and leave the witness (4 steps, 12 sequences) unchanged.
- Q: Do an off emitter's 12 phases count as 12 distinct settings, or as one? → A: As 12 settings, decision 7. The
  product search keeps one variable of 48 values per turnable emitter and the play's fingerprint covers the phase the
  player set; 1,008 of the fixture's settings have a turnable emitter off, and merging them would leave 1,369 classes
  that no shared search enumerates. Counterexample 3 shows the consequence, which the compiler must avoid.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned orchard that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G15-03) writes an orchard as small integer data. It loads into
the same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a grid of width 0 or 9, no emitter or five, a power 4, a phase 12, every emitter pinned, four turnable
   emitters, an emitter or spot outside the grid, two pieces on one cell, no growth spot or 13 spots, a wave number 0
   or 7, a light threshold above the scorch cap, a budget 0 or a start that already solves, **When** it is loaded,
   **Then** it is refused with the matching reason code and nothing is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player turns an emitter dial, undoes, redoes, restarts or commits. Every input becomes one normalized action; an
illegal one is refused with a reason and a cue and leaves the state exactly as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G15-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** an unpinned emitter of phase 11, **When** the player turns its phase dial +1, **Then** its phase is 0
   and one move is spent; turning it −1 brings it back to 11.
2. **Given** an unpinned emitter of power 3, **When** the player turns its power dial +1, **Then** the action is
   refused (`powerStop`) with a bump cue and the fingerprint is unchanged; power 0 turned −1 likewise.
3. **Given** a pinned emitter, **When** the player turns either of its dials, **Then** the action is refused
   (`pinnedEmitter`) with a lock cue.
4. **Given** a dial id that names no dial of the level, **When** the player turns it, **Then** the action is refused
   (`unknownDial`) with a shake cue; a direction other than +1 or −1 is refused (`badDirection`).
5. **Given** a budget of 8 with 8 moves spent, **When** the player turns any dial, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when every growth spot is lit, every dormant spot is dark and no spot is scorched. A bud one
unit below the threshold, or one unit above the cap, is never "close enough".

**Why this priority**: the product promise is that the glowing trees mean the real state.

**Independent Test**: judge at least 8 fixed orchards and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution (intensities exactly S and exactly T on its growth spots),
   **When** the player commits, **Then** the outcome is solved.
2. **Given** a growth spot whose waves add up above the scorch cap, **When** the player commits, **Then** the outcome
   is `unripe` with that spot scorched (counterexample 1).
3. **Given** two emitters whose waves reach a spot after different distances, **When** the field is judged, **Then**
   each contribution carries its own travel delay (counterexample 2).
4. **Given** a turnable emitter at power 0, **When** its phase dial turns, **Then** no intensity changes, and each of
   its phases is a distinct setting (counterexample 3).

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit ends nothing silently: the player sees which spots are wrong, can undo, redo or restart, and the state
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

**Why this priority**: R03-G15-02 and R03-G15-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 4 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-22)

`r03-g15-fx-small`: a 6 × 6 orchard, wave number 2, light threshold 24, scorch cap 40, budget 8. Cells are (x, y),
x the column and y the row, both 0 … 5.

| Emitter | Cell | Power | Phase | Turnable |
|---|---|---|---|---|
| 0 | (5, 0) | 1 | 3 | yes |
| 1 | (4, 3) | 3 | 4 | yes |
| 2 | (1, 2) | 2 | 8 | no (pinned) |

| Spot | Cell | Kind | Distance from emitters 0, 1, 2 |
|---|---|---|---|
| 0 | (0, 0) | growth | 5, 7, 3 |
| 1 | (2, 0) | growth | 3, 5, 3 |
| 2 | (4, 5) | dormant | 6, 2, 6 |
| 3 | (3, 0) | dormant | 2, 4, 4 |

At the start the intensities are 62, 12, −32 and −6: spot 0 is scorched and spot 1 unlit, so a commit reports
`unripe(scorched: [0], unlit: [1], woken: [])`. Seven turns are possible at the start (emitter 0 power ±1 and phase
±1; emitter 1 power −1 and phase ±1).

The two turnable emitters give 48² = 2,304 settings, all reachable by dial steps, and exactly one solves: emitter 0
power 2 phase 3, emitter 1 power 2 phase 6 (emitter 2 unchanged), with intensities 40, 24, 0 and 20. The fewest-move
witness is 4 steps (emitter 0 power +1; emitter 1 power −1 and phase +1 twice), reached by 12 shortest sequences (the
orders of those steps). The farthest setting is 17 steps from the start; 1,152 settings lie within 8 steps. Over the
2,304 settings the outcomes are: solved 1; scorched only 466; unlit only 318; woken only 178; scorched and unlit 519;
scorched and woken 370; unlit and woken 322; all three 130. A judgement that ignored scorching would call 70 settings
solved, and one that ignored the travel delay (every contribution read at distance 0) would call none solved. The tests
pin the start and solution fingerprints and repeat the enumeration.

### Edge Cases

- A phase turn of +1 on phase 11 gives 0, and −1 on phase 0 gives 11 (`RingTurns.stepped`); a power turn past 0 or 3
  is refused (`powerStop`), never clamped silently.
- An emitter at power 0 contributes 0 at every spot; turning its phase dial is accepted, costs a move and changes no
  intensity.
- k · d may exceed 24 (at most 6 · 14 = 84); the table index is reduced mod 24, so two spots whose distances differ by
  a multiple of 24 / gcd(k, 24) see the same delay.
- An intensity of exactly T lights a growth spot and wakes a dormant one; exactly S is lit, S + 1 is scorched.
- Only the upper cap scorches: an intensity far below zero (even below −S) is simply dark.
- A scorched spot is not also reported as unlit or woken; the other spots are judged as usual.
- A level whose start already solves is refused (`startSolved`).
- A level whose every setting fails must carry `certifiedImpossible: true`; committing then reports `impossible`.
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with
  cue `none`.
- With the budget spent, commit, undo, redo and restart still work; only turns are refused.
- Restart at the start with no moves spent is still accepted as one undoable step (it changes nothing but the history
  and clears redo); a commit repeated without a change returns the same judgement.
- No floating-point value exists in the kernel; every intensity is a sum of at most 4 products of at most 3 · 16, so
  no integer overflow is possible.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1501-001**: A level MUST be versioned, integer-only data holding the grid size (width and height 1 … 8),
  1 … 4 emitters (cell, power 0 … 3, phase 0 … 11 each), the pinned emitters (1 … 3 emitters turnable), 1 … 12 spots
  (cell and kind, at least one growth spot), all pieces on distinct cells inside the grid, the wave number (1 … 6),
  the light threshold and scorch cap (1 ≤ T ≤ S ≤ 192), the budget (1 … 60) and the `certifiedImpossible` flag.
- **FR-R03G1501-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G1501-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g15.<code>` per case: `version`, `id`, `grid`, `emitters`, `power`, `phase`, `pinned`,
  `spots`, `waveNumber`, `thresholds`, `budget` and `startSolved` (12 codes; the plan's data model gives the rule of
  each). The id check MUST use `CurriculumText.isSlug`.
- **FR-R03G1501-004**: Every contribution MUST come from the shared pinned cosine table
  (`CyclicProfile.cosineTable(steps: 24, scale: 16)`) and every phase step from the shared `RingTurns`; no second
  cosine table, float sine or ring arithmetic is written.
- **FR-R03G1501-005**: The field MUST follow decisions 1 … 4 exactly: the intensity at a spot is
  Σ p · C[(k · d + 2φ) mod 24] over the emitters, d the Manhattan distance from the emitter to the spot; a spot above
  S is scorched, a growth spot is lit at T … S, a dormant spot is dark below T.
- **FR-R03G1501-006**: The readout MUST give every spot's cell, kind, intensity, each emitter's contribution to it and
  whether it is scorched, lit or dark; and each emitter's cell, power, phase and whether it is pinned. It MUST equal an
  independent evaluation written in the tests.
- **FR-R03G1501-007**: The win predicate MUST hold exactly when no spot is scorched, every growth spot is lit and every
  dormant spot is dark; it depends only on the setting. A constraint form MUST judge a setting given as the dial values
  of the turnable emitters decided so far (in emitter order): a setting is judged only when every turnable emitter is
  decided (every intensity depends on every emitter), and then constraint 0 refutes a scorched spot, constraint 1 an
  unlit growth spot and constraint 2 a woken dormant spot. A setting that solves is never refuted.
- **FR-R03G1501-008**: Actions MUST be normalized into `InterferenceOrchardAction` (turn, undo, redo, restart, commit)
  with stable dial ids (`a<emitter>` for a power dial and `p<emitter>` for a phase dial, canonical: no sign, no leading
  zero), a direction (+1 or −1) for a turn and a tick; rejections MUST carry a reason and a cue and leave the state
  unchanged. A turn is never refused for what the orchard then shows; it is judged at commit only.
- **FR-R03G1501-009**: Play MUST provide undo and redo by snapshot (every emitter's dials and the moves spent), an
  undoable restart to the level's start that resets the moves to 0, and a budget check before any turn only; every
  accepted turn and every restart clears the redo stack; a failed commit MUST leave play open, and a solved commit MUST
  end it.
- **FR-R03G1501-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g15-interference-orchard`, moves
  (the shared `DialTurn`, control 2k for emitter k's power dial and 2k + 1 for its phase dial) as the turns the level
  allows (each turnable emitter in order, power before phase, +1 before −1, a power turn past a stop left out), and the
  outcome of decision 5.
- **FR-R03G1501-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable settings of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G1501-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `width`, `height` | integer | 1 … 8 each |
| `emitterCells` | array | 1 … 4 cells `[x, y]` inside the grid, in emitter order |
| `powers` | array | one power 0 … 3 per emitter, the start values |
| `phases` | array | one phase 0 … 11 per emitter, the start values |
| `pinned` | array | sorted, distinct emitter indices; 1 … 3 emitters not pinned |
| `spotCells` | array | 1 … 12 cells `[x, y]` inside the grid, in spot order |
| `growth` | array | one boolean per spot (true: growth, false: dormant); at least one true |
| `waveNumber` | integer | 1 … 6 |
| `lightThreshold`, `scorchCap` | integer | 1 ≤ lightThreshold ≤ scorchCap ≤ 192 |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which fails (see below) |

Emitter and spot cells are pairwise distinct. The settings of the turnable emitters number 48^m for m turnable
emitters, at most 110,592 (`pinned` refuses m = 0 or m > 3). A level whose start setting already solves is refused
(`startSolved`). The refutation behind `certifiedImpossible` is proven by the solver and compiler (R03-G15-02, 03).

### Key Entities

- **Level**: the stored orchard above.
- **Setting**: the power and phase of every emitter.
- **Readout**: each spot's intensity, contributions and state; each emitter's dials and pin.
- **Judgement**: solved, or `unripe` (the scorched, unlit and woken spots), or impossible.
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G1501-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1501-002**: At least 12 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1501-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1501-004**: The readouts and judgements of at least 8 fixed orchards equal an independent evaluation in the
  test, including a scorched spot, a woken spot, both threshold bounds and a full solution.
- **SC-R03G1501-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1501-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 and one solved setting on the
  certified fixture.
- **SC-R03G1501-007**: On counterexample 1, an exhaustive `ProductSearch` over its turnable emitter finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G1501-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same setting with the same fingerprint or is
  rejected at its first stale tick or first refused turn. The fingerprint of play covers the setting, the moves spent
  and the outcome but not the last tick, so the same accepted actions on different ticks give the same fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown dial,
  bad direction, pinned emitter, power stop, budget exhausted; undo and redo with an empty list are refused as nothing
  to undo or redo.
  - `shakeDial`: an unknown dial (`unknownDial`: an id that is not a canonical `a<k>` or `p<k>` of an emitter of the
    level) or a direction other than +1 or −1 (`badDirection`);
  - `lockDial`: a dial of a pinned emitter (`pinnedEmitter`);
  - `bumpStop`: a power turn past 0 or 3 (`powerStop`);
  - `flashBudget`: a turn over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The orchard, the emitters' dials, the beams, the interference field and the
  glowing trees are presented from R03-G15-04 on; the renderer's acceptance uses actual screenshots captured from the
  GL renderer there, never mockups, and its parallel-transport ribbons, interference colour and normal-based emission
  are code-only procedural art (no image, model or generated asset). Every spot is also shown by a number and a symbol
  (lit, dark, scorched; growth or dormant), so colour is never required.
- **Limits:** grids of at most 8 × 8, at most 4 emitters and 3 turnable (110,592 settings), at most 12 spots, budget
  60. One judgement sums at most 4 terms per spot over at most 12 spots. The judgement digest is defined only for
  levels of at most 4,096 reachable settings (at most 2 turnable emitters).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-22; the tests repeat that check.
Each is a 4 × 4 orchard of wave number 2 with one turnable emitter (emitter 0, 48 settings) and one pinned emitter
(emitter 1), budget 6.

1. **Too much light (impossibility certificate).** `r03-g15-cx-scorch`: emitter 0 on (2, 3) power 2 phase 11;
   emitter 1 on (3, 0) power 1 phase 2; growth spots on (1, 2) and (3, 2); light threshold 20, scorch cap 24. All 48
   settings fail: 45 leave a growth spot unlit and 3 scorch one (the start reports `unripe(scorched: [], unlit: [0],
   woken: [])` with intensities 12 and 20); the level must carry `certifiedImpossible: true`, and an exhaustive search
   finds 0 solutions. A judgement that ignored scorching would call power 3 phases 9, 10 and 11 solved (intensities
   26 and 34, 32 and 40, 26 and 34); the nearest, power 3 phase 11, is 1 step from the start.
2. **The distance decides (unique puzzle).** `r03-g15-cx-delay`: emitter 0 on (3, 1) power 3 phase 2; emitter 1 on
   (3, 2) power 3 phase 5; growth spots on (0, 2) and (0, 3), at distances 4 and 5 from emitter 0 and 3 and 4 from
   emitter 1; light threshold 16, scorch cap 28. Exactly one setting solves: power 3 phase 9 (5 phase steps from the
   start, wrapping 2 → 1 → 0 → 11 → 10 → 9), with intensities 18 and 24. A judgement that read every wave without its
   travel delay would find no solving setting at all.
3. **A silent emitter has 12 phases (not unique).** `r03-g15-cx-off`: emitter 0 on (0, 2) power 3 phase 8; emitter 1
   on (2, 0) power 2 phase 0; growth spots on (0, 0) and (3, 1) and a dormant spot on (2, 3); light threshold 12,
   scorch cap 28. The start scorches all three spots (40, 64, 42). Exactly the 12 settings with emitter 0 at power 0
   solve (intensities 16, 16, 0, whatever the phase); the nearest is power 0 phase 8, 3 steps away. Counted per
   setting (decision 7), the level has 12 solutions and is not unique; a count that merged an off emitter's phases
   would call it unique.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Interference Orchard rules. None exists.
It never adds a second cosine table, ring arithmetic, puzzle contract, product search, canonical encoding or
fingerprint. It is also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing
game; the differences that make that impossible are (only here does a contribution's phase depend on the distance it
travels):

- **Spectrum Garden (R03-G13):** lamps shine hues of Z₁₂ through panes to adjacent flowers, summed mod 12; no
  amplitude, no distance, no threshold.
- **Surface Sonata (R03-G14):** a summed profile on a ring of 24 samples with beads descending it; the profile's phase
  is the sample index times a frequency, not a travel distance, and pieces move.
- **Polar Waveglass (R03-G09) and Sinewave Sculptor (R03-G11):** summed harmonics form a closed rim or loop whose
  crests or windows are judged; no sources at places on a grid.
- **Standing Wave Garden (R03-G10):** standing modes inside walled beds lift seeds in place; no travelling waves.
- **Phase Prism (R03-G08):** light packets through quarter-turn couplers with exact intensities over 4^layer; the
  phase comes from a crystal's arm and dial, not from distance on a grid.
- **Ripple Clockwork (R03-G02):** gears trace a timed path that must hit nodes at exact integer distances within a
  hold; nothing sums the waves of several sources at a spot.
- **Bessel Fountain (R03-G07), Harmonic Helix (R03-G01), Harmonic Archipelago (R03-G04):** drum modes, spiral phase
  offsets and island bridges; none sums delayed contributions against thresholds.

`InterferenceOrchardCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `InterferenceOrchard`).
- The VisualCore API baseline (only the `weightedSum` and `manhattanDistance` lines added) and the documented-API
  checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `InterferenceOrchardCore` and `InterferenceOrchardCoreTests`
  added.
- `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardField.swift`: settings, intensities, the
  readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardPlay.swift`: actions, rejections, play,
  undo, redo and restart.
- `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardPuzzle.swift`: the `PuzzleRules`
  conformance.
- Tests in `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/` (level, field, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+WeightedSum.swift` and `GridPoint+Distance.swift`, with
  `CyclicProfileWeightedSumTests` and `GridPointDistanceTests` and their lines in `docs/api/visualcore-public-api.txt`.
- `.github/workflows/ci.yml`: round-three host group c gains `InterferenceOrchard`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G15 joins the fourteen
  round-three games there. It is linked into the app only from R03-G15-10 as a candidate and integrated at X-R03-G15.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Spots, emitters and their states are readable as numbers and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence. The table values used by that enumeration are
  round(16 · cos(15° · m)), none of them within 0.1 of a rounding tie, so they equal the shared table's documented
  rounding.
- The traceability to the two prior completions is the reuse of pieces they used or lifted, all committed and tested:
  Spectrum Garden (R03-G13-01, its core and the lifted `CellGrid.pairs(between:and:)` and `DialTurn` committed with
  57 + 9 host tests passing; its record waits on the simulator checks) and Surface Sonata (R03-G14-01, its core and
  the lifted `CyclicProfile.harmonicSum` and `CyclicProfile.descent` committed with 64 + 14 host tests passing; its
  record waits on the simulator checks), whose play, rejection, constraint and pinning shapes this kernel follows and
  whose `DialTurn` it uses as its move.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 16013–17077: the design (sections 5.15.1–5.15.6, lines
    16013–16091), the prompts (from line 16092), the level manifest (16830–16933), the acceptance scenarios
    (16934–17017) and the cross-model and fault matrix (17018–17070); the argument lines 28150–28170.
  - `docs/catalog/experience-catalog.json`: R03-G15 (golden seed `94f88079e3ed`).
  - Auto-Creator.md section 9.1, the R03-G15 card.
