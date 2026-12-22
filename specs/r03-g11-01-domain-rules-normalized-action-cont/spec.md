# Feature Specification: R03-G11-01 — Sinewave Sculptor: domain rules and normalized action contract

**Feature Branch**: `r03-g11-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-22

**Status**: Draft

**Ledger gate**: R03-G11-01 (migration ledger, game feature of experience R03-G11) · FR-R03G1101-###,
SC-R03G1101-###, T-R03G1101-###

**Input**: the archived R03-G11-01 `/speckit-specify` prompt (round3.md 5.11.7, line 11834), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Sinewave Sculptor ("Add harmonics to shape a luminous
loop into a specified silhouette").

Canonical overrides:

- **Packaging (ADR-0009).** Sinewave Sculptor is experience R03-G11 (`r03-g11.sinewave-sculptor`, premium) inside the
  one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/SinewaveSculptor` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `SinewaveSculptorCore` (the eleventh round-three core target) with
    its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G11 and its gate X-R03-G11.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($2.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G11`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "harmonic field config" index. The source caps solver depth per world (14, 18, … 50 moves) and the
  number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver
  are R03-G11-02 and R03-G11-03; this feature defines the state, actions and predicates those levels use.
- **Faster gates.** Started on 2026-12-22 while R03-G10-01 waits on an owner step (Developer Tools access, its
  simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on either gate's open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-22; the kernel builds on them (proposal) and re-implements none of them.
  - **Integer cosine table** (`Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile.swift`, lifted at
    R03-G09-01): `CyclicProfile.cosineTable(steps:scale:)` derives an exact scaled cosine table from
    `HarmonicKernel.sinCos`; the loop's 24-entry table (decision 2) is that table at 24 steps and scale 32, and its
    sine is the same table read a quarter turn (6 entries) later. No platform `sin` or `cos` is used.
    `IntervalModes` (`VisualCoreMath/IntervalModes.swift`, committed for R03-G10-01) builds interval sine tables the
    same way; the plan chose `CyclicProfile` (research S3).
  - **Ring arithmetic** (`VisualCoreMath/RingTurns.swift`): `RingTurns.distance`, `RingTurns.stepped` and
    `RingTurns.plan`; each phase dial is a ring over its allowed list. Amplitude dials do not wrap (decision 5); their
    distance is the plain index difference.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G11-02 and R03-G11-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per adjustable dial is exactly
    the source's "bounded integer-frequency enumeration": a finished search with solution count 1 is a uniqueness
    proof and one with count 0 the impossibility certificate. This feature only makes the judgement usable as a prefix
    test (FR-R03G1101-007); the solver is R03-G11-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`), `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`) and `SteppedDrag` (`VisualCoreScenes/SteppedControls.swift`,
    for the amplitude and phase dials of R03-G11-06).
  - **Not reused, on purpose:** `PolylineCourse` and `SegmentDistance` (`VisualCoreMath`, Harmonic Archipelago's and
    Harmonic Helix's course judgement) work on `Double` distances to spheres and capsules with an `uncertain` verdict;
    here every sample is an integer point and windows and voids are axis-aligned integer boxes, so an exact integer
    test decides every contact and no verdict is uncertain. The plan found no such test in committed code and lifts
    it into `VisualCoreMath` as `GridBox2`, with the in-order match on a cycle as `CyclicOrder` (research S1, S2).

## Product meaning

A Sinewave Sculptor level is a **loop**: a closed curve traced by a sum of **harmonics**, drawn as 24 **samples**
j = 0 … 23 joined in order into a closed chain of 24 **edges** (edge j joins sample j and sample j + 1, edge 23 joins
sample 23 and sample 0). Each harmonic i has a fixed whole **frequency** fᵢ (−6 … 6, not 0), an **amplitude** aᵢ
(0 … 8) and a **phase** pᵢ (0 … 23, in 15° steps). Sample j is the integer point

  x_j = Σᵢ aᵢ · C[(fᵢ · j + pᵢ) mod 24],   y_j = Σᵢ aᵢ · C[(fᵢ · j + pᵢ − 6) mod 24]

where C is a pinned table of 24 integers (32 · cos(k · 15°), rounded). A harmonic with amplitude 0 is **silent**: it is
not part of the loop yet. Every harmonic is a small circle turning fᵢ times per loop, positive frequencies one way and
negative the other, so adding harmonics bends a plain circle into petals, corners and inner loops: the "molten
jewelry" of the source.

The level asks for a **silhouette**: an ordered list of **windows** (integer boxes) the loop must pass through in that
order, and **voids** (integer boxes) the loop must not touch. The player **adds** a harmonic (steps its amplitude up
from 0), **removes** it (back to 0), **tunes** its amplitude and **turns** its phase. The player commits when the loop
is right. Everything is an integer computed on the CPU only; the renderer later draws the loop as a glowing 3D ribbon
with the harmonics as orbiting charms.

### Decisions recorded at specify (autonomous, owner delegation)

1. **A sampled loop.** The source's "sampled curve" is taken literally: the truth is the closed chain of 24 samples
   and its straight edges. The smooth ribbon drawn later is presentation; it never decides a contact.
2. **The pinned cosine table.** C[k] for k = 0 … 23 is 32, 31, 28, 23, 16, 8, 0, −8, −16, −23, −28, −31, −32, −31,
   −28, −23, −16, −8, 0, 8, 16, 23, 28, 31: `CyclicProfile.cosineTable(steps: 24, scale: 32)` (32 · cos, rounded half
   even; the nearest entry to a tie is 0.28 away), pinned by the tests. The sine of entry k is entry (k − 6) mod 24.
3. **Phases are whole samples.** A phase step turns a harmonic by 15°, one twenty-fourth of a turn. Shifting every
   phase together would only re-label the samples, so levels keep at least one harmonic's phase fixed (usually the
   fundamental), which anchors the labels.
4. **Windows in order, starting anywhere.** The loop meets the windows when there are samples s₀ < s₁ < … < sₙ₋₁ <
   s₀ + 24 (indices taken mod 24) with sample sₖ inside window k; the boxes are inclusive. One sample serves at most one
   window, and the loop's own direction decides the order: a loop that turns the other way passes the same windows in
   the reverse order and misses (counterexample 1).
5. **Amplitudes stop; phases wrap.** An amplitude dial steps over its sorted allowed amplitudes and stops at either
   end (`amplitudeStop`); a phase dial steps over its sorted allowed phases as a ring. A silent harmonic's phase can
   still be turned (the dim charm turns); it changes nothing until the harmonic is added.
6. **Edges, not samples, touch voids.** An edge touches a void when the straight segment between its two samples
   meets the box (inclusive), even when both samples are outside it (counterexample 2). This is the source's "adaptive
   swept-segment collision" made exact: the test is a few integer comparisons and cross products, never a tolerance.
7. **The 6-tick hold.** The source asks that the solved state hold for 6 fixed ticks. The truth here is a static
   setting, so a solved setting holds for every tick by construction; the outcome is decided at commit (as in R03-G07
   … R03-G10). The evolving loop is presentation only (R03-G11-04 and later).
8. **Failure.** A commit that does not solve reports the first failure in a fixed order: if the windows are not met,
   `missedWindow` with the first window that no start reaches (the most windows any start meets in order); otherwise,
   for each void in stored order, the first edge in sample order that touches it (`voidTouched`, with the void and the
   edge). A level marked `certifiedImpossible` reports `impossible`. Over budget, dial steps are refused before they
   change anything.
9. **Reach and settings bounds.** The sum of the harmonics' largest allowed amplitudes is at most 16, so every
   coordinate lies within −512 … 512; boxes lie within −512 … 512. A level has at most 1,000,000 settings (the product
   of the adjustable dials' list sizes), inside the shared `FairnessBudget.maxNodes`; larger levels are refused at load.
10. **Solutions are counted per setting.** Two settings that differ only in a silent harmonic's phase draw the same
    loop; when both solve, the level is non-unique, and R03-G11-03 refuses it.

## Clarifications

### Session 2026-12-22

Five questions, each resolved autonomously under the owner's standing delegation with the recommended option and
checked against committed code or an enumeration of every setting (the independent model of the specify step).

- Q: Is turning the phase of a silent harmonic (amplitude 0) accepted or refused? → A: Accepted, and it spends a move
  (decision 5). Rejected alternative: refuse it (`silentHarmonic`). That would make the legal moves depend on another
  dial's value, so `PuzzleRules.moves`, the product-search variables and undo would all need a coupled rule. The
  enumeration shows nothing is gained: the fixture keeps 576 settings, one solution and a shortest witness of 4 either
  way, because its witness turns a harmonic only after adding it. The equal loops this allows are handled by Q5.
- Q: May the in-order window match start at any sample, or must it start at sample 0? → A: At any sample (decision 4).
  Rejected alternative: from sample 0 only. Then the labels of the samples, which a player never sees, would decide the
  outcome: listing counterexample 1's windows in the loop's own order but starting from another window gives 17 solving
  settings of 24 with any start and only 3 when the match must start at sample 0. The fixture has 1 solution either way.
- Q: What are the stable control ids and their order? → A: `harmonic<i>.amplitude` and `harmonic<i>.phase` for harmonic
  index i (0-based, in stored order), ordered by harmonic with the amplitude before the phase (FR-R03G1101-008); ids are
  canonical (no sign, no leading zero), matched exactly, and anything else is `unknownControl`. Rejected alternative:
  ids by frequency (`f-2.phase`): frequencies are signed and may change between level versions, while the index is the
  stored order the prefix judgement and the product search already follow.
- Q: Are voids judged against the loop's edges or only its samples? → A: Against the edges (decision 6). Rejected
  alternative: samples only. On the fixture it would let a second setting through (2 solutions instead of 1): the
  setting of counterexample 2, whose edge 13 cuts the void while its 24 samples are all clear. The drawn ribbon would
  then pass visibly through a void that the rules call clear.
- Q: Are solutions counted by setting or by distinct loop? → A: By setting (decision 10), as in R03-G10-01 and the
  shared `ProductSearch`, whose variables are the dials. Rejected alternative: by distinct loop, which needs a
  canonical form of the loop inside the search. A level unique per setting is also unique per loop, so the per-setting
  rule is the stricter one and keeps every level it accepts honest; the fixture's 576 settings draw 325 distinct loops,
  and its one solving setting is also its one solving loop.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned loop that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G11-03) writes a loop as small integer data. It loads into the
same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a level with a frequency 0, two harmonics of the same frequency, an amplitude 9, a phase 24, a reach above
   16, a window with lo > hi, no window, or more than 1,000,000 settings, **When** it is loaded, **Then** it is refused
   with the matching reason code and nothing is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player adds, removes or tunes a harmonic, turns its phase, undoes, redoes, restarts or commits. Every input becomes
one normalized action; an illegal one is refused with a reason and a cue and leaves the state exactly as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G11-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** a phase dial at the last allowed phase, **When** the player steps it +1, **Then** it is the first allowed
   phase and one move is spent.
2. **Given** an amplitude at its largest allowed value, **When** the player steps it +1, **Then** the action is refused
   (`amplitudeStop`) with a stop cue and the fingerprint is unchanged.
3. **Given** a harmonic whose phase list has one entry, **When** the player turns it, **Then** the action is refused
   (`fixedDial`) with a lock cue.
4. **Given** a budget of 6 with 6 moves spent, **When** the player steps any dial, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when the loop meets every window in order and no edge touches a void. A sample one unit
outside a window, an edge that grazes a void's corner between two clear samples, or windows met in the wrong order are
never "close enough".

**Why this priority**: the product promise is that the glowing loop means the real state.

**Independent Test**: judge at least 8 fixed loops and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved.
2. **Given** the fixture's other window-meeting setting, **When** the player commits, **Then** the outcome names the
   void and the edge that cuts it although both of the edge's samples are clear (counterexample 2).
3. **Given** two windows that only one sample can reach, **When** the player commits, **Then** the outcome is
   `missedWindow` with the second of them (counterexample 3).

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit ends nothing silently: the player sees the reason, can undo, redo or restart, and the state after undo
is exactly the earlier one.

**Why this priority**: trust; the source requires pause, undo and retry always.

**Independent Test**: undo and restart restore the exact earlier fingerprints for a fixed set of at least 10 cases.

**Acceptance Scenarios**:

1. **Given** three accepted steps, **When** the player undoes three times, **Then** the fingerprint equals the start's
   and redo replays them.
2. **Given** a solved commit, **When** the player tries another step, **Then** it is refused (`levelEnded`).

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the shared validator certifies a level's shortest solution and
the shared product search proves uniqueness or impossibility.

**Why this priority**: R03-G11-02 and R03-G11-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 4 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-22)

Budget 6. Three harmonics:

- Harmonic 0 (the fundamental): frequency 1, amplitude 6 (fixed), phase 0 (fixed).
- Harmonic 1: frequency −2, amplitudes 0, 1, 2, 3 (start 0), phases 0, 3, 6, … 21 (8 phases, start 0).
- Harmonic 2: frequency 3, amplitudes 0, 1, 2 (start 0), phases 0, 4, 8, … 20 (6 phases, start 0).
- Windows in order: (x 208 … 240, y −16 … 16), (x −192 … −160, y −128 … −96), (x 144 … 176, y −64 … −32).
- One void: x −212 … −188, y −68 … −44.

At the start the loop is the plain circle of radius 192 (samples (192, 0), (186, 48), …): no sample reaches x ≥ 208 and
the commit fails with `missedWindow(window: 0)`. Of the 1 · 32 · 18 = 576 settings exactly one solves: harmonic 1 at
amplitude 1 and phase 0, harmonic 2 at amplitude 1 and phase 16. Its samples 1 (222, 1), 14 (−180, −108) and 22
(156, −52) meet the three windows in order and no edge touches the void. The fewest-move witness is: add harmonic 1,
add harmonic 2, turn harmonic 2's phase −1 twice (0 → 20 → 16 on its ring): 4 moves, both kinds of dial, with 12
shortest orderings. The only other setting that meets the windows (harmonic 1 at phase 6, harmonic 2 at phase 20) is
refuted by the void (counterexample 2). Over all 576 settings the coordinates stay within −352 … 352. The tests pin
the start and solution fingerprints and repeat the enumeration.

### Edge Cases

- A silent harmonic contributes nothing whatever its phase; turning its phase is accepted and spends a move.
- Phase steps wrap on the sorted allowed list; amplitude steps stop at the list's ends (`amplitudeStop`).
- A sample exactly on a window's or void's edge is inside it: boxes are inclusive.
- An edge that touches a void only at one corner point touches it.
- Two consecutive samples can coincide (an edge of length 0, for example when every amplitude is 0 and all samples sit
  at the origin); such an edge touches a void when its point lies in the box, and a coinciding sample still serves at
  most one window.
- The windows may be met starting at any sample; a level that lists the windows against the loop's turning direction
  misses even if every window is visited (counterexample 1).
- Two settings that differ only in a silent harmonic's phase draw the same loop; the solution count is per setting
  (decision 10).
- A level with no adjustable dial has exactly one setting; it may not carry `certifiedImpossible: true`.
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with cue
  `none`.
- A level whose every setting is refuted must carry `certifiedImpossible: true`; committing then reports `impossible`.
- With the budget spent, commit, undo, redo and restart still work; only dial steps are refused.
- Restart at the start setting with no moves spent is still accepted as one undoable step (it changes nothing but the
  history and clears redo); a commit repeated without a change returns the same judgement.
- A NaN or infinite value cannot occur: there is no floating-point value in the kernel; integer overflow is excluded by
  the limits (a coordinate is at most 16 · 32 = 512 in magnitude and a cross product of two edge and box vectors at
  most 4 · 1024² in magnitude).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1101-001**: A level MUST be versioned, integer-only data holding the harmonics (1 … 6, each with a
  frequency −6 … 6 other than 0, distinct across harmonics, a start amplitude and allowed amplitudes ⊆ 0 … 8 with at
  least one above 0, and a start phase and allowed phases ⊆ 0 … 23), the ordered windows, the voids, the budget
  (1 … 60) and the `certifiedImpossible` flag.
- **FR-R03G1101-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G1101-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g11.<code>` per case: `version`, `id`, `harmonicCount`, `frequency`, `amplitude`, `phase`,
  `reach`, `windowCount`, `window`, `voidCount`, `void`, `budget`, `impossibleFlag` and `settings` (14 codes; the
  plan's data model gives the rule of each).
- **FR-R03G1101-004**: A sample MUST be the exact integer point of the formula in "Product meaning" with the pinned
  table of decision 2; the table MUST come from `CyclicProfile.cosineTable(steps: 24, scale: 32)` and be pinned by a
  test that compares all 24 entries. The window match MUST use the shared `CyclicOrder` and the edge contacts the
  shared `GridBox2` (both lifted into `VisualCoreMath` by this feature, documented, baselined and tested).
- **FR-R03G1101-005**: Phase distances MUST come from `RingTurns` (each phase dial a ring over its allowed list);
  amplitude distances MUST be the index difference on the allowed list (no wrap); the id check MUST use
  `CurriculumText.isSlug`.
- **FR-R03G1101-006**: The readout MUST give every harmonic's frequency, amplitude, phase and whether it is silent, all
  24 samples, the samples that meet the windows (the first start in sample order that meets them, or none) and every
  void contact (void and edge); the edge-box test MUST be exact in integers and tested against an independent
  evaluation.
- **FR-R03G1101-007**: The win predicate MUST hold when the loop meets every window in order (decision 4) and no edge
  touches a void (decision 6). It depends only on the setting. A prefix form MUST judge a partial setting given as the
  adjustable dials decided so far, in harmonic order with the amplitude before the phase: a harmonic whose dials are
  all decided adds its exact contribution; one whose amplitude a is decided but phase is not may add anything within
  ±32 · a on each axis; one with nothing decided anything within ±32 times its largest allowed amplitude. The prefix
  is refuted (constraint 0) when no start meets the windows in order even with every sample allowed anywhere inside
  its resulting reach box; voids (constraint 1 + v for void v) are judged on complete settings only. A prefix that
  could still be completed into a solution is never refuted.
- **FR-R03G1101-008**: Actions MUST be normalized into `SinewaveSculptorAction` (amplitude step, phase step, undo,
  redo, restart, commit) with a stable control id (`harmonic<i>.amplitude`, `harmonic<i>.phase`), a tick and a
  direction ±1; rejections MUST carry a reason and a cue and leave the state unchanged; the controls are ordered by
  harmonic, amplitude before phase; an id is matched exactly in its canonical form (index without sign or leading
  zero), anything else is `unknownControl`. A step is never refused for what the new loop misses or touches; windows
  and voids are judged at commit only.
- **FR-R03G1101-009**: Play MUST provide undo and redo by snapshot (every harmonic's amplitude and phase and the moves
  spent), an undoable restart to the level's start that resets the moves to 0, and a budget check before any dial step
  only; every accepted dial step and every restart clears the redo stack; a failed commit MUST leave play open, and a
  solved commit MUST end it.
- **FR-R03G1101-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g11-sinewave-sculptor`, moves as the
  ±1 dial steps the dials allow (amplitudes without wrap, phases on their rings), and the outcome of decision 8.
- **FR-R03G1101-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable settings of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G1101-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `harmonics` | array | 1 … 6 of `{frequency, amplitude, allowedAmplitudes, phase, allowedPhases}` |
| ↳ `frequency` | integer | −6 … 6, not 0; distinct across harmonics |
| ↳ `allowedAmplitudes` | array | sorted, distinct, within 0 … 8, containing the start and one value above 0 |
| ↳ `allowedPhases` | array | sorted, distinct, within 0 … 23, containing the start |
| `windows` | array | 1 … 8 of `{xLo, xHi, yLo, yHi}`; −512 ≤ lo ≤ hi ≤ 512 on both axes; order matters |
| `voids` | array | 0 … 8 of `{xLo, xHi, yLo, yHi}`, same bounds |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which is refuted (see below) |

The sum over the harmonics of their largest allowed amplitude is at most 16 (`reach`). `certifiedImpossible` is
refused at load (`impossibleFlag`) when the level has no adjustable dial; the refutation itself is proven by the solver
and compiler (R03-G11-02, 03).

### Key Entities

- **Level**: the stored loop above.
- **Setting**: every harmonic's amplitude and phase.
- **Readout**: the harmonics (silent or not), the 24 samples, the window samples and the void contacts.
- **Judgement**: solved, or the first failure (missed window, touched void with edge, impossible).
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G1101-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1101-002**: At least 14 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1101-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1101-004**: The readouts and judgements of at least 8 fixed loops equal an independent evaluation in the
  test, and the 24 table entries equal their pinned values.
- **SC-R03G1101-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1101-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 and one solved setting on the
  certified fixture.
- **SC-R03G1101-007**: On counterexample 1, an exhaustive `ProductSearch` over its adjustable dials finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G1101-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same setting (dial steps commute while none is
  refused) with the same fingerprint or is rejected at its first stale tick or first refused step. The fingerprint of
  play covers the setting, the moves spent and the outcome but not the last tick, so the same accepted actions on
  different ticks give the same fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  control, bad direction, fixed dial, amplitude stop, budget exhausted; undo and redo with an empty list are refused as
  nothing to undo or redo.
  - `shakeCharm`: an unknown control (`unknownControl`: an id other than `harmonic<i>.amplitude` or
    `harmonic<i>.phase` for an existing harmonic i) or a direction other than ±1 (`badDirection`);
  - `lockCharm`: a dial with one allowed value (`fixedDial`);
  - `stopCharm`: an amplitude step past either end of its allowed list (`amplitudeStop`);
  - `flashBudget`: a step over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The loop, the charms, the windows and the voids are presented from R03-G11-04
  on; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never mockups, and its
  smooth 3D Fourier curves, parallel-transport ribbons, interference colour and emissive light are code-only
  procedural art (no image, model or generated asset).
- **Limits:** 6 harmonics (12 dials; the 1,000,000-setting bound limits how many are adjustable), 24 samples and 24
  edges, 8 windows, 8 voids, budget 60, reach 16. One judgement evaluates 24 samples (at most 6 table look-ups each), at
  most 24 starts of the in-order window match (24 · 24 box tests) and at most 8 · 24 edge-box tests. A level has at most
  1,000,000 settings. The judgement digest is defined only for levels of at most 4,096 reachable settings.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-22; the tests repeat that check.

1. **The windows' order is part of the silhouette (impossibility certificate).** Harmonic 0: frequency 1, amplitude 6,
   phase 0 (fixed); harmonic 1: frequency −2, amplitudes 0, 1, 2, phases 0, 3, … 21 (start 0, 0). Windows in order:
   (x 160 … 224, y −32 … 32), (x −128 … −64, y −192 … −128), (x −128 … −64, y 128 … 192): the loop's right side, then
   lower left, then upper left. The loop turns the other way (a harmonic of frequency −2 and amplitude at most 2 cannot
   reverse a fundamental of amplitude 6), so it reaches upper left before lower left; all 24 settings are refuted
   although many visit all three windows. A level that keeps this silhouette must carry `certifiedImpossible: true`.
   Listing the same windows in the loop's own order (right, upper left, lower left) makes 17 of the 24 settings solve.
2. **An edge cuts a void between two clear samples.** The certified fixture with harmonic 1 at phase 6 and harmonic 2
   at phase 20 (both amplitude 1) meets all three windows in order, and none of its samples lies in the void, but edge
   13, from (−201, −12) to (−168, −96), passes through the void (x −212 … −188, y −68 … −44). The kernel reports
   `failed(.voidTouched(void: 0, edge: 13))`; a test of the samples alone would have called it solved.
3. **One sample cannot serve two windows.** The certified fixture at its solution, with two more windows after the
   three: (x 204 … 212, y −32 … −24) and (x 206 … 214, y −30 … −20). Only sample 0, at (208, −28), lies in either; it
   can serve the fourth window, after samples 1, 14 and 22, but no second sample is left for the fifth. The kernel
   reports `failed(.missedWindow(window: 4))`.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Sinewave Sculptor rules. None
exists. It never adds a second trigonometry, ring arithmetic, puzzle contract, product search, canonical encoding or
fingerprint. It is also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing
game; the differences that make that impossible are:

- **Harmonic Helix (R03-G01),** the closest in goal: an integer spiral through rings in order, judged against
  capsules with error-bounded distances over a 6-tick hold. Here the curve is a closed loop with no start, the verb is
  which harmonics exist (add, remove, tune, turn), the order is cyclic and set by the loop's own turning direction, and
  every contact is decided exactly against integer boxes.
- **Ripple Clockwork (R03-G02):** gears of fixed ratio summed into a 512-tick path that must hit nodes at given ticks.
  Here no target has a time: a window may be met by any sample, and only the cyclic order counts.
- **Polar Waveglass (R03-G09):** angular lenses summed into a star-shaped rim of 24 spoke radii, judged by where the
  rim's crests are. Here the loop is a free 2D curve that can cross itself and form inner loops; nothing is a radius
  and no crest is counted.
- **Harmonic Archipelago (R03-G04):** standing waves on bridges pinned between islands, through stepping stones over 7
  ticks. Here nothing is pinned: the loop is a sum of turning circles.
- **Standing Wave Garden (R03-G10) and Bessel Fountain (R03-G07):** heights of standing modes at fixed positions on
  movable or radial beds. Here there are no heights; the state is a closed planar path.
- **Prism Symphony, Color Alchemy Spires, Gradient Locksmith and Phase Prism (R03-G03, G05, G06, G08):** hue relations
  or light packets; no hue or packet here.

`SinewaveSculptorCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target.
- The VisualCore API baseline (only `GridBox2` and `CyclicOrder` lines added) and documented-API checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/GridBox2.swift` and `CyclicOrder.swift`, with `GridBox2Tests.swift` and
  `CyclicOrderTests.swift` in `Packages/VisualCore/Tests/VisualCoreMathTests/` and their API baseline lines in
  `docs/api/visualcore-public-api.txt`.
- `Packages/ExperiencesRound03/Package.swift`: targets `SinewaveSculptorCore` and `SinewaveSculptorCoreTests` added.
- `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorLevel.swift`: the level, its encoding, validation
  and errors.
- `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorLoop.swift`: the table, samples, the window match,
  edge contacts, the judgement and its prefix form.
- `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/` (level, loop, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: the round-three host group c filter gains `SinewaveSculptor`.
- `README.md`, `Packages/VisualCore/README.md` (the two shared pieces) and `docs/automatedtesting.md`: the new
  target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G11 joins the ten round-three
  games there. It is linked into the app only from R03-G11-10 as a candidate and integrated at X-R03-G11.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Positions are readable as numbers and the order of windows as numerals; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they lifted or used, all committed and tested:
  Polar Waveglass (R03-G09-01 … R03-G09-09 recorded, R03-G09-10 converged and waiting on hosted CI; it lifted
  `CyclicProfile`, whose cosine table this kernel reads, at R03-G09-01) and Standing Wave Garden (R03-G10-01, its core
  and `IntervalModes` committed with 65 + 8 host tests passing; its record waits on the simulator checks), whose
  play, rejection and prefix shapes this kernel follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 11753–12817: the design (sections 1–6, lines 11753–11828), the
    prompts (from line 11829), the level manifest (12570–12673), the acceptance scenarios (12674–12757) and the
    cross-model and fault matrix (12758–12810); assertion outline lines 28030–28059.
  - `docs/catalog/experience-catalog.json`: R03-G11 (golden seed `1c24ecd155b9`).
  - Auto-Creator.md section 9.1, the R03-G11 card.
