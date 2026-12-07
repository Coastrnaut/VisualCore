# Feature Specification: R03-G08-01 — Phase Prism: domain rules and normalized action contract

**Feature Branch**: `r03-g08-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G08-01 (migration ledger, game feature of experience R03-G08) · FR-R03G0801-###,
SC-R03G0801-###, T-R03G0801-###

**Input**: the archived R03-G08-01 `/speckit-specify` prompt (round3.md 5.8.7, line 8639), with the canonical overrides
of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures
and win predicates; no renderer-owned truth" for Phase Prism ("Route coherent light packets through wave-splitting
chambers").

Canonical overrides:

- **Packaging (ADR-0009).** Phase Prism is experience R03-G08 (`r03-g08.phase-prism`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module `Packages/ExperiencesRound03/PhasePrism`
    in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `PhasePrismCore` with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G08 and its gate X-R03-G08.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G08`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "harmonic field config" index. The source caps solver depth per world (14, 18, … 50 moves) and the
  number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver
  are R03-G08-02 and R03-G08-03; this feature defines the state, actions and predicates those levels use.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-06; the kernel builds on them (proposal) and re-implements none of them.
  - **Ring arithmetic** (`Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`): `RingTurns.distance` and
    `RingTurns.plan` give the shorter-way distance and plan of ±1 steps on a ring; a chamber's phase dial (a ring of
    4 quarter turns) and a packet's harmonic dial (a ring over its allowed harmonics) are such rings.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G08-02 and R03-G08-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per adjustable harmonic (its
    allowed integers) and per adjustable chamber (its four phases) is exactly the source's "bounded integer-frequency
    enumeration": a finished search with solution count 1 is a uniqueness proof and one with count 0 the impossibility
    certificate. This feature only makes the judgement usable as a prefix test (FR-R03G0801-007); the solver is
    R03-G08-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`, lifted at R03-G07-01) for the judgement digest.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`), `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`) and `SteppedDrag` (`VisualCoreScenes/SteppedControls.swift`,
    for the phase and harmonic dials of R03-G08-06).
  - **New shared piece (proposal):** no committed VisualCore type holds exact quarter-phase amplitudes (a search for
    Gaussian, complex and rational amplitude types on 2026-12-06 found only `ExactPolytope`'s rationals). The exact
    amplitude arithmetic and the quarter-turn coupler of FR-R03G0801-004 are lifted into `VisualCoreMath` (name
    decided at plan), because they are game-free optics a later wave game can reuse.

## Product meaning

A Phase Prism level is a crystal of **lanes** and **layers**. Light **packets** enter at the top of a lane and fall
through the crystal one layer at a time. In some layers a **chamber** joins two neighbouring lanes: it splits the
packet into its two arms and recombines them, and which way the light leaves depends on the **phase** the packet
sees in that chamber:

- phase 0: the light stays in its lane (bar);
- phase 2 (a half turn): the light crosses to the other lane (cross);
- phase 1 or 3 (a quarter turn): the light splits evenly between both lanes.

The phase a packet sees is **(harmonic · arm + dial) mod 4**: the chamber's fixed arm length (0 … 3) times the
packet's harmonic (an integer 1 … 4), plus the chamber's phase dial (0 … 3 quarter turns). The same chamber therefore
routes packets of different harmonics differently. That is the game: one setting of dials and harmonics must send
every packet through its own sequence of **beads** (target facets, each lit at full intensity) while no **trap facet**
receives any light at all. Split light can be recombined by a later chamber on the same lane pair (two quarter turns
make a half turn), so a packet may split around an obstacle and come back whole, but every facet the split light
passes is lit, and a trap there catches it.

The player turns phase dials and harmonic dials one step at a time, within a move budget, and commits. Light
intensities are exact fractions (1, 1/2, 1/4, …), computed on the CPU only; the renderer later shows them as glowing
beads on crystal facets.

### Decisions recorded at specify (autonomous, owner delegation)

1. **Quarter-turn phases.** Phases live on the ring of 4 quarter turns. This keeps every amplitude exact: the coupler
   entries are (1 ± q)/2 with q ∈ {1, i, −1, −i}, so amplitudes are Gaussian integers over a power of 2 and
   intensities are exact dyadic fractions. Finer phases would need irrational entries; rejected.
2. **The coupler.** A chamber acts on the amplitudes (a, b) of its two lanes as
   a' = ((1 + q)·a + (1 − q)·b) / 2 and b' = ((1 − q)·a + (1 + q)·b) / 2 with q = iᶿ, θ the seen phase. It is unitary
   (total intensity is kept exactly), the identity at θ = 0 and the swap at θ = 2, and two chambers on the same lane
   pair in consecutive layers compose to one chamber with the phases added.
3. **The harmonic couples chambers.** The seen phase is (h · arm + dial) mod 4. Changing a packet's harmonic changes
   the phase it sees in every chamber whose arm is not 0, which is the source's "tune harmonics" and the reason the
   enumeration is over integer frequencies.
4. **Packets do not interact.** Light is linear: each packet's amplitudes are computed alone, so the verdict is the
   conjunction over packets. Packets differ only in source lane, harmonic and beads.
5. **Full intensity for beads, zero for traps.** A bead is reached only when the packet's intensity on that facet is
   exactly 1; a trap is touched when any packet's intensity there is greater than 0. Nothing is approximate, so there
   is no `uncertain` verdict in this game.
6. **Beads in order.** A packet's beads lie in strictly increasing layers, so "visits its beads in order" is checked
   bead by bead from the top; the first dim bead is reported.
7. **The 8-tick hold.** The source asks that the solved state hold for 8 fixed ticks. The truth here is the steady
   state of a static setting, so a solved setting holds for every tick by construction; the outcome is decided at
   commit (as in R03-G07). The packets' travel through the layers is presentation only (R03-G08-04 and later).
8. **Failure.** A commit that does not solve reports the first failure in a fixed order: for each packet in order,
   its first dim bead (with the exact intensity found), then the first trap it lights (with the intensity); a level
   marked `certifiedImpossible` reports `impossible`. Over budget, moves are refused before they change anything.
9. **Settings bound.** A level has at most 1,000,000 settings (the product of the adjustable domains), inside the
   shared `FairnessBudget.maxNodes`; larger levels are refused at load.

## Clarifications

### Session 2026-12-06

All five questions were answered autonomously with the recommended option (owner delegation); rendering, persistence,
catalog, camera and gesture questions belong to R03-G08-03 … 08 and are not decided here.

- Q: Does a commit that does not solve end the level? → A: No. A commit always returns the judgement; only a solved
  commit (or one on a `certifiedImpossible` level, which reports `impossible`) ends play, and a failed commit leaves the
  setting, moves and undo history as they were so the player can keep tuning. Rejected: every commit ends the level
  (punishing, against "retry always supported"); commit only when the budget is spent (hides the reason).
- Q: May the player still commit when the move budget is spent? → A: Yes. The budget refuses only dial steps
  (`budgetExhausted`); commit, undo, redo and restart are never refused for the budget, and undo gives the move back.
  Rejected: an automatic failed outcome at the last move (the player could not see the reason first).
- Q: Is restart undoable, and does it cost a move? → A: Restart returns the setting to the level's start and the moves
  to 0, costs nothing and is one undoable step (undo after restart restores the setting and moves before it). Rejected:
  restart clears history (an accidental restart would lose the work).
- Q: Does a harmonic dial wrap around its allowed list? → A: Yes. A harmonic step moves to the next or previous entry
  of the sorted allowed list cyclically, as a ring of that many entries (`RingTurns`); a phase step wraps on the ring of
  4. Rejected: clamping at the ends (two different dial behaviours in one crystal).
- Q: How are adjustable chambers that no light reaches counted? → A: Every adjustable variable counts in the setting
  space and the move distance, so a chamber no packet ever reaches makes every solution non-unique (4 equal settings).
  The kernel reports this honestly through the certificate's solution count; the compiler of R03-G08-03 refuses such
  levels. Rejected: hiding silent chambers from the setting (the player would see a dial that seems to matter).


## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned crystal that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G08-03) writes a crystal as small integer data. It loads into
the same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a level with a chamber outside the lanes, two chambers on one lane in one layer, a bead out of layer
   order, a phase outside 0 … 3 or more than 1,000,000 settings, **When** it is loaded, **Then** it is refused with
   the matching reason code and nothing is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player turns a chamber's phase dial or a packet's harmonic dial one step, undoes, redoes, restarts or commits. Every
input becomes one normalized action; an illegal one is refused with a reason and a cue and leaves the state exactly
as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G08-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** an adjustable chamber at phase 3, **When** the player steps it +1, **Then** its phase is 0 and one move
   is spent.
2. **Given** a fixed chamber or a packet with one allowed harmonic, **When** the player steps it, **Then** the action
   is refused (`fixedChamber`, `harmonicLocked`) with a lock cue and the fingerprint is unchanged.
3. **Given** a budget of 6 with 6 moves spent, **When** the player steps any dial, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when every packet reaches each of its beads at full intensity, in order, and no packet lights
any trap. A half-lit bead or a faint trap is never "close enough".

**Why this priority**: the product promise is that the glowing beads mean the real state.

**Independent Test**: judge at least 8 fixed boards and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved.
2. **Given** a setting where a packet reaches its bead at intensity 1/2, **When** the player commits, **Then** the
   outcome names that packet, bead and intensity (counterexample 2).
3. **Given** a setting where a packet arrives whole but its split light crossed a trap at 1/2, **When** the player
   commits, **Then** the outcome names the trap (counterexample 3).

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

**Why this priority**: R03-G08-02 and R03-G08-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 3 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-06)

3 lanes (0, 1, 2), 3 layers; budget 6.

- Chambers (all adjustable): c0 on lanes 0–1 in layer 1, arm 2, start phase 3; c1 on lanes 1–2 in layer 2, arm 1,
  start phase 2; c2 on lanes 0–1 in layer 3, arm 3, start phase 3.
- Packet A: source lane 0, harmonic 1 (fixed), one bead at (layer 3, lane 2).
- Packet B: source lane 2, harmonic 2 with allowed harmonics 1, 2, 3, one bead at (layer 3, lane 0).
- One trap at (layer 2, lane 0).

At the start, packet A splits in c0 and ends at (3, 2) with intensity 1/4: the commit fails on A's bead. Of the
4³ · 3 = 192 settings exactly one solves: phases (0, 1, 3) with B at harmonic 1. Packet A sees c0 at 1 · 2 + 0 = 2
and crosses to lane 1, sees c1 at 1 · 1 + 1 = 2 and crosses to lane 2, and passes layer 3 untouched (c2 joins lanes
0–1), arriving whole at (3, 2). Packet B (harmonic 1) passes layer 1 untouched, sees c1 at 1 · 1 + 1 = 2 and crosses to
lane 1, then sees c2 at 1 · 3 + 3 = 6 ≡ 2 and crosses to lane 0, arriving whole at (3, 0). Neither packet lights (2, 0).
The fewest-move witness is phase(c0, +1), phase(c1, −1), harmonic(B, −1): 3 moves, one of each kind. The tests pin
the start and solution fingerprints and repeat the enumeration.

### Edge Cases

- A chamber with arm 0 sees the same phase for every harmonic; a harmonic step does not change it.
- One harmonic step changes the seen phase by the arm (mod 4): never for arm 0, by a half turn for arm 2 and by a
  quarter turn for arms 1 and 3.
- Two quarter turns on the same lane pair recombine exactly; the facet between them is lit at 1/2 on both lanes.
- A packet whose source lane carries no chamber in any layer falls straight down.
- A bead in the source layer is not allowed (beads start at layer 1).
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with cue
  `none`.
- A level whose every setting is refuted must carry `certifiedImpossible: true`; committing then reports `impossible`.
- An adjustable chamber that no packet reaches in any setting makes every solution non-unique; the kernel counts it,
  and R03-G08-03 refuses such levels.
- With the budget spent, commit, undo, redo and restart still work; only dial steps are refused.
- Restart at the start setting with no moves spent is still accepted as one undoable step (it changes nothing but the
  history and clears redo); a commit repeated without a change returns the same judgement.
- An intensity is reported as an exact numerator over 4^layer (so 1/2 in layer 3 is 32/64), never as a decimal.
- A NaN or infinite value cannot occur: there is no floating-point value in the kernel; integer overflow is excluded by
  the limits (amplitudes are bounded by 2^layers in each component).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0801-001**: A level MUST be versioned, integer-only data holding the lane count (2 … 6), the layer count
  (1 … 8), the chambers (lane pair start, layer, arm 0 … 3, start phase 0 … 3, adjustable flag), the packets (source
  lane, start harmonic, allowed harmonics ⊆ 1 … 4, beads), the traps, the budget (1 … 60) and the
  `certifiedImpossible` flag.
- **FR-R03G0801-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G0801-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g08.<code>` per case: `version`, `id`, `lanes`, `layers`, `chamberCount`, `chamberPlace`,
  `arm`, `phase`, `overlap`, `adjustableCount`, `packetCount`, `source`, `harmonic`, `allowed`, `beads`, `trapCount`,
  `trap`, `budget`, `impossibleFlag` and `settings` (20 codes; data-model.md gives the rule of each).
- **FR-R03G0801-004**: Amplitudes MUST be exact Gaussian integers over 2^layer, and a chamber MUST apply the
  quarter-turn coupler of decision 2; intensities MUST be exact fractions. This arithmetic is a shared VisualCoreMath
  piece (proposal), tested against an independent evaluation.
- **FR-R03G0801-005**: The phase a packet sees in a chamber MUST be (harmonic · arm + phase) mod 4; dial distances MUST
  come from `RingTurns`, the id check from `CurriculumText.isSlug`.
- **FR-R03G0801-006**: The readout MUST give, for every packet, its exact intensity on every facet (layer 1 … D,
  every lane), and the total intensity of a packet in every layer MUST be exactly 1.
- **FR-R03G0801-007**: The win predicate MUST hold when every packet reaches each of its beads at intensity exactly 1
  and no packet lights a trap. It depends only on the setting. A prefix form MUST judge a partial setting (the
  packets and chambers decided so far, layer by layer) so that the product search can prune.
- **FR-R03G0801-008**: Actions MUST be normalized into `PhasePrismAction` (phase step, harmonic step, undo, redo,
  restart, commit) with a stable control id, a tick and a direction ±1; rejections MUST carry a reason and a cue and
  leave the state unchanged.
- **FR-R03G0801-009**: Play MUST provide undo and redo by snapshot (every chamber's phase, every packet's harmonic and
  the moves spent), an undoable restart to the level's start that resets the moves to 0, and a budget check before any
  dial step only; every accepted dial step and every restart clears the redo stack; a failed commit MUST leave play
  open, and a solved commit MUST end it.
- **FR-R03G0801-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g08-phase-prism`, moves as the
  ±1 dial steps, and the outcome of decision 8.
- **FR-R03G0801-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable boards of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G0801-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `lanes` | integer | 2 … 6 |
| `layers` | integer | 1 … 8 |
| `chambers` | array | 1 … 24 of `{lane, layer, arm, phase, adjustable}`; `lane` + 1 < `lanes`; `layer` 1 … `layers`; no two chambers of one layer share a lane; arm and phase 0 … 3; at most 8 adjustable |
| `packets` | array | 1 … 3 of `{source, harmonic, allowed, beads}`; `allowed` sorted, distinct, within 1 … 4 and containing `harmonic`; `beads` 1 … 8 of `{layer, lane}` in strictly increasing layer |
| `traps` | array | 0 … 12 of `{layer, lane}`, distinct, not a bead of any packet |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which is refuted; refused at load (`impossibleFlag`) when the level has no adjustable variable; the refutation itself is proven by the solver and compiler (R03-G08-02, 03) |

### Key Entities

- **Level**: the stored crystal above.
- **Setting**: every chamber's phase and every packet's harmonic.
- **Readout**: the exact intensity of every packet on every facet.
- **Judgement**: solved, or the first failure (dim bead with intensity, lit trap with intensity, impossible).
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G0801-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G0801-002**: At least 20 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G0801-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G0801-004**: The readouts and judgements of at least 8 fixed boards equal an independent evaluation in the
  test, and every packet's layer intensities sum to exactly 1.
- **SC-R03G0801-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G0801-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 and one solved setting on the
  certified fixture.
- **SC-R03G0801-007**: On counterexample 1, an exhaustive `ProductSearch` over its adjustable variables finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G0801-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same setting (dial steps commute while none is
  refused) with the same fingerprint or is rejected at its first stale tick or first refused step.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue:
  - `shakeDial`: an unknown control (`unknownControl`) or a direction other than ±1 (`badDirection`);
  - `lockDial`: a fixed chamber (`fixedChamber`) or a packet with one allowed harmonic (`harmonicLocked`);
  - `flashBudget`: a step over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The crystal, chambers, packets, beads and traps are presented from
  R03-G08-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never mockups,
  and its interference beads, crystal facets, Fourier ribbons and emissive glow are code-only procedural art (no image,
  model or generated asset).
- **Limits:** 6 lanes, 8 layers, 24 chambers (8 adjustable), 3 packets with 8 beads each, 12 traps, budget 60. One
  judgement applies at most 3 × 24 couplers to amplitudes whose components stay within 2^8, and reads at most
  3 × 48 facets. A level has at most 1,000,000 settings. The judgement digest is defined only for levels of at most
  4,096 reachable boards.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-06; the tests repeat that check.

1. **Two packets of one harmonic cannot part (impossibility certificate).** 2 lanes, 1 layer; one adjustable chamber
   on lanes 0–1, arm 1, phase 0; packets A and B both from lane 0 with harmonic 1 fixed; A's bead (1, 0), B's bead
   (1, 1). Both packets see the same phase in the only chamber, so they leave the same way: all 4 settings are
   refuted. A level that keeps this crystal must carry `certifiedImpossible: true`. Making B's harmonic adjustable
   over 1 … 4 makes it solvable, uniquely at phase 3 with B at harmonic 3 (A sees 0 and stays, B sees 2 and crosses),
   3 moves away: the harmonic is what routes packets apart.
2. **A half-lit bead is not a delivery.** The certified fixture after the single step phase(c0, +1) (phases 0, 2, 3,
   B at harmonic 2): packet A reaches its bead (3, 2) at exactly 1/2 and lights no trap. A display that brightens
   beads by intensity shows a lit bead. The kernel reports `failed(.beadDim(packet: A, layer: 3, lane: 2,
   intensity: 1/2))`.
3. **A recombined packet still lit the trap on its way.** 2 lanes, 2 layers; two adjustable chambers on lanes 0–1 in
   layers 1 and 2, arm 0, both at phase 1; one packet from lane 0, harmonic 1, bead (2, 1); trap (1, 0). The two
   quarter turns split and recombine the packet, which arrives whole at (2, 1), but (1, 0) was lit at 1/2. The kernel
   reports `failed(.trapLit(trap: 0, packet: A, intensity: 1/2))`. The only solving setting is phases (2, 0): a clean
   cross in layer 1, 2 moves away.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Phase Prism rules. None exists.
It never adds a second ring arithmetic, puzzle contract, product search, canonical encoding or fingerprint. It is also
rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the differences
that make that impossible are:

- **Prism Symphony (R03-G03),** the closest by name: three voices carry hues of Z₁₂ through glass prisms of allowed
  transfers, judged by chord sets. Here amplitudes split and interfere; intensities are fractions, a packet can be in
  two lanes at once and recombine, and nothing is a hue or a chord.
- **Harmonic Archipelago (R03-G04):** string modes on bridges between islands judged against waypoint spheres and
  capsules over 7 ticks. Here no curve exists in the truth; light moves layer by layer through couplers.
- **Bessel Fountain (R03-G07):** a sum of drum modes under a pump, judged by height windows. Here the state is a
  vector of complex amplitudes, and the harmonic multiplies a chamber's arm length.
- **Harmonic Helix and Ripple Clockwork (R03-G01, G02):** 3D spirals and gear-timed particles against rings and
  capsules; here no path is sampled.
- **Color Alchemy Spires and Gradient Locksmith (R03-G05, G06):** hue relations on the colour wheel; no hues here.
- **Round-two light games (for example beam or mirror puzzles):** a ray that is in one place at a time; here a packet
  splits, both halves are real, and interference decides where it ends.

`PhasePrismCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target.
- The VisualCore API baseline (only the new optics lines added) and documented-API checks pass.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/<quarter-phase optics>.swift` and its tests in
  `Packages/VisualCore/Tests/VisualCoreMathTests/` (name decided at plan), with the API baseline lines in
  `docs/api/visualcore-public-api.txt`.
- `Packages/ExperiencesRound03/Package.swift`: targets `PhasePrismCore` and `PhasePrismCoreTests` added.
- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismLevel.swift`: the level, its encoding, validation and errors.
- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCrystal.swift`: seen phases, readout, beads, traps, the
  judgement and its prefix form.
- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/PhasePrism/CoreTests/` (level, crystal, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: the round-three host job filter gains `PhasePrism` if it filters by name.
- `README.md`, `Packages/VisualCore/README.md` and `docs/automatedtesting.md`: the new target, the lift and their
  tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G08 joins the seven
  round-three games there. It is linked into the app only from R03-G08-10 as a candidate and integrated at X-R03-G08.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Intensities are readable as fractions and beads and traps as text; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they lifted or used, all committed and tested:
  Gradient Locksmith (integrated at X-R03-G06; it lifted `CanonicalJSON` at R03-G06-01) and Bessel Fountain
  (implementation-locked at R03-G07-10 on 2026-12-06; it lifted `ReachableDigest` at R03-G07-01 and used
  `ProductSearch` with a prefix judgement at R03-G07-02).
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 8558–9622: the design (sections 1–6, lines 8561–8633), the prompts
    (from line 8634), the level manifest (9375–9478), the acceptance scenarios (9479–9562) and the fault-injection
    matrix (9563–9615); assertion outline lines 27940–27969.
  - `docs/catalog/experience-catalog.json`: R03-G08 (golden seed `e70d5c960d47`).
  - Auto-Creator.md section 9.1, the R03-G08 card.
