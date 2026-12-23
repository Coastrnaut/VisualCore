# Feature Specification: R03-G23-01 — Aurora Geode: domain rules and normalized action contract

**Feature Branch**: `r03-g23-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G23-01 (migration ledger, game feature of experience R03-G23) · FR-R03G2301-###,
SC-R03G2301-###, T-R03G2301-###

**Input**: the archived R03-G23-01 `/speckit-specify` prompt (round3.md 5.23.7, line 24610), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Aurora Geode ("Tune internal light sources to project
a matching aurora outside crystal").

Canonical overrides:

- **Packaging (ADR-0009).** Aurora Geode is experience R03-G23 (`r03-g23.aurora-geode`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/AuroraGeode` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `AuroraGeodeCore` (the twenty-third round-three core target) with
    its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G23 and its gate X-R03-G23.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G23`): 100 levels with tiers and seeds. The levels, their
  compiler and their solver are R03-G23-02 and R03-G23-03; this feature defines the state, actions and predicates
  those levels use.
- **The source's generic predicate is made concrete by the pitch's own verb.** The archived design shares the family
  template of the crystal games (state model "vertex planes n·x ≤ d; polytope clipping"; win "place, cleave or rotate
  pieces until target mass/volume and adjacency topology match"; controls "Rotate/cut/exchange crystal solids"). The
  pitch says what is tuned here: light sources inside a crystal, until the aurora they project outside matches a
  target. The crystal is a convex lattice polygon bounded by half-planes n·x ≤ d with compass normals (the source's
  vertex planes), the sources are turned and moved inside it, and every candidate move is checked against the
  half-planes (the source's "convex clipping check on candidate action"; decisions 1 … 8). The source's "exact
  discrete state BFS" is the breadth-first search over source settings. Nothing is cleaved here; the bevel cuts are
  level data.
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G22-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **Ring arithmetic** (`Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`): `RingTurns.wrapped` for the
    aim dial and the fan's ring neighbours.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules` (with
    `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G23-02 and R03-G23-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`; the kernel's constraint form (decision 9)
    feeds them.
  - **Encoding, hashing and history:** `CanonicalJSON` (sorted keys, LF, integers only) and its `fingerprint`,
    `StableHash` (SHA-256), `ReachableDigest` (a breadth-first digest of reachable settings), `SnapshotHistory` (undo
    and redo), `CurriculumText.isSlug` (ids) and `ReasonCodedError` (typed errors with a stable reason code).
  - **One lift (plan research S1).** The crystal games that follow (Snowflake Foundry R03-G24, Geode Locksmith
    R03-G25, Icy Polyhedron R04-G01, Crystal Phase Shift R04-G02) share the state model n·x ≤ d. The existing exact
    `HalfSpace` of `VisualCoreMath` (R03-F03) gains a lattice-point slack, a strict-inside test and the exact first
    exit of an integer ray (decisions 3 and 5) in a new file `HalfSpace+Ray.swift`, with an API baseline update and
    the seven-step reference regression in two chunks. The compass ring stays in the kernel.

## Product meaning

The player looks into a crystal cut from a lattice: a rectangle whose corners may be bevelled, its facets facing the
eight compass directions. Inside sit one to four small light sources. Each casts a narrow fan of three coloured bands
(a faux dispersion), and every band leaves the crystal through the facet its ray meets first, painting that facet from
outside: the aurora. The player turns the sources and steps them around inside the crystal until every facet shows
exactly the bands the target aurora asks for. The bevels decide where light goes: a band that leaves exactly through
a corner spills onto both facets that meet there, which is sometimes the only way to light two facets at once and
sometimes the stray that spoils a solution.

### Decisions recorded at specify (autonomous, owner delegation)

1. **Compass ring.** Directions are the 8 compass vectors in ring order: (1, 0), (1, 1), (0, 1), (−1, 1), (−1, 0),
   (−1, −1), (0, −1), (1, −1) (E, NE, N, NW, W, SW, S, SE), 45° apart; a dial over them wraps.
2. **Crystal.** A crystal has a width W and a height H (4 … 10 each) and four corner cuts (NE, NW, SW, SE), each
   0 … min(W, H) − 2. It is the region 0 ≤ x ≤ W, 0 ≤ y ≤ H further bounded, for each cut c > 0, by the bevel facet
   whose outward normal is that corner's diagonal (NE: x + y ≤ W + H − c; NW: −x + y ≤ H − c; SW: −x − y ≤ −c;
   SE: x − y ≤ W − c). Every facet has a compass normal; a facet is named by its compass index (E 0 … SE 7). The four
   sides always exist and must keep positive length (W − cut NW − cut NE ≥ 1 on N, W − cut SW − cut SE ≥ 1 on S,
   H − cut NW − cut SW ≥ 1 on W, H − cut NE − cut SE ≥ 1 on E); a bevel exists exactly when its cut is positive.
3. **Interior.** A source may stand only on a lattice point strictly inside every facet (n·p < d for all present
   facets). Interior points are ordered row-major (by y, then x).
4. **Sources.** A level has 1 … 4 sources on distinct interior points, each with an aim 0 … 7 (a compass direction).
   Sources may be locked; at least one is free.
5. **Bands and exits.** A source's fan has three bands: band 0 along aim − 1, band 1 along the aim, band 2 along
   aim + 1 (ring steps, wrapping). A band from point p along v leaves through the facet whose plane its ray meets
   first: over the present facets with n·v > 0, the least t = (d − n·p)/(n·v), compared exactly as rationals. When two
   facets share the least t, the ray leaves through their corner and the band **spills** onto both.
6. **Aurora.** A facet's aurora is the set of bands (a 3-bit mask, band b as bit b) that leave through it.
7. **Target and judgement.** The level fixes a target mask 0 … 7 for every compass index (0 for an absent facet; at
   least one non-zero). In this order: the first facet (compass order) missing a target band (bands 0 … 2) gives
   `dark(facet, band)`; else the first facet showing a band outside its target gives `stray(facet, band)`; else
   `solved`. A level with `certifiedImpossible` judges `impossible` at commit.
8. **Edits.** The player turns a free source to another aim, or steps it one compass step to a point that is interior
   and not occupied by another source (the convex clipping check on the candidate). Each accepted edit costs one of
   the budget (1 … 40). Locked sources never change. The start setting must not be solved.
9. **Constraint form (for `ProductSearch`).** The variables are, for each free source in order, its aim (domain 8)
   then its position (an index into the interior points, row-major). A source is decided when its variables are;
   locked sources are always decided. A prefix violates constraint 0 when two decided sources share a point, and
   constraint 2 when a decided source sends a band to a facet whose target lacks it (more sources only add bands, so
   this is sound). A full assignment also violates constraint 1 when some facet misses a target band. A solved
   assignment violates nothing; a prefix that is too long or holds a value outside its domain violates nothing.

## Clarifications

### Session 2026-12-23

Five questions, each resolved autonomously with the recommended option under the owner's standing delegation and
checked by the independent Python model where it changes counts.

- Q: When a band leaves exactly through a corner, does it spill onto both meeting facets or fail the setting as a
  glint? → A: It spills onto both (decision 5). As a failure, 5,354 of the fixture's 5,760 settings would fail on a
  corner alone, so most of the puzzle would be avoiding corners; spilling makes corners a tool (both fixture
  solutions need two spills) and a trap (counterexample 2).
- Q: Does a source cast a fan of three adjacent bands or a single beam? → A: Three bands, aim − 1, aim and aim + 1
  (decision 5), the source's faux dispersion. A single beam reduces every facet's aurora to one bit; the fixture's
  target (which asks for several bands on N and SW) would have no solving setting at all.
- Q: May a source stand on a facet, or only strictly inside the crystal? → A: Only strictly inside (decision 3). On a
  facet a band can leave at t = 0, which has no direction; allowing the boundary would also raise the fixture's
  reachable settings from 5,760 to 35,328 and its solutions from 2 to 4.
- Q: When several failures apply, is the order dark then stray, or stray first? → A: Dark, then stray (decision 7).
  Stray first would make 5,706 of the fixture's settings read `stray` and only 52 `dark`, hiding which target band is
  still missing; dark first names the band the player still has to bring.
- Q: Does a source step along all 8 compass directions or only the 4 axes? → A: All 8 (decision 8), the same ring as
  the aim. Axis-only steps keep the fixture's 5,760 reachable settings but cut its start moves from 23 to 19 and push
  one of the two solutions from 4 edits to 5, so the two mirror-image solutions would no longer be equally near.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned crystal that loads the same everywhere (Priority: P1)

A level designer stores a crystal, its sources, the target aurora and the budget as data; the same bytes load to the
same level on every platform, and any invalid level is refused with a precise reason.

**Why this priority**: every other story reads levels.

**Independent Test**: the 10 fixed levels round-trip byte for byte and their fingerprints are pinned; one invalid
level per reason code is refused with that code.

**Acceptance Scenarios**:

1. **Given** the fixture `r03-g23-fx-small`, **When** it is encoded and decoded, **Then** the bytes are identical and
   the fingerprint equals its pinned value.
2. **Given** a level with a cut that leaves a side of length 0, a source on the boundary, two sources on one point or
   a target band on an absent facet, **When** it is loaded, **Then** it is refused with the code for that rule and
   nothing is created.
3. **Given** a level whose start setting is already solved, **When** it is loaded, **Then** it is refused
   (`startSolved`).

---

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

The player turns and steps sources; each gesture becomes one normalized action; an illegal one is refused with a
reason and a cue and leaves the state unchanged.

**Why this priority**: play must never corrupt state.

**Independent Test**: a fixed script of at least 40 actions yields exact settings and rejections and a pinned chain of
fingerprints.

**Acceptance Scenarios**:

1. **Given** the fixture at its start (`3.3/2,3.1/5`), **When** source `s1` steps west, **Then** one edit is spent,
   the setting is `3.3/2,2.1/5` and the judgement stays `dark(4, 1)`.
2. **Given** the fixture, **When** an action names source `s2`, aim 8, a step of `s0` north (to (3, 4), on the N
   facet) or a turn of `s0` to its current aim 2, **Then** the refusals are `unknownSource`, `valueOutOfRange`,
   `outsideCrystal` and `unchanged` respectively, and the fingerprint is unchanged; after `s0` steps south to
   (3, 2), a further step south onto `s1` at (3, 1) is refused (`occupied`).
3. **Given** a spent budget, **When** another edit is tried, **Then** it is refused (`budgetExhausted`) while undo
   still works.

---

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

Whether the aurora matches is decided by integer and rational arithmetic on the CPU; the readout lists every band's
exit facets, every facet's aurora and the judgement.

**Why this priority**: the renderer only portrays this truth.

**Independent Test**: at least 8 fixed settings are judged equal to an independent evaluation in the tests, covering
every judgement kind.

**Acceptance Scenarios**:

1. **Given** the fixture's solving setting `3.1/3,2.1/5`, **When** it is judged, **Then** `s0`'s band 1 spills onto
   N and W, `s1`'s band 2 spills onto SW and S, the aurora is N {0, 1}, W {1}, SW {0, 1, 2}, S {2}, and the judgement
   is `solved`.
2. **Given** the fixture's start `3.3/2,3.1/5`, **When** it is judged, **Then** the aurora is N {0, 1, 2},
   SW {0, 1}, S {1, 2}, SE {2} and the judgement is `dark(4, 1)` (W lacks band 1).
3. **Given** the fixture at `2.2/3,3.1/5`, **When** it is judged, **Then** the judgement is `stray(4, 2)`.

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

**Why this priority**: the compiler and solver features (R03-G23-02, R03-G23-03) depend on it.

**Independent Test**: `PuzzleValidator.certify` reports the fixture `valid` with shortest 4; the product search
refutes counterexample 1 with 0 solutions.

**Acceptance Scenarios**:

1. **Given** the fixture and a 4-edit witness (`s1` steps west, `s0` steps south twice, `s0` turns to aim 3), **When**
   it is certified with uniqueness `.none` and maxLength 4, **Then** the certificate is `valid` with shortest 4 (the
   two mirror-image solutions make `.goal` impossible by design; plan research S5).
2. **Given** counterexample 1, **When** an exhaustive product search runs, **Then** it reports 0 solutions and the
   refutation is accepted by `RefutationChecker`.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g23-fx-small`: a crystal of 5 × 4 with the SW and SE corners cut by 2 (facets E, N, W, SW, S, SE; 10 interior
points); two free sources, `s0` at (3, 3) aimed N (2) and `s1` at (3, 1) aimed SW (5); target N {0, 1}, W {1},
SW {0, 1, 2}, S {2}, every other facet empty; budget 6.

- The start `3.3/2,3.1/5` is `dark(4, 1)`; it has 23 moves.
- All 5,760 settings are reachable; 24, 223, 1,038, 2,764 and 4,878 lie within 1 … 5 edits, all within 6.
- Exactly two settings solve, `3.1/3,2.1/5` and `2.1/5,3.1/3` (the same two fans with the sources swapped), each
  4 edits away by 24 shortest sequences; both need two corner spills. Of the others, 5,736 are `dark` and 22 `stray`.

### Edge Cases

- A band whose ray meets two facets at once (a corner) spills onto both; on an unbevelled corner both are sides, on a
  bevelled one a side and the bevel.
- A source next to a facet sends the whole fan out through it only when no other facet is nearer along a band.
- A step that would land on a facet (not strictly inside) or outside is refused (`outsideCrystal`), never clamped.
- A step onto another source's point is refused (`occupied`); sources never share a point.
- Turning a source to its current aim is refused as `unchanged`, never charged.
- A facet absent from the crystal (an uncut corner) can never show a band; a target on it is refused at load.
- A source on a facet is never allowed, so no band leaves at distance 0 (clarification 3).
- When a setting both misses a target band and shows a stray band, it reads `dark` (clarification 4).
- A crystal with no cuts is a rectangle with 4 facets; a diagonal band whose ray passes exactly through a corner
  spills onto both sides that meet there.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2301-001**: A level MUST be versioned, integer-only data holding the crystal size (4 … 10 each), the four
  corner cuts (0 … min(W, H) − 2, every side of positive length), 1 … 4 sources (interior, distinct points, aim
  0 … 7), the locked sources (sorted, distinct, fewer than the sources), the 8 target masks (0 … 7, zero on absent
  facets, at least one non-zero), the edit budget (1 … 40) and `certifiedImpossible`.
- **FR-R03G2301-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) and its
  fingerprint the SHA-256 of that encoding; decoding MUST accept only canonical bytes.
- **FR-R03G2301-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError`, one stable
  code per rule (`r3-g23.*`), checked in a fixed order, including a start setting that is already solved
  (`startSolved`).
- **FR-R03G2301-004**: The crystal's facets and interior MUST follow decisions 1 … 3, and every band's exit MUST
  follow decision 5 with exact rational comparison and corner spill.
- **FR-R03G2301-005**: The judgement MUST follow decision 7 in its order.
- **FR-R03G2301-006**: The readout MUST give every band's exit facets, every facet's aurora and the judgement, with a
  stable hash of that readout.
- **FR-R03G2301-007**: The win predicate MUST be `solved` exactly by decision 7; the failure judgements MUST be
  `dark(facet, band)`, `stray(facet, band)` and, on a certified level at commit, `impossible`.
- **FR-R03G2301-008**: Actions MUST be normalized into `AuroraGeodeAction` (turn, step, undo, redo, restart, commit)
  with a tick; an illegal action MUST return `ActionRejected(reason, cue)` and change nothing.
- **FR-R03G2301-009**: Play MUST provide undo and redo by snapshot (setting and edits spent) and restart to the start
  setting as an undoable step.
- **FR-R03G2301-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g23-aurora-geode`, moves in a fixed
  order (free sources in order; for each, turns to aims 0 … 7 then steps along directions 0 … 7, the current aim and
  illegal steps skipped) and `isSolved` exactly when the judgement is solved, and MUST provide the prefix-sound
  constraint form of decision 9 for `ProductSearch`.
- **FR-R03G2301-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  judgement digest over every reachable setting MUST be defined for levels of at most 8,192 reachable settings.
- **FR-R03G2301-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or app
  dependency, and every public declaration MUST carry `///` documentation.

### Input schema (the stored level, proposal)

| Field | Meaning |
|---|---|
| `version` | schema version, 1 |
| `id` | slug of at most 32 characters |
| `width`, `height` | crystal size, 4 … 10 each |
| `cuts` | 4 corner cuts in the order NE, NW, SW, SE, each 0 … min(W, H) − 2, every side of positive length |
| `sourceX`, `sourceY`, `aims` | 1 … 4 sources (equal lengths): interior, distinct points, aim 0 … 7 |
| `locked` | sorted distinct source indices that never change; at least one source stays free |
| `targets` | 8 masks 0 … 7 by compass index; 0 on absent facets; at least one non-zero |
| `budget` | edit budget, 1 … 40 |
| `certifiedImpossible` | true when no setting solves |

### Key Entities

- **Level**: the stored crystal above; immutable.
- **Setting**: every source's point and aim; the puzzle's state.
- **Readout**: every band's exit facets, every facet's aurora and the judgement.
- **Judgement**: `solved`, `dark(facet, band)`, `stray(facet, band)` or `impossible`.
- **Action, rejection and play**: the normalized actions, their refusals with cues, and the play state with its
  history.

## Success Criteria *(mandatory)*

- **SC-R03G2301-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on the host
  and on both simulator runtimes.
- **SC-R03G2301-002**: At least one invalid-level case per reason code is refused with that code.
- **SC-R03G2301-003**: A fixed script of at least 40 actions gives exactly the expected settings and rejections, and
  its chain of fingerprints is pinned.
- **SC-R03G2301-004**: The readouts and judgements of at least 8 fixed settings equal an independent evaluation
  written in the tests, covering every judgement kind (solved, dark, stray, impossible) and at least one corner spill.
- **SC-R03G2301-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G2301-006**: `PuzzleValidator.certify` reports `valid` with shortest 4 on the fixture.
- **SC-R03G2301-007**: On counterexample 1, an exhaustive `ProductSearch` finishes with 0 solutions and
  `RefutationChecker` accepts the refutation.
- **SC-R03G2301-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms (host,
  iOS 27.2 and iOS 26.5 simulators).

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. The fingerprint of play covers the setting, the edits spent and the outcome but not the last
  tick, so the same accepted actions on different ticks give the same fingerprints. The readout needs no snapshot: it
  is recomputed from the level and the setting (at most 12 bands against at most 8 facets).
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown
  source, value out of range, locked source, unchanged aim, outside the crystal, occupied, budget exhausted; undo and
  redo with an empty list are refused as nothing to undo or redo.
  - `shakeSource`: an unknown source (`unknownSource`: an id that is not a canonical `s<k>` of a source 0 … n − 1) or
    a value outside its dial (`valueOutOfRange`: an aim or a step direction outside 0 … 7);
  - `lockSource`: a locked source (`lockedSource`);
  - `bumpFacet`: a step that leaves the interior (`outsideCrystal`) or lands on another source (`occupied`);
  - `flashBudget`: an edit over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), an unchanged aim (`unchanged`), nothing to undo, nothing to
    redo.
- **UI behaviour:** none in this feature. The faceted shells, refraction-style caustics and the projected aurora are
  presented from R03-G23-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer
  there, never mockups, and all of it is code-only procedural art (no image, model or generated asset). Every
  source's point and aim, every band number and every facet's target and aurora is also shown by a number or symbol,
  so colour is never required.
- **Limits:** a crystal of 10 × 10 (at most 81 interior points), 4 sources, 12 bands, 8 facets, a budget of 40. A
  readout computes 12 exits against at most 8 facets; a level has at most (8 · 81)⁴ settings, so the judgement digest
  is defined only for levels of at most 8,192 reachable settings (the fixture has 5,760).

## Counterexamples (real cases the rules must catch)

All three use the fixture's crystal (5 × 4, SW and SE cut by 2) and were checked by an independent enumeration of
every setting on 2026-12-23; the tests repeat that check. Each is a certified impossibility whose reason is the
geometry of first exits.

1. **Opposite faces (one band, one ray).** `r03-g23-cx-opposite`: one free source at (2, 2) aimed E; target E {1} and
   W {1}; budget 3. A band is one ray: it leaves through one facet, or two that meet at a corner, and E and W never
   meet. All 80 settings fail: 66 `dark(0, 1)` and 14 `dark(4, 1)`; the level must carry `certifiedImpossible: true`.
2. **A corner spill (the bevel cannot take the whole fan).** `r03-g23-cx-spill`: one free source at (3, 2) aimed E;
   target SW {0, 1, 2} only; budget 3. Every fan that sends all three bands to the SW bevel spills one of them onto
   a neighbouring facet through a corner: of the 80 settings, 77 are `dark` and 3 are `stray` (`2.1/5` reads
   `stray(6, 2)`, `1.2/5` and `2.2/5` read `stray(4, 0)`); the level must carry `certifiedImpossible: true`.
3. **A collision (the target needs two sources on one point).** `r03-g23-cx-collide`: two free sources, `s0` at
   (2, 1) aimed E and `s1` at (4, 3) aimed W; target E {0, 2}, N {0, 1, 2}, W {2}, S {0}, SE {0, 1}; budget 6. This
   aurora is cast only by both sources on (2, 1), aimed E and N, which play never allows: all 5,760 reachable
   settings are `dark`; the level must carry `certifiedImpossible: true`.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Aurora Geode rules. None exists. It never
adds a second ring arithmetic, half-space, puzzle contract, product search, canonical encoding or fingerprint. It is
also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the
differences that make that impossible are (only here does light leave a convex crystal through the half-plane its ray
meets first, with corners spilling onto two facets):

- **Photon Orchard (R03-G17):** axis beams on a 3D lattice redirected by prisms with hue shifts. Here light never
  bounces, turns or changes hue; each band's fate is a single first-exit comparison against the crystal's facets.
- **Phase Prism (R03-G08):** Gaussian-integer intensities through layers of optics. No intensities, no layers.
- **Color Vaults (R03-G16):** hue gates in nested chambers. No hue arithmetic, no chambers.
- **Moire Observatory (R03-G22):** stars as coincidences of line gratings. No gratings, no congruences.
- **Round two:** no game projects light from inside a convex polygon.

`AuroraGeodeCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `AuroraGeode`); the shared tests run in the VisualCore
  host job.
- The VisualCore API baseline is updated for the three `HalfSpace` members and two limits, the VisualCore host tests
  pass once on the changed sources and the seven-step reference regression runs in two chunks (the simulator chunk
  waits on the owner step); the documented-API checks pass.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `AuroraGeodeCore` and `AuroraGeodeCoreTests` added.
- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCrystal.swift`: the compass ring, facets, interior, band
  exits with corner spill, the aurora, the readout, the judgement and its constraint form.
- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/AuroraGeode/CoreTests/` (level, crystal, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: round-three host group c gains `AuroraGeode`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.
- `Packages/VisualCore/Sources/VisualCoreMath/HalfSpace+Ray.swift` and
  `Packages/VisualCore/Tests/VisualCoreMathTests/HalfSpaceRayTests.swift`, with the API baseline update
  (`docs/api/visualcore-public-api.txt`).

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G23 joins the twenty-two
  round-three games there. It is linked into the app only from R03-G23-10 as a candidate and integrated at X-R03-G23.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Points, aims, bands and facets are readable as numbers and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used, all committed and tested: Moire
  Observatory (R03-G22-01, its core committed with 69 host tests passing) and Phase Garden (R03-G21-01, 67 host
  tests); both records wait on the simulator checks. Their play, rejection, constraint and pinning shapes this kernel
  follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` section 5.23 (the prompts from line 24610) and the level manifest,
    acceptance scenarios and fault matrix that follow.
  - `docs/catalog/experience-catalog.json`: R03-G23 (golden seed `11a4807c47d0`).
  - Auto-Creator.md section 9.1, the R03-G23 card.
