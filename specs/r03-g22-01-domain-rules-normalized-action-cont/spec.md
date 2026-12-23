# Feature Specification: R03-G22-01 — Moire Observatory: domain rules and normalized action contract

**Feature Branch**: `r03-g22-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G22-01 (migration ledger, game feature of experience R03-G22) · FR-R03G2201-###,
SC-R03G2201-###, T-R03G2201-###

**Input**: the archived R03-G22-01 `/speckit-specify` prompt (round3.md 5.22.7, line 23549), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Moire Observatory ("Rotate layered lattices until
interference reveals hidden constellation points").

Canonical overrides:

- **Packaging (ADR-0009).** Moire Observatory is experience R03-G22 (`r03-g22.moire-observatory`, premium) inside the
  one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/MoireObservatory` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `MoireObservatoryCore` (the twenty-second round-three core target)
    with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G22 and its gate X-R03-G22.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G22`): 100 levels with tiers and seeds. The levels, their
  compiler and their solver are R03-G22-02 and R03-G22-03; this feature defines the state, actions and predicates
  those levels use.
- **The source's generic predicate is made concrete by the pitch's own verb.** The archived design shares the family
  template of the wave games ("a sampled curve must visit target waypoints in order while avoiding forbidden
  volumes"; controls "Tune harmonics and phase to achieve a target three-dimensional pattern"). The pitch says what
  is tuned here: layered lattices are rotated until their interference reveals hidden constellation points. The
  harmonic layers are integer line gratings (a period, a direction from a fixed ring of 8 and a phase offset), the
  revealed points are their coincidences (moiré nodes), the waypoints are the constellation targets and the forbidden
  volumes are forbidden sky points (decisions 1 … 7). The source's "bounded integer-frequency enumeration" is the
  bounded enumeration of dial settings; nothing moves, so the swept-segment collision has no counterpart here.
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G21-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **Ring arithmetic** (`Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`): `RingTurns.wrapped` for the
    rotation ring, the offset dial and every residue.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules` (with
    `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G22-02 and R03-G22-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`; the kernel's constraint form (decision 8)
    feeds them.
  - **Encoding, hashing and history:** `CanonicalJSON` (sorted keys, LF, integers only) and its `fingerprint`,
    `StableHash` (SHA-256), `ReachableDigest` (a breadth-first digest of reachable settings), `SnapshotHistory` (undo
    and redo), `CurriculumText.isSlug` (ids) and `ReasonCodedError` (typed errors with a stable reason code).
  - The plan's copy check of VisualCore and the twenty-one round-three cores found no helper a second game would copy
    (research S1, including the fixed ring of 8 primitive normals), so VisualCore is unchanged and no reference
    regression is needed.

## Product meaning

The player looks through an observatory at a small sky of integer points. Two to four transparent gratings of
parallel lines lie over the sky. Each grating can be turned to one of eight directions and slid across its own
period. Where the lines of every grating cross at one point, a star appears; the stars are the moiré nodes of the
overlaid lattices. The player turns and slides the gratings until the hidden constellation appears: every target
point shines, no forbidden point shines, and few enough stray stars shine elsewhere. Because every grating repeats
with its period, every star has aliased copies; much of the puzzle is choosing directions and periods so that the
copies fall outside the sky, on other targets, or within the stray allowance.

### Decisions recorded at specify (autonomous, owner delegation)

1. **Sky.** A level's sky is the grid of integer points (x, y) with 0 ≤ x < width and 0 ≤ y < height, width and
   height 2 … 12. Points are ordered row-major (by y, then x); every list of points is stored in that order.
2. **Direction ring.** A layer's line normal is one of 8 fixed primitive integer vectors in rotation order:
   (1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (−1, 2), (−1, 1), (−2, 1), a half-turn in 8 steps (lines have no
   orientation, so a half-turn returns to the start). The rotation dial 0 … 7 wraps.
3. **Layer.** A layer has a period p (2 … 6), a rotation r (0 … 7) and an offset o (0 … p − 1, the dial wraps). It
   lights the point (x, y) exactly when (a·x + b·y + o) mod p = 0 for the normal (a, b) of r, with the non-negative
   residue.
4. **Stars.** A star is a sky point that every layer lights. Strays are the stars that are not targets.
5. **Constellation.** The level fixes 1 … 8 target points, 0 … 8 forbidden points (disjoint from the targets) and a
   stray allowance of 0 … 8.
6. **Judgement.** In this order: the first target (row-major) that is not a star gives `missing(point)`; else the
   first forbidden point that is a star gives `forbidden(point)`; else more strays than the allowance gives
   `strays(count)`; else `solved(strays)`. A level with `certifiedImpossible` judges `impossible` at commit.
7. **Edits.** The player sets the rotation or the offset of an unlocked layer; each accepted setting costs one edit of
   the budget (1 … 40). A locked layer's dials are fixed; at least one layer is unlocked. The start setting must not
   be solved.
8. **Constraint form (for `ProductSearch`).** The variables are, for each unlocked layer in order, its rotation
   (domain 8) then its offset (domain p). A layer is decided when its variables are; locked layers are always
   decided. A prefix violates constraint 0 when some target is not lit by some decided layer (no completion can make
   it a star). A full assignment violates 0, 1 or 2 by its judgement (`missing`, `forbidden`, `strays`) and nothing
   when it is solved. A prefix that is too long or holds a value outside its domain violates nothing.

## Clarifications

### Session 2026-12-23

Five questions, each resolved autonomously with the recommended option under the owner's standing delegation and
checked by the independent Python model where it changes counts.

- Q: Is changing a layer's rotation and changing its offset two separate edits, or one combined edit? → A: Two
  separate edits, each costing one (decision 7). A combined edit would cut the fixture's shortest solution from 4
  edits to 2 and raise its start moves from 19 to 54, flattening the budget; separate dials match the archived
  "tune harmonics and phase" controls.
- Q: Does the direction ring hold 8 primitive normals (a half-turn in 8 steps) or only the 4 axis and diagonal
  normals? → A: 8 normals (decision 2). The 4-normal ring would drop the slopes 2:1 and 1:2 that make the richer
  moiré patterns; the fixture would keep its one solution among 192 settings instead of 768.
- Q: When several failures apply, is the order missing, forbidden, strays, or strays before forbidden? → A: Missing,
  then forbidden, then strays (decision 6). With strays first, counterexample 2's 8 forbidden settings would report
  `strays` instead (its allowance is 0), hiding the alias the level teaches; the fixture's counts (760 / 1 / 6) are
  the same either way.
- Q: Does turning a layer keep its offset, or reset the offset to 0? → A: It keeps the offset; the two dials are
  independent (decision 7). Resetting would make a rotation edit change two values and break the one-dial-one-edit
  rule; on the fixture both give shortest 4 and 768 reachable settings, so the choice is about clarity, not counts.
- Q: Do stars outside the sky (aliases beyond the edge) count as strays? → A: No; only sky points are judged
  (decisions 1 and 4). Every star has aliases outside a finite sky, so counting them (here over a window three times
  the sky) would leave no setting of the fixture solvable.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned sky that loads the same everywhere (Priority: P1)

A level designer stores a sky, its layers, the constellation and the budget as data; the same bytes load to the same
level on every platform, and any invalid level is refused with a precise reason.

**Why this priority**: every other story reads levels.

**Independent Test**: the 10 fixed levels round-trip byte for byte and their fingerprints are pinned; one invalid
level per reason code is refused with that code.

**Acceptance Scenarios**:

1. **Given** the fixture `r03-g22-fx-small`, **When** it is encoded and decoded, **Then** the bytes are identical and
   the fingerprint equals its pinned value.
2. **Given** a level with a period 7, a target outside the sky or a target that is also forbidden, **When** it is
   loaded, **Then** it is refused with the code for that rule and nothing is created.
3. **Given** a level whose start setting is already solved, **When** it is loaded, **Then** it is refused
   (`startSolved`).

---

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

The player turns and slides gratings; each gesture becomes one normalized action; an illegal one is refused with a
reason and a cue and leaves the state unchanged.

**Why this priority**: play must never corrupt state.

**Independent Test**: a fixed script of at least 40 actions yields exact settings and rejections and a pinned chain of
fingerprints.

**Acceptance Scenarios**:

1. **Given** the fixture at its start, **When** layer `l1` is turned to rotation 0, **Then** one edit is spent and the
   judgement stays `missing((5, 2))`.
2. **Given** the fixture, **When** an action names layer `l3`, the locked layer `l0`, rotation 8, offset 3 on a layer
   of period 3, or the current value, **Then** it is refused (`unknownLayer`, `lockedLayer`, `valueOutOfRange`,
   `valueOutOfRange`, `unchanged`) and the fingerprint is unchanged.
3. **Given** a spent budget, **When** another edit is tried, **Then** it is refused (`budgetExhausted`) while undo
   still works.

---

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

Whether the constellation is revealed is decided by integer arithmetic on the CPU; the readout lists every layer's lit
points, the stars, the strays and the judgement.

**Why this priority**: the renderer only portrays this truth.

**Independent Test**: at least 8 fixed settings are judged equal to an independent evaluation in the tests, covering
every judgement kind.

**Acceptance Scenarios**:

1. **Given** the fixture's solving setting (`l1` rotation 0 offset 1, `l2` rotation 2 offset 1), **When** it is
   judged, **Then** the stars are (2, 1), (5, 2), (2, 5), (5, 6) and the judgement is `solved(2)`.
2. **Given** the fixture with `l1` rotation 4 offset 1 and `l2` rotation 2 offset 1, **When** it is judged, **Then**
   the judgement is `forbidden((6, 5))`.
3. **Given** the fixture with `l1` rotation 1 offset 0 and `l2` rotation 2 offset 1, **When** it is judged, **Then**
   the judgement is `strays(3)` (the targets shine, but 3 strays exceed the allowance of 2).

---

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A commit reports the judgement; a failed commit leaves play open; undo, redo and restart restore exact earlier states.

**Why this priority**: recovery is needed for play but builds on stories 1–3.

**Independent Test**: at least 10 undo, redo and restart cases restore exact fingerprints.

**Acceptance Scenarios**:

1. **Given** the fixture after two edits, **When** the player undoes twice, **Then** the fingerprint equals the
   start's.
2. **Given** a failed commit, **When** it is reported, **Then** the setting, edits and history are unchanged and play
   stays open.

---

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract so that the level pipeline and the product search can certify
levels, witnesses and impossibility.

**Why this priority**: the compiler and solver features (R03-G22-02, R03-G22-03) depend on it.

**Independent Test**: `PuzzleValidator.certify` reports the fixture `valid` with shortest 4; the product search
refutes counterexample 1 with 0 solutions.

**Acceptance Scenarios**:

1. **Given** the fixture and its 4-edit witness, **When** it is certified with uniqueness `.goal` and maxLength 4,
   **Then** the certificate is `valid` with shortest 4.
2. **Given** counterexample 1, **When** an exhaustive product search runs, **Then** it reports 0 solutions and the
   refutation is accepted by `RefutationChecker`.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g22-fx-small`: a sky of 8 × 7 points; layer `l0` locked with period 2, rotation 2 (normal (1, 1)), offset 1;
layer `l1` with period 3, rotation 7, offset 0; layer `l2` with period 4, rotation 5, offset 3; targets (5, 2) and
(2, 5); forbidden (6, 5); stray allowance 2; budget 6.

- The start shows stars (3, 0), (7, 2), (3, 6) and is `missing((5, 2))`; it has 19 moves.
- All 768 settings (24 for `l1`, 32 for `l2`) are reachable; the farthest is 4 edits away; 20, 145 and 474 lie within
  1, 2 and 3 edits.
- Exactly one setting solves (`l1` 0/1, `l2` 2/1, `solved(2)`), 4 edits away by 24 shortest sequences. Of the
  others, 760 are `missing`, 1 is `forbidden` and 6 are `strays`.
- Without the forbidden point 2 settings would solve; with an unlimited allowance 7 would, the nearest 3 edits away.

### Edge Cases

- Two layers with parallel normals light whole lines together, so their stars form lines, not isolated points.
- A layer of period p lights points that differ by any integer vector (u, v) with a·u + b·v ≡ 0 (mod p); every star
  has such aliased copies, inside or outside the sky.
- A sky point lit by no layer setting at all (for example by parity against a locked period-2 layer) can never be a
  star.
- Turning a dial to its current value is refused as `unchanged`, never charged.
- A level with no forbidden point judges only targets and strays; an allowance of 8 lets every surplus star pass on a
  small sky.
- Aliases of a star that fall outside the sky are not stars and never count as strays (clarification 5).
- Turning a layer keeps its offset; the rotation and offset dials are independent edits (clarifications 1 and 4).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2201-001**: A level MUST be versioned, integer-only data holding the sky size (2 … 12 each), 2 … 4 layers
  (period 2 … 6, rotation 0 … 7, offset 0 … period − 1), the locked layers (sorted, distinct, fewer than the layers),
  1 … 8 targets and 0 … 8 forbidden points (inside the sky, row-major sorted, distinct, disjoint), the stray
  allowance (0 … 8), the edit budget (1 … 40) and `certifiedImpossible`.
- **FR-R03G2201-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) and its
  fingerprint the SHA-256 of that encoding; decoding MUST accept only canonical bytes.
- **FR-R03G2201-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError`, one stable
  code per rule (`r3-g22.*`), checked in a fixed order, including a start setting that is already solved
  (`startSolved`).
- **FR-R03G2201-004**: A layer MUST light points by decision 3 with the direction ring of decision 2, and the stars
  and strays MUST follow decision 4.
- **FR-R03G2201-005**: The judgement MUST follow decision 6 in its order.
- **FR-R03G2201-006**: The readout MUST give every layer's lit points, the stars, the strays and the judgement, with a
  stable hash of that readout.
- **FR-R03G2201-007**: The win predicate MUST be `solved(strays)` exactly by decision 6; the failure judgements MUST
  be `missing(point)`, `forbidden(point)`, `strays(count)` and, on a certified level at commit, `impossible`.
- **FR-R03G2201-008**: Actions MUST be normalized into `MoireObservatoryAction` (set rotation, set offset, undo, redo,
  restart, commit) with a tick; an illegal action MUST return `ActionRejected(reason, cue)` and change nothing.
- **FR-R03G2201-009**: Play MUST provide undo and redo by snapshot (setting and edits spent) and restart to the start
  setting as an undoable step.
- **FR-R03G2201-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g22-moire-observatory`, moves in a
  fixed order (unlocked layers in order; for each, rotations 0 … 7 then offsets 0 … p − 1, the current value
  skipped) and `isSolved` exactly when the judgement is solved, and MUST provide the prefix-sound constraint form of
  decision 8 for `ProductSearch`.
- **FR-R03G2201-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  judgement digest over every reachable setting MUST be defined for levels of at most 4,096 reachable settings.
- **FR-R03G2201-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or app
  dependency, and every public declaration MUST carry `///` documentation.

### Input schema (the stored level, proposal)

| Field | Meaning |
|---|---|
| `version` | schema version, 1 |
| `id` | slug of at most 32 characters |
| `width`, `height` | sky size, 2 … 12 each |
| `periods`, `rotations`, `offsets` | per layer (2 … 4, equal lengths): period 2 … 6, rotation 0 … 7, offset 0 … p − 1 |
| `locked` | sorted distinct layer indices whose dials are fixed; at least one layer stays unlocked |
| `targetX`, `targetY` | 1 … 8 target points, row-major sorted, distinct, inside the sky |
| `forbiddenX`, `forbiddenY` | 0 … 8 forbidden points, row-major sorted, distinct, inside the sky, no target |
| `allowance` | stray allowance, 0 … 8 |
| `budget` | edit budget, 1 … 40 |
| `certifiedImpossible` | true when no setting solves |

### Key Entities

- **Level**: the stored sky above; immutable.
- **Setting**: the rotation and offset of every layer; the puzzle's state.
- **Readout**: every layer's lit points, the stars, the strays and the judgement.
- **Judgement**: `solved(strays)`, `missing(point)`, `forbidden(point)`, `strays(count)` or `impossible`.
- **Action, rejection and play**: the normalized actions, their refusals with cues, and the play state with its
  history.

## Success Criteria *(mandatory)*

- **SC-R03G2201-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on the host
  and on both simulator runtimes.
- **SC-R03G2201-002**: At least one invalid-level case per reason code is refused with that code.
- **SC-R03G2201-003**: A fixed script of at least 40 actions gives exactly the expected settings and rejections, and
  its chain of fingerprints is pinned.
- **SC-R03G2201-004**: The readouts and judgements of at least 8 fixed settings equal an independent evaluation
  written in the tests, covering every judgement kind (solved, missing, forbidden, strays, impossible).
- **SC-R03G2201-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G2201-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 on the fixture.
- **SC-R03G2201-007**: On counterexample 1, an exhaustive `ProductSearch` finishes with 0 solutions and
  `RefutationChecker` accepts the refutation.
- **SC-R03G2201-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms (host,
  iOS 27.2 and iOS 26.5 simulators).

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. The fingerprint of play covers the setting, the edits spent and the outcome but not the last
  tick, so the same accepted actions on different ticks give the same fingerprints. The readout needs no snapshot: it
  is recomputed from the level and the setting over at most 144 points.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  layer, value out of range, locked layer, unchanged value, budget exhausted; undo and redo with an empty list are
  refused as nothing to undo or redo.
  - `shakeDial`: an unknown layer (`unknownLayer`: an id that is not a canonical `l<k>` of a layer 0 … n − 1) or a
    value outside its dial (`valueOutOfRange`: a rotation outside 0 … 7 or an offset outside 0 … p − 1);
  - `lockDial`: a locked layer (`lockedLayer`);
  - `flashBudget`: an edit over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), an unchanged value (`unchanged`), nothing to undo, nothing to
    redo.
- **UI behaviour:** none in this feature. The shimmering grid volumes and projected moiré fringes are presented from
  R03-G22-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never
  mockups, and all of it is code-only procedural art (no image, model or generated asset). Every layer's period,
  rotation and offset, every star and every target is also shown by a number or symbol, so colour is never required.
- **Limits:** a sky of 12 × 12 points, 4 layers of period 6, 8 targets, 8 forbidden points, an allowance of 8, a
  budget of 40. A readout tests at most 144 points against 4 layers; a level has at most (8 · 6)⁴ = 5,308,416
  settings, so the judgement digest is defined only for levels of at most 4,096 reachable settings (the fixture has
  768).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-23; the tests repeat that check.
Each is a certified impossibility whose reason is a congruence of the lattices.

1. **Parity (a target no setting can light).** `r03-g22-cx-parity`: a 4 × 4 sky; `l0` locked with period 2,
   rotation 2 (normal (1, 1)), offset 1, so it lights only points with x + y odd; `l1` with period 2, rotation 3,
   offset 1; target (2, 2); no forbidden point; allowance 1; budget 3. All 16 settings are `missing((2, 2))`; the
   level must carry `certifiedImpossible: true`. With the target moved to the odd point (1, 2) and allowance 8, 8
   settings would solve.
2. **A forbidden alias (the target drags a forbidden copy).** `r03-g22-cx-forbidden`: a 4 × 4 sky; `l0` locked with
   period 2, rotation 2, offset 1; `l1` with period 2, rotation 6, offset 1; target (2, 3); forbidden (0, 1);
   allowance 0; budget 3. The two points differ by (2, 2), so every period-2 grating that lights one lights the
   other: 8 settings are `forbidden((0, 1))` and 8 `missing((2, 3))`; the level must carry
   `certifiedImpossible: true`. With the forbidden point removed and allowance 8, 8 settings would solve.
3. **A stray alias (the target always brings a copy).** `r03-g22-cx-strays`: a 4 × 3 sky; `l0` locked with period 2,
   rotation 6 (normal (−1, 1)), offset 0; `l1` with period 2, rotation 5, offset 1; target (3, 1); no forbidden
   point; allowance 0; budget 3. The point (1, 1), two to the left, is lit by every setting that lights the target:
   8 settings are `strays` and 8 `missing((3, 1))`; the level must carry `certifiedImpossible: true`. With allowance
   1, 6 settings would solve.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Moire Observatory rules. None exists. It
never adds a second ring arithmetic, puzzle contract, product search, canonical encoding or fingerprint. It is also
rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the differences
that make that impossible are (only here are stars the coincidences of several turned and slid line gratings, with
the aliasing their periods force):

- **Wavefront Weaver (R03-G18):** wave sources on a lattice whose summed intensities at taxicab travel distances must
  meet thresholds. Here nothing sums and nothing travels: a point is a star only when every grating's lines pass
  through it, a pure conjunction of congruences.
- **Interference Orchard (R03-G15):** emitter powers on a cosine table summed at fruit spots. No gratings, no
  direction ring, no coincidence rule.
- **Polar Waveglass (R03-G09) and Sinewave Sculptor (R03-G11):** curves summed from harmonics and judged by crests or
  windows; here there is no curve.
- **Neon Mosaic Route (R03-G12) and Spectrum Garden (R03-G13):** hue arithmetic on tiles and panes; no gratings.
- **Round two:** no game overlays line gratings.

`MoireObservatoryCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `MoireObservatory`).
- The VisualCore API baseline is unchanged (no lift, research S1) and the documented-API checks pass.
- No reference regression is needed: VisualCore does not change.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `MoireObservatoryCore` and `MoireObservatoryCoreTests` added.
- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySky.swift`: the direction ring, the setting, the
  lit points, stars and strays, the readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/MoireObservatory/CoreTests/` (level, sky, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: round-three host group c gains `MoireObservatory`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G22 joins the twenty-one
  round-three games there. It is linked into the app only from R03-G22-10 as a candidate and integrated at X-R03-G22.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Periods, rotations, offsets, stars and targets are readable as numbers and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used, all committed and tested: Phase
  Garden (R03-G21-01, its core committed with 67 host tests passing) and Time-Lock Labyrinth (R03-G20-01, 65 host
  tests); both records wait on the simulator checks. Their play, rejection, constraint and pinning shapes this kernel
  follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` section 5.22 (the prompts from line 23549) and the level manifest,
    acceptance scenarios and fault matrix that follow.
  - `docs/catalog/experience-catalog.json`: R03-G22 (golden seed `850b92ced8fb`).
  - Auto-Creator.md section 9.1, the R03-G22 card.
