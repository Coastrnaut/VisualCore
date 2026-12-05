# Feature Specification: R03-G05-03 — Color Alchemy Spires: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g05-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G05-03 (migration ledger, game feature of experience R03-G05) · FR-R03G0503-###,
SC-R03G0503-###, T-R03G0503-###

**Input**: the archived R03-G05-03 `/speckit-specify` prompt (round3.md) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12;
secondary glyph code." Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `ColorAlchemySpiresCore` in `Packages/ExperiencesRound03` and adds
  no app target, bundle identifier, scheme or store listing. The experience `r03-g05.color-alchemy-spires` is
  premium; entitlement comes from the shared purchase controller, and nothing in this feature touches it.
- **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G05-01 (pass 2026-12-04): `ColorAlchemySpiresLevel` (a board of 2 … 6 by 2 … 6 cells of plinths, rocks and
    fixed spires on the shared `CellGrid`, 1 … 3 heights, a tray of 1 … 6 disc kinds with distinct transfers 1 … 11
    and counts 1 … 9, 1 … 12 row or column beams at a height with a source and a target hue, budget 1 … 50, hold 7,
    stored form, fingerprint), `ColorAlchemySpiresField` (the exact integer judge: beam traces on the hue ring
    `HueStep`, the same-height exclusion of neighbouring cells, arrivals and the one reason of a non-solving board),
    `ColorAlchemySpiresPlay` (place, lift, undo, redo, restart, commit; place and lift cost 1 move) and
    `ColorAlchemySpiresPuzzle` (shared puzzle contract).
  - R03-G05-02 (pass 2026-12-04): `ColorAlchemySpiresSolver` (witness of least move distance, fewest changed plinths,
    the lifts and places that reach it, solving count over the whole space, contrast, work budget, refutation
    certificate of at most 65,536 entries), the constraint evaluators `trayHolds`, `beamHolds` and `pairHolds`,
    `ColorAlchemySpiresReplay` (digest, actions, witness and certificate checks) and the shared `BoundedStacks`
    (VisualCoreMath).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner`); R02-F23
  (`PuzzleValidator`); R03-G03-03's `CurriculumBandFiller` and `StoredJSONValue`; R03-G04-03's `CurriculumText`;
  R03-G03-02's `ProductSearch`, `RefutationChecker` and `FingerprintChain`; VisualCoreMath (`SeededRandom`,
  `SeedDerivation`, `StableHash`, `CellGrid`, `HueStep`, `BoundedStacks`).
- **Reuse (owner ruling 2026-12-03):** Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago each
  still carry the same small curriculum helpers: a level id of a prefix and a three-digit number, the check that a
  range lies within bounds, the variety plan over the manifest's level seeds and bands, and the read of a stored
  resource's bytes. Color Alchemy Spires would be the fifth copy, so these are lifted into VisualCoreSimulation as a
  proposal, and the four earlier games adopt them with their stored curricula and digests byte-identical.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (luminous radial gradients, faceted glass spires, spline light tubes
  and glow) belong to R03-G05-04 (hero renderer), which renders levels of this curriculum; no mock-up or screenshot
  is claimed here.

## Clarifications

### Session 2026-12-04

These were answered autonomously under the owner's standing delegation. The facts were checked read-only:
`ColorAlchemySpiresLevel.init` checks the stock (each tray count at least the plinths' start use of that kind) and
throws `startSolved` when the start already solves; `ColorAlchemySpiresSolver.solve` searches the whole product of the
plinths' `BoundedStacks` ranks, checks the tray kinds at every depth and each beam and pair at its decision depth,
reports the solving count (`SpireWitness.solvingStackings`), the move distance (`moveCount`) and a certificate of at
most 65,536 entries; the play's budget counts places and lifts (undo, redo, restart and commit are free); the
judgement digest is defined only for levels of at most 4,096 reachable boards; `CurriculumBandFiller.fill` derives
the seeds, tallies rejections, throws `vc.curriculum.exhausted` and sorts by (order, fingerprint); `CurriculumText`
(R03-G04-03) holds `isSlug`, `seedHex`, `seed(hex:)`, `joined` and `catalogDigest`; and Harmonic Helix, Ripple
Clockwork, Prism Symphony and Harmonic Archipelago each still define the same `within` (a range inside bounds) and
`resourceData` (`Bundle.module` bytes of the stored JSON), the last three the same `levelID` and `plannedVariety`
(seeds `SeedDerivation.derive(seed, i)` and bands i / 20 into `LevelVarietyPlanner.plan`), and Harmonic Helix the same
two inline (`String(format: "hh-%03d")` and the plan over the ordered levels). The prompt's input-model, camera,
gesture, geometry, normal and shading choices do not arise in a data-only feature; they belong to R03-G05-04 and
later; D3 resource caps do not arise either (no device work before ImplementationLock-100).

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `ColorAlchemySpiresCore`
    (`ColorAlchemySpiresCurriculum.json`, schema 1, sorted keys, LF). The app decodes it, checks the schema and the
    digest, and refuses a mismatch with `r3-g05.curriculum`. A host test recompiles from the manifest, one band per
    test case, and requires byte equality with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: What are the band shapes? → A: The table of "Band shapes" below, with these rules.
  - Kinds have distinct transfers drawn from 1 … 11 in ascending order. Tray counts are the target's use of each kind
    plus the band's spare (1 in bands 1–2, 0 or 1 in bands 3–4, 0 in band 5), at least 1, at most 9, and at least
    the start's use.
  - Every target disc lies under at least one beam of its height, every beam's line holds at least one target disc
    at the beam's height, the beam's source is drawn from 0 … 11 and its target is the arrival of the target's trace;
    the target holds no neighbouring conflict and does not overdraw the tray.
  - The start is the target changed by drawn edits (a lift of a target disc, a wrong disc placed, a disc of another
    kind); its move distance (Σ `BoundedStacks.distance` over the plinths) is the band's move range.
  - **Fallback (planning probe):** if a band's `undecided` or `uncertified` rejections keep it from filling within its
    attempts, the probe narrows that band in this order: fewer kinds, then fewer beams' freedom (more rocks), then a
    smaller board; the narrowed values are recorded in research and the table here. No band is ever widened beyond
    the R03-G05-01 limits.
  - **Rejected:** heights 3 before device testing shows a three-layer spire is readable (domain 40 per plinth with 3
    kinds); beams drawn independently of the target (most would cross no disc and teach nothing); a loose tray in
    the late bands (spare discs are the main source of second solutions, counterexample 1).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band,
  with the ideas and idea-use rules of the "Ideas" section below.
  - An authored level is a fixed recipe (board with rocks and fixed spires, tray, beams, target and start stacks) and
    a note of at most 80 characters. Authored levels pass every check; a failing one refuses the whole compilation.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band (the
    generator's uniqueness proof is the same, and 2 suffice to introduce each band's ideas).
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `cas-001` … `cas-100`.
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target>`, the target as its cells in row-major order joined by ";" with each stack's
    kinds bottom to top joined by "," (`CurriculumText.joined`; an empty stack is empty text).
  - The geometry key is the fingerprint of the level with its id set to `cas-key` and every plinth's start stack
    emptied. A catalog level's empty board never solves (its one solution holds a disc under every beam's line), so
    the key level always exists; a candidate whose key level is refused is rejected as `invalidLevel`.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: What exactly is lifted into VisualCore, and who adopts it? → A: Four game-free helpers.
  - `CurriculumText.levelID(prefix:index:)` ("<prefix>-" and index + 1 padded to 3 digits),
    `CurriculumText.isWithin(_:_:)` (a range inside bounds) and `CurriculumText.resourceData(bundle:name:)` (the
    bytes of `<name>.json` in a bundle, nil when missing or unreadable) in VisualCoreSimulation, and
    `LevelVarietyPlanner.planCurriculum(_:seed:bands:perBand:)` (the plan over seeds `SeedDerivation.derive(seed, i)`
    and bands i / perBand for bands · perBand levels).
  - Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago forward their private copies to them;
    their stored curricula, digests and every pinned test value stay byte-identical.
  - **Rejected:** a generic curriculum type with entries and resource loading (each game's entry fields and errors
    differ, and that layer would need game types); leaving the helpers copied (a fifth copy).

## Product meaning

A player of Color Alchemy Spires meets 100 levels in a fixed order. Coloured beams cross a board of plinths; the
player stacks glass discs from a shared tray on the plinths, and every disc a beam passes at its height turns the
beam's hue round the 12-step colour wheel by the disc's transfer. A level is won when every beam arrives at its target
hue, no two neighbouring spires hold the same disc kind at the same height, and the tray is not overdrawn. The first
levels teach one idea at a time: one beam through one spire, lifting a wrong disc, two beams crossing one spire, a
rock that blocks a spire, fixed spires that cannot be moved, a scarce tray, then stacked heights where each beam reads
its own layer. Every level is winnable within its move budget, has exactly one solving stacking, and differs from
every other level. The same catalog appears on every device because it is compiled from a fixed seed and checked
against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 levels (Priority: P1)

The player opens Color Alchemy Spires and finds 100 levels in 5 bands of 20, from one beam on a small board to
several crossing beams over stacked spires with rocks, fixed spires and a scarce tray. Each level is winnable within
its budget.

**Why this priority**: without a catalog there is nothing to play; the renderer, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `ColorAlchemySpiresReplay.verify` and its
   moves are played through the public play followed by a commit, **Then** both give `solved` and the moves are at
   most the level's budget.

---

### User Story 2 - The same catalog everywhere (Priority: P1)

The catalog is a pure function of the manifest (id, seed, bands) and the authored levels. Compiling twice, or on
another platform, gives the same bytes and the same digest.

**Why this priority**: progress, hints and replays refer to levels by index and fingerprint.

**Independent Test**: compile twice and compare the digest with a pinned constant on the host and both simulators.

**Acceptance Scenarios**:

1. **Given** the stored catalog, **When** it is loaded on the host, iOS 27.2 and iOS 26.5, **Then** its digest equals
   the pinned value on all three.
2. **Given** the manifest with a different seed, **When** compiled, **Then** the generated levels differ and the
   authored ones do not.

---

### User Story 3 - Each level is unique, proven and fair (Priority: P1)

Every catalog level has exactly one solving stacking in the whole space of its plinths' stacks, proven by the
solver's refutation certificate and re-checked from the level alone; a contrasting wrong move that the level blocks;
and a move count within its band's range. No two levels share a fingerprint or a geometry.

**Why this priority**: an ambiguous or trivial level breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`ColorAlchemySpiresReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solving count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored levels written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated levels fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated levels alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals, reports and shared curriculum helpers (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The band
filling is the shared `CurriculumBandFiller`, the text helpers are the shared `CurriculumText`, and the helpers still
copied in four games are lifted into VisualCore and used by all five, with the four earlier stored catalogs
unchanged.

**Why this priority**: the compiler must fail closed, and a fifth copy of the same helpers would violate the reuse
ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; reload and re-digest the four earlier games' stored curricula through the shared helpers and
compare bytes and digests.

**Acceptance Scenarios**:

1. **Given** a manifest whose band counts do not sum to 100, **When** compiled, **Then** it is refused with
   `r3-g05.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** the stored curricula of Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago,
   **When** they are decoded and their digests recomputed through the shared helpers, **Then** their bytes and pinned
   digests are unchanged.

---

### Edge Cases

- **A candidate whose start already solves:** rejected as `trivial`.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate with more than one solving stacking:** rejected as `ambiguous` (the generator may first repair it
  with a change the competing solution breaks and the target keeps, such as a beam at a height or line the competing
  stacking alters, a rock on a plinth that stays empty in the target, or a tray count lowered to the target's use; a
  candidate still ambiguous after the repair rounds is rejected).
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose move count is outside the band's range:** rejected as `outOfBand`; one whose moves plus the
  band's slack exceed 50: rejected as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key):** rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast` (every accepted move from the target still solves).
- **A candidate the level refuses, or whose hidden target does not solve:** rejected as `invalidLevel` or
  `targetFails`; `noCandidate` when the generator finds no fitting draw; `unverified` when the witness does not
  replay.
- **Unreached plinths.** A plinth that no beam crosses at some height could take a disc there in a second solving
  stacking whenever the tray has a disc to spare; the generator draws beams over the target's discs, and the
  certificate's count rejects or the repair closes any remaining freedom.
- **Hue wrap-around.** Two discs whose transfers sum to 12 leave a beam's hue unchanged, so an empty line and a line
  with both discs arrive alike; the certificate counts both stackings and the level is repaired or rejected.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 50 with
  their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0503-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 gives every band 20 levels).
- **FR-R03G0503-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G0503-003**: Each band MUST state its shape: board rows and columns, heights, tray kinds and their counts
  rule, beams (row and column, heights), rocks, fixed spires, move range and budget slack. The bands grow from one
  beam on a small single-height board to several crossing beams over stacked spires with rocks, fixed spires and a
  scarce tray, as in the band table and the rules of clarification 2.
- **FR-R03G0503-004**: A generated level MUST be built from a hidden target stacking: the board, rocks, fixed spires
  and tray kinds are drawn, the target's stacks are drawn so that no neighbouring pair conflicts, the beams are drawn
  over the target's discs and each beam's target hue is the arrival of the target's trace, the tray counts are drawn
  at or above the target's use, and the start stacking is drawn at a move distance in the band's range.
- **FR-R03G0503-005**: Every catalog level MUST be accepted only when the R03-G05-02 solver returns `solved` within its
  work budget, with moves in the band's range and at most the level's budget, a contrast, and a stored witness that
  `ColorAlchemySpiresReplay.verify` accepts.
- **FR-R03G0503-006**: Every catalog level MUST have exactly one solving stacking in the whole space, proven by the
  solver's refutation certificate, which `ColorAlchemySpiresReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public judge MUST agree on the levels small enough for a short
  test (at most 4,096 boards, the judgement digest's limit).
- **FR-R03G0503-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 4).
- **FR-R03G0503-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G0503-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G0503-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target stacks), pinned in tests. The catalog is stored as a JSON resource (schema 1) that a host test
  recompiles byte for byte; the app loads only a resource whose schema and digest check.
- **FR-R03G0503-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` so the renderer can
  vary its look without changing the rules.
- **FR-R03G0503-012**: Invalid manifests and authored levels MUST be refused with a typed error (`r3-g05.curriculum`)
  naming the first bad value. Band filling MUST use the shared `CurriculumBandFiller` and the text helpers the shared
  `CurriculumText`; the helpers copied in four games (clarification 5)
  MUST be lifted into VisualCoreSimulation with `///` docs, API baseline and tests, and Harmonic Helix, Ripple
  Clockwork, Prism Symphony and Harmonic Archipelago MUST adopt them with their stored curricula and digests
  byte-identical. The R03-G05-01 and R03-G05-02 code keeps its behaviour; new game code goes into new files of
  `ColorAlchemySpiresCore`.

### Band shapes (clarification 2; the planning probe may only narrow them)

Every level keeps the ranges of R03-G05-01. Moves are the witness's move distance (lifts plus places); budget =
moves + slack, at most 50.

| Band | Board | Heights | Kinds | Beams | Rocks | Fixed spires | Spare per kind | Moves | Slack |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 2×3 | 1 | 2 | 1–2 (rows) | 0 | 0 | 1 | 1–3 | 4 |
| 2 | 3×3 | 1 | 3 | 3–4 (rows and columns) | 1–2 | 0 | 1 | 2–5 | 3 |
| 3 | 3×4 | 1 | 3 | 4–5 | 1–2 | 1–2 | 0–1 | 3–7 | 3 |
| 4 | 3×4 | 2 | 2 | 4–6 | 1–2 | 1–2 | 0–1 | 4–9 | 2 |
| 5 | 4×4 | 2 | 2 | 5–8 | 3–4 | 1–2 | 0 | 5–11 | 2 |

The planning probe (research D6, 2026-12-04) narrowed bands 4 and 5 from the drafted 3 kinds (band 4) and 3–4 kinds
with 2–3 rocks (band 5): with 3 kinds over 2 heights a plinth has 13 stackings, and 9 of 20 band-4 and 17 of 20
band-5 probe levels exceeded the 65,536-entry certificate or the work budget; with 2 kinds (7 stackings) and, in
band 5, 3–4 rocks and a tight tray, 1 of 20 and 2 of 20 did.

### Ideas (clarification 3)

Two authored levels open each band: band 1 `oneBeam`, `liftFirst`; band 2 `crossing`, `rock`; band 3 `fixedSpire`,
`scarceTray`; band 4 `stacking`, `deepStack`; band 5 `wideBoard`, `practice`. A `practice` level repeats its band's
idea with a harder start. Idea use: `oneBeam` by every level; `liftFirst` by a witness with a lift; `crossing` by a
plinth on a row beam and a column beam of the same height; `rock` by a rock on a beam's line; `fixedSpire` by a fixed
spire; `scarceTray` by a kind whose tray left at the target is 0; `stacking` by a beam at height 1; `deepStack` by a
target plinth stack of 2 discs under beams at both heights; `wideBoard` by a board of 4 rows and 4 columns. Every idea
a band's shape can produce is introduced by that band's authored levels or earlier ones, so a generated level uses an
untaught idea only by a generator fault (rejected as `untaught`).

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), board rows and columns, heights, kinds,
  beams, rocks, fixed spires, `moves` (a range within 1 … 30) and `slack` (0 … 10); the values are the table above.
- **Authored level:** a fixed recipe (board, cells with fixed spires and rocks, tray, beams, target and start
  stacks), an `idea` tag and a `note`.
- **Catalog entry:** index, band, level, witness (target, moves, changed plinths, solving count), contrast, idea tag
  (authored levels) and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving stacking, or whose uniqueness has no certificate;
- two levels with the same fingerprint or geometry key;
- a level that uses an idea before its introduction;
- a level whose hidden target overdraws the tray or holds a neighbouring conflict.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; measured in planning).

### Key Entities

- **Curriculum manifest:** id, seed, bands.
- **Band shape:** board, heights, kinds, beams, rocks, fixed spires, move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, level, witness, contrast, idea, variety.
- **Shared curriculum helpers (VisualCoreSimulation):** level id, range within bounds, variety plan, resource bytes.

## Success Criteria *(mandatory)*

- **SC-R03G0503-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G0503-002**: 100% of levels have exactly one solving stacking, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with the public judge agree on every level of at most
  4,096 boards.
- **SC-R03G0503-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels.
- **SC-R03G0503-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G0503-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G0503-006**: Within each band the generated levels' move counts never decrease, and the band median of moves
  rises strictly from band 1 to band 5.
- **SC-R03G0503-007**: At least 6 invalid inputs are refused with `r3-g05.curriculum`, and 1 unfillable band fails
  with its index and rejection counts.
- **SC-R03G0503-008**: The host and simulator tests pass; the CI job runs them; the four earlier games' stored
  curricula and digests are byte-identical through the shared helpers; the API baseline changes only by the shared
  helpers; the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `ColorAlchemySpiresReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G05-04 renders levels; later features show the catalog, teaching notes
  and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 1,000,000 per candidate; certificates
  at most 65,536 entries; levels within the ranges of R03-G05-01 (boards 2 … 6 by 2 … 6, heights 1 … 3, 1 … 6 kinds,
  1 … 12 beams, budget 1 … 50).

## Counterexamples (real cases the compiler must catch)

1. **A level with two solving stackings.** A plinth that no beam crosses at height 0 can hold a spare disc of any
   kind left in the tray without changing a single arrival; with one disc to spare the level has a second solution,
   and hints would call the player's correct board wrong. The certificate's count of 2 rejects it, or the repair
   lowers the tray count to the target's use or turns the plinth into a rock.
2. **A beam whose hue wraps.** Kinds with transfers 4 and 8 turn a beam by 12, a full turn: an empty line and a line
   holding both discs arrive at the same hue. A generator that checked only the target's arrival would accept a level
   with two answers; the solver's whole-space count rejects it.
3. **A generated level easier than the tutorial before it.** A random start may sit one move from the target in
   band 4. The band's move range rejects it, so difficulty does not collapse.

## Rejection as a duplicate

The feature is rejected if `ColorAlchemySpiresCore` already holds a level catalog or compiler. It does not:
R03-G05-01 has test fixtures and R03-G05-02 a solver with small test levels. This feature never adds a second solver,
a second judge or a second catalog format beside R03-F07's records, uses the shared band filler and curriculum text
instead of copies, and the lifted helpers replace, never sit beside, the private copies they come from.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The curriculum tests of Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago pass with their
  stored resources unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumText.swift` and `LevelVariety.swift`: modify (the
  lifted helpers of clarification 5), with tests in `Packages/VisualCore/Tests/VisualCoreSimulationTests/`.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresCompiler.swift`: band shapes, the seeded
  generator, the uniqueness repair and the acceptance checks.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresCurriculum.swift`: the manifest, the
  authored levels and the catalog with its digest.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/Resources/ColorAlchemySpiresCurriculum.json`: the stored
  catalog.
- `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresCompilerTests.swift` and
  `ColorAlchemySpiresCurriculumTests.swift`.
- `Packages/ExperiencesRound03/{HarmonicHelix,RippleClockwork,PrismSymphony,HarmonicArchipelago}/Core/*Compiler.swift`
  and `*Curriculum.swift`: modify (adopt the lifted helpers).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `ColorAlchemySpiresCore`).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the four earlier games do.
- Uniqueness means one solving stacking in the whole space (not only at the least move distance): the solver counts
  the whole space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work and certificate size per band and may narrow the ranges by the
  fallback order of clarification 2 (never widen them).
- The math foundation's "secondary glyph code" is the disc kind index, which the renderer may draw as a glyph; it adds
  no rule here.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
