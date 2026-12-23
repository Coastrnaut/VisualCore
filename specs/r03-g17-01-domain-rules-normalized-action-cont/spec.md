# Feature Specification: R03-G17-01 — Photon Orchard: domain rules and normalized action contract

**Feature Branch**: `r03-g17-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G17-01 (migration ledger, game feature of experience R03-G17) · FR-R03G1701-###,
SC-R03G1701-###, T-R03G1701-###

**Input**: the archived R03-G17-01 `/speckit-specify` prompt (round3.md 5.17.7, line 18224), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Photon Orchard ("Route colored beams to activate fruit
in a 3D glass orchard").

Canonical overrides:

- **Packaging (ADR-0009).** Photon Orchard is experience R03-G17 (`r03-g17.photon-orchard`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/PhotonOrchard` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `PhotonOrchardCore` (the seventeenth round-three core target) with
    its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G17 and its gate X-R03-G17.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($2.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G17`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed. The source caps solver depth per world (14, 18, … 50 moves) and the number of distinct controls per world
  (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are R03-G17-02 and R03-G17-03; this
  feature defines the state, actions and predicates those levels use.
- **The source's generic predicates.** The win predicate reads "satisfy a target spectral pattern subject to
  unique-neighbor exclusion constraints … held for 5 fixed ticks"; the touch line reads "Match spectral state in 3D
  without conflicting colors"; the failure predicate names "budget overrun, impossible state certificate, invalid
  component collisions". Here the spectral pattern is the hue each fruit must receive, the exclusion is that no two
  different hues may meet at one fruit, and the invalid collision is a beam lost into a leaf, an emitter, the edge of
  the orchard or a loop (decisions 3 … 6).
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G16-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **The hue ring** (`Packages/VisualCore/Sources/VisualCoreMath/HueRing.swift`): `HueStep` is a hue of Z₁₂ with
    `init(wrapping:)`, `adding(_:)` ((h + δ) mod 12 for any integer δ, the source's edge transfer h_next = (h + δ) mod
    12), `difference(to:)` and `distance(to:)`; `HueGlyph` is its colour-free glyph (shape and marks, injective over the
    ring) and `HueStep.name` its spoken name: the source's "secondary glyph code".
  - **Lattice points** (`VisualCoreMath/GridPoint.swift`): `GridPoint` is an integer point (x, y, z), `Codable` and
    `Hashable`, for every cell of the orchard.
  - **Dial steps** (`VisualCoreMath/RingTurns.swift`, `VisualCoreMath/DialTurn.swift`): `RingTurns.stepped` for one
    turn of a prism's dial on the 6-step ring of directions, `RingTurns.distance` for the fewest steps, and the shared
    `DialTurn` (one ±1 step of an indexed dial) as the move.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G17-02 and R03-G17-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per turnable prism, its value one
    of the prism's 6 directions, with numbered constraints that refute a partial assignment as soon as a beam is
    decided, is the source's "constraint propagation + backtracking": a finished search with solution count 1 is the
    uniqueness proof and one with count 0 the impossibility certificate. This feature only makes the judgement usable
    as a constraint test (FR-R03G1701-007); the solver is R03-G17-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest; `SnapshotHistory` for
    undo and redo.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`) and `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`).
  - **Lifts (decided by the plan's copy check of 2026-12-23; proposal until built).** No shared type names the six
    axis directions of the integer lattice, and no shared function steps a `GridPoint` one cell along such a
    direction or tests it against a three-dimensional box of cells (`GridBox2` and `GridGraph` are two-dimensional).
    Lifted into VisualCoreMath, each with `///` docs, its own tests and its lines in the API baseline:
    `LatticeAxis` (`LatticeAxis.swift`: +x, +y, +z, −x, −y, −z with `unit`, `opposite`, `turned(by:)` and `name`)
    and `GridPoint.stepped(along:)` with `GridPoint.isInside(size:)` (`GridPoint+Lattice.swift`).

## Product meaning

A Photon Orchard level is an **orchard**: a box-shaped **lattice** of cells, each side 1 … 5 cells and at most 64
cells in all, drawn as a dark grove in which glass objects float. A cell is empty or holds exactly one object:

- an **emitter** sends one **beam** of a fixed hue h (0 … 11 on the 12-step hue ring) from its cell along a fixed
  **axis direction**, one of +x, +y, +z, −x, −y, −z;
- a **prism** of glass adds its fixed **shift** δ (0 … 11) to the hue of every beam that enters it,
  h_next = (h + δ) mod 12, and sends that beam out along the prism's current direction, one of the same 6;
- a **fruit** of crystal has a **target hue** (drawn with its colour-free glyph); it absorbs every beam that reaches
  it;
- a **leaf** is opaque foliage and absorbs every beam that reaches it.

A beam travels from cell to cell in a straight line until it reaches an object. It **ends** in a fruit (it **arrives**
there with its current hue), or it is **lost**: it leaves the lattice, reaches a leaf or an emitter, or **loops** (it
leaves a prism along the same direction with the same hue a second time, so it would circle forever). Beams never
mix: two beams crossing one empty cell pass through each other, and two beams entering one prism both leave along its
direction, each with its own hue.

A fruit is **ripe** when at least one beam arrives at it and every beam arriving carries its target hue; it is
**dark** when no beam arrives, and **bruised** when a beam of another hue arrives. The player turns **prism dials**:
one step of a prism's direction (+1 or −1 through the fixed order +x, +y, +z, −x, −y, −z, wrapping −z ↔ +x). One turn
re-routes every beam that passes that prism, and with it everything those beams reach afterwards. Some prisms are
**pinned** and never turn; emitters, shifts, fruits and leaves never change. Every step spends one move of the
level's budget.

The orchard is **solved** when every fruit is ripe and no beam is lost. Everything is an integer computed on the CPU
only; the renderer later draws the glass, the fruits flaring as they ripen and the spline light tubes of the beams.

### Decisions recorded at specify (autonomous, owner delegation)

1. **An exact hue ring.** A hue is a step of Z₁₂, never a colour mixed in floating point; the source's "fake additive
   mixing rules" risk is excluded because no two beams ever mix: each keeps its own hue, and two hues meeting at a
   fruit bruise it instead of blending.
2. **Routing by turnable prisms.** A prism's direction is a dial over the 6 axis directions in a fixed order; a beam
   entering it takes its shift and its direction, whatever direction the beam arrived from (a prism may send a beam
   straight back). The transfer h_next = (h + δ) mod 12 happens at every prism a beam enters, once per entry.
3. **The exclusion at the fruit.** "Without conflicting colors" means that no fruit receives two different hues; a
   fruit receiving any beam of another hue than its target is bruised, even when a beam of its hue arrives too.
4. **No lost light.** Every emitter's beam must arrive at a fruit; a beam that leaves the lattice, reaches a leaf or an
   emitter, or loops is lost, and a lost beam fails the orchard (the source's "invalid component collisions").
5. **Failure.** A commit that does not solve reports `unripe` with the dark fruits, the bruised fruits and the lost
   beams (each by index, ascending). A level marked `certifiedImpossible` reports `impossible`. Over budget, turns
   are refused before they change anything.
6. **The 5-tick hold.** The source asks that the solved state hold for 5 fixed ticks. The truth here is a static
   setting of the prisms and every beam is a function of it, so a solved setting holds for every tick by
   construction; the outcome is decided at commit (as in R03-G07 … R03-G16). The light flowing along the tubes is
   presentation only (R03-G17-04 and later).
7. **Settings.** A setting is the direction of every prism. Every turnable prism takes all 6 directions, so 6^m
   settings for m turnable prisms, all reachable by dial steps. A direction that sends a beam nowhere useful is still
   a distinct setting.
8. **Bounds.** A level has a lattice of 2 … 64 cells (each side 1 … 5), 1 … 4 emitters, 1 … 8 prisms of which 1 … 4
   turn (6⁴ = 1,296 settings, inside the shared `FairnessBudget.maxNodes`), 1 … 6 fruits and 0 … 16 leaves, every
   object in its own cell of the lattice. A level whose start already solves is refused: it would need no move.

## Clarifications

### Session 2026-12-23

Resolved autonomously under the owner's standing delegation with the recommended option. Each answer was checked by
the independent model over every setting of the fixture (216) and the three counterexamples (6 each); the rejected
alternatives are recorded with what they would break. Rendering, persistence, catalog, camera and gesture questions
belong to R03-G17-03 … 08 and are not asked here.

- Q: Is a fruit reached by one beam of its hue and one beam of another hue ripe? → A: No, it is bruised (decision 3,
  FR-R03G1701-005). Rejected: ripe when any one arriving beam carries its hue; counterexample 1 would then be solved at
  its start (prism 0 +x) and lose its impossibility certificate.
- Q: Does a fruit absorb a beam, or does the beam pass through it to whatever lies behind? → A: It absorbs it; a beam
  ends at the first fruit it reaches (FR-R03G1701-005). Rejected: pass-through; counterexample 2 and counterexample 3
  would then have no solving setting (0 instead of 1 each), while the fixture keeps its one.
- Q: Is a beam that would circle between prisms forever lost? → A: Yes, it is lost at the second exit of one prism
  along one direction with one hue (FR-R03G1701-005). Rejected: ignoring loops; counterexample 3 would then have
  2 solving settings (+x and +y), so its unique puzzle would not be unique.
- Q: Does a lost beam fail the orchard even when every fruit is ripe? → A: Yes; solved needs every fruit ripe and no
  beam lost (decision 4, FR-R03G1701-007). Rejected: ignoring lost beams; counterexample 1 would then have 5 solving
  settings instead of 0, counterexample 3 would have 6 instead of 1, and 212 of the fixture's 216 judgement texts would
  change (its one solution stays).
- Q: May a prism send a beam straight back along the direction it came from? → A: Yes; it is an ordinary route,
  judged like any other (decision 2, edge cases). Rejected: refusing such a setting or losing the beam at the prism;
  both would add a special case without changing any count (all 216 + 18 judgements are equal under the "lost at the
  prism" variant, because each such beam here already ends lost), and refusing settings would break the 6^m setting
  count of decision 7.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned orchard that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G17-03) writes an orchard as small integer data. It loads into
the same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a lattice side 0 or 6, a lattice of one cell or 75 ([5, 5, 3]), an object outside the lattice or two
   objects in one cell, no emitter or five, an emitter direction 6 or hue 12, no prism or nine, a prism shift 12 or
   direction −1, every prism pinned or five turnable, no fruit or seven, a fruit hue 12, seventeen leaves, a budget 0 or
   a start that already solves, **When** it is loaded, **Then** it is refused with the matching reason code and nothing
   is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player turns a prism, undoes, redoes, restarts or commits. Every input becomes one normalized action; an illegal one
is refused with a reason and a cue and leaves the state exactly as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G17-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** an unpinned prism pointing −z, **When** the player turns it +1, **Then** it points +x, every beam
   through it leaves along +x from then on, and one move is spent; turning it −1 brings it back.
2. **Given** a pinned prism, **When** the player turns it, **Then** the action is refused (`pinnedPrism`) with a lock
   cue and the fingerprint is unchanged.
3. **Given** a prism id that names no prism of the level, **When** the player turns it, **Then** the action is
   refused (`unknownPrism`) with a shake cue; a direction other than +1 or −1 is refused (`badDirection`).
4. **Given** a budget of 10 with 10 moves spent, **When** the player turns any prism, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when every fruit receives light of its own hue alone and every beam arrives at a fruit. A
beam one hue step off, or one stray beam lost behind a leaf, is never "close enough".

**Why this priority**: the product promise is that the flaring fruits mean the real state.

**Independent Test**: judge at least 8 fixed orchards and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved.
2. **Given** a fruit reached by one beam of its hue and one of another, **When** the player commits, **Then** the
   outcome is `unripe` with that fruit bruised (counterexample 1).
3. **Given** a beam that reaches a fruit, **When** another fruit lies behind it on the same line, **Then** the beam
   stops at the first fruit and never reaches the second (counterexample 2).
4. **Given** two prisms that send a beam back and forth, **When** the player commits, **Then** that beam is lost as
   a loop and the outcome is `unripe` (counterexample 3).

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit ends nothing silently: the player sees which fruits and beams are wrong, can undo, redo or restart,
and the state after undo is exactly the earlier one.

**Why this priority**: trust; the source requires pause, undo and retry always.

**Independent Test**: undo and restart restore the exact earlier fingerprints for a fixed set of at least 10 cases.

**Acceptance Scenarios**:

1. **Given** three accepted turns, **When** the player undoes three times, **Then** the fingerprint equals the start's
   and redo replays them.
2. **Given** a solved commit, **When** the player tries another turn, **Then** it is refused (`levelEnded`).

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the shared validator certifies a level's shortest solution and
the shared product search proves uniqueness or impossibility.

**Why this priority**: R03-G17-02 and R03-G17-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 5 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g17-fx-small`: a lattice of 4 × 3 × 2 cells (x 0 … 3, y 0 … 2, z 0 … 1), budget 10. Directions are numbered 0 +x,
1 +y, 2 +z, 3 −x, 4 −y, 5 −z.

| Object | Cell (x, y, z) | Fixed data | Start | Turns |
|---|---|---|---|---|
| emitter 0 | (0, 0, 0) | direction +x, hue 0 | — | — |
| emitter 1 | (1, 2, 1) | direction −y, hue 5 | — | — |
| prism 0 | (2, 0, 0) | shift 3 | −x | turnable |
| prism 1 | (2, 1, 0) | shift 5 | +x | turnable |
| prism 2 | (1, 1, 1) | shift 2 | +x | turnable |
| prism 3 | (1, 1, 0) | shift 1 | −x | pinned |
| fruit 0 | (2, 1, 1) | target hue 8 | — | — |
| fruit 1 | (0, 1, 0) | target hue 8 | — | — |
| leaf | (3, 0, 0), (1, 0, 1) | — | — | — |

At the start, beam 0 enters prism 0 (hue 3) and is sent back −x into emitter 0: lost. Beam 1 enters prism 2 (hue 7)
and is sent +x into fruit 0, which it bruises (7, not 8). Fruit 1 is dark. A commit reports `unripe(dark: [1],
bruised: [0], lost: [0])`. Six turns are possible at the start (prisms 0, 1 and 2, each ±1).

The three turnable prisms give 6³ = 216 settings, all reachable by dial steps, and exactly one solves: prism 0 +y,
prism 1 +z, prism 2 −z (prism 3 stays −x). Beam 0 then runs (1, 0, 0), prism 0 (hue 3, turned +y), prism 1 (hue 8,
turned +z) into fruit 0; beam 1 runs prism 2 (hue 7, turned −z), prism 3 (hue 8, −x) into fruit 1: both fruits ripe,
no beam lost. The fewest-move witness is 5 steps (prism 0 −1 twice, prism 1 +1 twice, prism 2 −1 once), reached by 30
shortest sequences (the orders of those steps). The farthest setting is 9 steps from the start; all 216 settings lie
within the budget of 10. Over the 216 settings the outcomes are: solved 1; bruised only 1; dark and bruised 2; dark
and lost 174; dark, bruised and lost 38. A judgement in which prisms recoloured beams without turning them would call
no setting solved. The tests pin the start and solution fingerprints and repeat the enumeration.

### Edge Cases

- A turn of +1 on −z gives +x, and −1 on +x gives −z (`RingTurns.stepped` on 6 steps); no prism dial stops.
- A prism pointing back along the direction a beam came from sends that beam back; it is accepted and judged like any
  other route (back into an emitter it is lost).
- A beam re-entering a prism with a different hue is not yet a loop; it is a loop only when it would leave that prism
  along the same direction with the same hue as before. Every trace therefore ends after at most
  8 prisms × 6 directions × 12 hues entries.
- An emitter at the edge of the lattice pointing outwards loses its beam at once; such a level can only be
  `certifiedImpossible`.
- A fruit receiving a beam of its hue and a beam of another hue is bruised, never ripe; a fruit receiving two beams of
  its hue is ripe.
- A beam passes through empty cells only; it never passes through a fruit, leaf, emitter or prism without its rule
  applying.
- A lattice of 2 cells passes the size rule but can hold no valid level (an emitter, a prism and a fruit need 3
  cells); such data is refused by `cells`, so the smallest valid lattice has 3 cells.
- A level whose start already solves is refused (`startSolved`).
- A level whose every setting fails must carry `certifiedImpossible: true`; committing then reports `impossible`.
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with
  cue `none`.
- With the budget spent, commit, undo, redo and restart still work; only turns are refused.
- Restart at the start with no moves spent is still accepted as one undoable step (it changes nothing but the history
  and clears redo); a commit repeated without a change returns the same judgement.
- No floating-point value exists in the kernel; every hue is reduced mod 12 at each prism and every coordinate stays
  within 0 … 4, so no integer overflow is possible.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1701-001**: A level MUST be versioned, integer-only data holding the lattice size (each side 1 … 5, 2 … 64
  cells), the emitters (1 … 4, each a cell, a direction 0 … 5 and a hue 0 … 11), the prisms (1 … 8, each a cell, a
  shift 0 … 11 and a start direction 0 … 5), the pinned prisms (1 … 4 prisms turnable), the fruits (1 … 6, each a
  cell and a target hue 0 … 11), the leaves (0 … 16 cells), the budget (1 … 60) and the `certifiedImpossible` flag;
  every object lies inside the lattice in a cell of its own.
- **FR-R03G1701-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G1701-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a stable
  reason code `r3-g17.<code>` per case, checked in this order: `version`, `id`, `size`, `emitters`, `prisms`, `pinned`,
  `fruits`, `leaves`, `cells`, `budget` and `startSolved` (11 codes; the plan's data model gives the rule of each). The
  id check MUST use `CurriculumText.isSlug`.
- **FR-R03G1701-004**: Every hue MUST be a shared `HueStep` and every transfer its `adding(_:)`; every cell MUST be a
  shared `GridPoint`, stepped with the lifted `GridPoint.stepped(along:)` and bounded by `isInside(size:)`; every
  direction MUST be the lifted `LatticeAxis` and every prism turn its `turned(by:)` (the shared `RingTurns` on 6
  steps); no second hue ring, ring arithmetic or axis table is written.
- **FR-R03G1701-005**: The orchard MUST follow decisions 1 … 4 exactly: a beam starts at its emitter's cell along its
  direction; it moves one cell at a time; at a prism its hue becomes (h + δ) mod 12 and its direction the prism's;
  it ends at the first fruit (arriving with its hue), or is lost on leaving the lattice, at a leaf, at an emitter or
  on a loop (leaving a prism along the same direction with the same hue a second time).
- **FR-R03G1701-006**: The readout MUST give every beam's path (the cells it enters, in order), its hue after each
  prism, its end (the fruit it arrives at with its hue, or why it is lost); every fruit's arriving hues and state
  (ripe, dark, bruised); and each prism's direction and pin. It MUST equal an independent evaluation written in the
  tests.
- **FR-R03G1701-007**: The win predicate MUST hold exactly when every fruit is ripe and no beam is lost; it depends
  only on the setting. A constraint form MUST judge a setting given as the directions of the turnable prisms decided
  so far (in prism order): a beam is decided when every prism its trace enters before it ends is pinned or decided,
  and only decided beams are judged; constraint 0 refutes a decided lost beam, constraint 1 a decided beam arriving
  at a fruit with another hue than its target, and constraint 2 a dark fruit once every beam is decided. A setting
  that solves is never refuted, and a full setting is refuted exactly when it fails.
- **FR-R03G1701-008**: Actions MUST be normalized into `PhotonOrchardAction` (turn, undo, redo, restart, commit) with
  stable prism ids (`p<k>` for prism 0 … n − 1, canonical: no sign, no leading zero), a direction (+1 or −1) for a
  turn and a tick; rejections MUST carry a reason and a cue and leave the state unchanged. A turn is never refused for
  where the beams then go; it is judged at commit only.
- **FR-R03G1701-009**: Play MUST provide undo and redo by snapshot (every prism's direction and the moves spent), an
  undoable restart to the level's start that resets the moves to 0, and a budget check before any turn only; every
  accepted turn and every restart clears the redo stack; a failed commit MUST leave play open, and a solved commit MUST
  end it.
- **FR-R03G1701-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g17-photon-orchard`, moves (the
  shared `DialTurn`, control = the prism index) as the turns the level allows (each turnable prism in prism order, +1
  before −1), and the outcome of decision 5.
- **FR-R03G1701-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable settings of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G1701-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `size` | array | [x, y, z], each 1 … 5, product 2 … 64 |
| `emitterCells` | array | 1 … 4 cells [x, y, z] inside the lattice |
| `emitterDirections` | array | one direction 0 … 5 per emitter (0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z) |
| `emitterHues` | array | one hue 0 … 11 per emitter |
| `prismCells` | array | 1 … 8 cells inside the lattice |
| `prismShifts` | array | one shift 0 … 11 per prism |
| `prismDirections` | array | one start direction 0 … 5 per prism |
| `pinned` | array | sorted, distinct prism indices whose dials never turn; 1 … 4 prisms not pinned |
| `fruitCells` | array | 1 … 6 cells inside the lattice |
| `fruitHues` | array | one target hue 0 … 11 per fruit |
| `leafCells` | array | 0 … 16 cells inside the lattice |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which fails (see below) |

No two objects share a cell. The settings of the turnable prisms number 6^m for m turnable prisms, at most 1,296
(`pinned` refuses m = 0 or m > 4). A level whose start setting already solves is refused (`startSolved`). The
refutation behind `certifiedImpossible` is proven by the solver and compiler (R03-G17-02, 03).

### Key Entities

- **Level**: the stored orchard above.
- **Setting**: the direction of every prism.
- **Readout**: each beam's path, hues and end; each fruit's arriving hues and state; each prism's direction and pin.
- **Judgement**: solved, or `unripe` (the dark and bruised fruits, the lost beams), or impossible.
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G1701-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1701-002**: At least 12 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1701-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1701-004**: The readouts and judgements of at least 8 fixed orchards equal an independent evaluation in
  the test, including a dark fruit, a bruised fruit, a beam lost at the edge, at a leaf, at an emitter and in a loop,
  a beam sent straight back by a prism, and a full solution.
- **SC-R03G1701-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1701-006**: `PuzzleValidator.certify` reports `valid` with shortest 5 and one solved setting on the
  certified fixture.
- **SC-R03G1701-007**: On counterexample 1, an exhaustive `ProductSearch` over its turnable prism finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G1701-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same setting with the same fingerprint or is
  rejected at its first stale tick or first refused turn. The fingerprint of play covers the setting, the moves spent
  and the outcome but not the last tick, so the same accepted actions on different ticks give the same fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  prism, bad direction, pinned prism, budget exhausted; undo and redo with an empty list are refused as nothing to undo
  or redo.
  - `shakePrism`: an unknown prism (`unknownPrism`: an id that is not a canonical `p<k>` of a prism 0 … n − 1 of the
    level) or a direction other than +1 or −1 (`badDirection`);
  - `lockPrism`: a pinned prism (`pinnedPrism`);
  - `flashBudget`: a turn over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The orchard, its glass prisms, the dials, the crystalline fruits and the
  spline light tubes are presented from R03-G17-04 on; the renderer's acceptance uses actual screenshots captured from
  the GL renderer there, never mockups, and its procedural glass polygons, spline light tubes and hue transforms are
  code-only procedural art (no image, model or generated asset). Every fruit also shows its target and arriving hues
  by glyph and number and its state by a symbol, and every prism its direction by an arrow and a name, so colour is
  never required (the source's "near-similar hues" risk).
- **Limits:** a lattice of at most 64 cells (each side at most 5), 4 emitters, 8 prisms of which 4 turn (1,296
  settings), 6 fruits, 16 leaves, budget 60. One trace enters at most 576 prisms (8 × 6 × 12 before a loop is certain)
  and walks at most 4 empty cells before each object it reaches, so one trace walks at most 577 × 5 = 2,885 cells and
  one judgement at most 4 × 2,885 = 11,540. The judgement digest is defined only for levels of at most 4,096 reachable
  settings, which every valid level meets.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-23; the tests repeat that check.
Each has one turnable prism (6 settings) and budget 6; directions are numbered as in the fixture.

1. **Two hues may not meet at one fruit (impossibility certificate).** `r03-g17-cx-twin`: a lattice of 3 × 2 × 1;
   emitter 0 at (0, 0, 0) +x hue 0; emitter 1 at (2, 1, 0) −y hue 3; prism 0 at (1, 0, 0) shift 0, start +x,
   turnable; fruit 0 at (2, 0, 0) hue 3. Beam 1 always arrives at fruit 0 with hue 3. Beam 0 arrives there only at
   +x, with hue 0, and is lost at every other direction; all 6 settings fail (1 bruises fruit 0, 5 lose beam 0). The
   start reports `unripe(dark: [], bruised: [0], lost: [])`; the level must carry `certifiedImpossible: true`, and an
   exhaustive search finds 0 solutions. A judgement that ripened a fruit when any one arriving beam carried its hue
   would call the start solved.
2. **A fruit absorbs the beam (unique puzzle).** `r03-g17-cx-stop`: a lattice of 3 × 2 × 1; emitter 0 at (0, 0, 0)
   +x hue 0; emitter 1 at (0, 1, 0) +x hue 4; prism 0 at (2, 1, 0) shift 3, start +y, turnable; fruit 0 at (1, 0, 0)
   hue 0; fruit 1 at (2, 0, 0) hue 7. Beam 0 always ripens fruit 0. The start reports `unripe(dark: [1], bruised: [],
   lost: [1])`. Exactly one setting solves: prism 0 −y (3 steps from +y, either way round: 2 shortest sequences),
   sending beam 1 (hue 7) into fruit 1. A judgement in which beams passed through fruits would carry beam 0 on into
   fruit 1 with hue 0, bruise it and find no solving setting.
3. **A beam caught between prisms is lost (unique puzzle).** `r03-g17-cx-loop`: a lattice of 4 × 2 × 1; emitter 0 at
   (0, 0, 0) +x hue 0; emitter 1 at (3, 0, 0) −x hue 1; prism 0 at (1, 0, 0) shift 1, start −y, turnable; prism 1 at
   (1, 1, 0) shift 2, pinned −y; fruit 0 at (2, 0, 0) hue 1. Beam 1 always ripens fruit 0. The start reports
   `unripe(dark: [], bruised: [], lost: [0])`. Exactly one setting solves: prism 0 +x (2 steps up from −y), sending
   beam 0 (hue 1) into fruit 0. At +y, beam 0 bounces between prisms 0 and 1 (hues 1, 3, 4, 6, …) until it would
   leave prism 0 along +y with hue 1 again: a loop, lost. A judgement that ignored looping beams would also call +y
   solved (2 solving settings, not unique).

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Photon Orchard rules. None exists. It
never adds a second hue ring, lattice point, puzzle contract, product search, canonical encoding or fingerprint. It is
also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the
differences that make that impossible are (only here does a turn change a beam's direction in three dimensions, and
must every beam end in a fruit of its hue):

- **Color Alchemy Spires (R03-G05):** beams run straight along fixed rows and columns of a flat board, recoloured by
  the discs stacked in the cells they cross; no beam ever turns, nothing is three-dimensional, and no beam can be lost
  or loop. Here a prism re-routes a beam in 3D and the route decides where its light ends.
- **Color Vaults (R03-G16):** one light per nested chamber, reached along a tree; nothing travels through space and
  no two lights can meet.
- **Interference Orchard (R03-G15):** amplitudes summed at fruit-tree spots of a flat grid with travel delay; no hue
  ring, no routing.
- **Spectrum Garden (R03-G13):** lamps shine hues through panes to adjacent flowers, summed mod 12; here nothing is
  summed and each beam follows one route.
- **Gradient Locksmith and Phase Prism (R03-G06, R03-G08):** wheels of painted sectors turned by spokes, and
  phase dials of chambers; neither has a beam that travels, turns or ends in a fruit.
- **Prism Symphony (R03-G03):** three hue waveforms combined into a target chord; no lattice or beams.
- **Neon Mosaic Route (R03-G12):** one colour wave through every square, built by swapping tiles; no prism turns a
  beam.
- **Round two (Hue Compass R02-G04, Colorfall Canyons R02-G05):** a hidden hue target found by compass probes, and
  dye fractions routed by carved sluices on a slope; neither turns light in a lattice.

`PhotonOrchardCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `PhotonOrchard`).
- The VisualCore API baseline (only the `LatticeAxis` and `GridPoint` lattice lines added) and the documented-API
  checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `PhotonOrchardCore` and `PhotonOrchardCoreTests` added.
- `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardField.swift`: settings, beam traces, the readout, the
  judgement and its constraint form.
- `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardPlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/` (level, field, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `Packages/VisualCore/Sources/VisualCoreMath/LatticeAxis.swift` and `GridPoint+Lattice.swift`, with
  `LatticeAxisTests.swift` and `GridPointLatticeTests.swift` in `Packages/VisualCore/Tests/VisualCoreMathTests/` and
  their lines in `docs/api/visualcore-public-api.txt`.
- `.github/workflows/ci.yml`: round-three host group c gains `PhotonOrchard`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G17 joins the sixteen
  round-three games there. It is linked into the app only from R03-G17-10 as a candidate and integrated at X-R03-G17.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Prisms, beams, fruits and their states are readable as numbers, glyphs, arrows and symbols; colour alone is never
  required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used or lifted, all committed and tested:
  Interference Orchard (R03-G15-01, its core and the lifted `CyclicProfile.weightedSum` and
  `GridPoint.manhattanDistance` committed with 70 + 9 host tests passing) and Color Vaults (R03-G16-01, its core and
  the lifted `HueStep.isOnArc` and `DriveTree.adjacentPairs` committed with 68 + 8 host tests passing); both records
  wait on the simulator checks. Their play, rejection, constraint and pinning shapes this kernel follows, and it uses
  their `DialTurn` move and `GridPoint`; the hue ring is Prism Symphony's lifted `HueStep` (R03-G03-01).
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 18143–19207: the design (sections 5.17.1–5.17.6, from line
    18143), the prompts (from line 18219) and the level manifest, acceptance scenarios and fault matrix that follow;
    the cross-round notes at line 1084.
  - `docs/catalog/experience-catalog.json`: R03-G17 (golden seed `0ca3decfbe2c`).
  - Auto-Creator.md section 9.1, the R03-G17 card.
