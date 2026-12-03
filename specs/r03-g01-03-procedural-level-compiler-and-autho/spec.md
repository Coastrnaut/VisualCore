# Feature Specification: R03-G01-03 — Harmonic Helix: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g01-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-03 (migration ledger, game feature of experience R03-G01) · FR-R03G0103-###,
SC-R03G0103-###, T-R03G0103-###

**Input**: the archived R03-G01-03 `/speckit-specify` prompt (round3.md 5.1.7, line 1332) with the canonical overrides
of the invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks
and 96- or 100-level complete catalog." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `HarmonicHelixCore` in `Packages/ExperiencesRound03` and adds no app
  target, bundle identifier, scheme or store listing. The experience is premium; entitlement comes from the shared
  purchase controller, and nothing in this feature touches it.
- **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G01-01 (pass 2026-12-03): `HarmonicHelixLevel` (ranges, encoding, fingerprint), `HarmonicHelixField`
    (judge), `HarmonicHelixPlay` (actions, block reasons), `HarmonicHelixPuzzle` (shared puzzle contract).
  - R03-G01-02 (pass 2026-12-03): `HarmonicHelixSolver` (minimal witness, solving count, contrast, work budget) and
    `HarmonicHelixReplay` (digest, verify).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest`, `LevelBand`, seed derivation, `LevelWitness`,
  `LevelVariety`); R02-F23/R02-F24 (`PuzzleValidator`, `PuzzleCatalog` digest rules); VisualCoreMath (`SeededRandom`,
  `StableHash`, `HarmonicKernel`).
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels belong to R03-G01-04 (hero renderer), which renders levels of this
  curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-03

These were answered autonomously under the owner's standing delegation. The facts were checked read-only:
`LevelPipeline.generate` certifies every candidate with `PuzzleValidator` against one fixed `PuzzleRules` value, whereas
a Harmonic Helix level carries its own geometry, so each level has its own `HarmonicHelixPuzzle`;
`HarmonicHelixSolver.solve` reports the total solving count, not the count at the minimal move count; level budgets
are 1 … 50. The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a
data-only feature; they belong to R03-G01-04 and R03-G01-05.

- **Q: Does the app compile the catalog at launch or load a stored one?**
  - **A:** A stored one. The compiler runs in the test target; its output is a JSON resource of `HarmonicHelixCore`
    (`HarmonicHelixCurriculum.json`, schema 1, sorted keys, LF). The app decodes it, checks the schema and the digest,
    and refuses a mismatch. A host test recompiles from the manifest and requires byte equality with the resource, so
    the stored file can never drift from the compiler.
  - **Versioned persistence:** the file carries `schema` 1; another schema is refused with `r3-g01.curriculum`.
  - **Rejected:** compiling at launch (up to tens of seconds of solver work on a phone); levels as Swift literals
    (slow type checking on CI, memory note `ci-slow-type-check`).
- **Q: What exactly does "unique" mean, and how is it checked?**
  - **A:** Exactly one solving setting at the minimal move count. Because the solving set is a product of per-spiral
    sets and the move count is a sum of per-spiral distances, the minimal setting is unique exactly when each spiral's
    minimal-distance solving setting is unique. An internal, additive helper beside the solver,
    `HarmonicHelixSolver.solveDetailed(_:start:budget:)`, returns `solve`'s result plus, per spiral, how many
    solving settings reach that spiral's minimal distance, from the same enumeration; `solve` itself is unchanged.
  - Each level is also certified with `PuzzleValidator.certify` against its own `HarmonicHelixPuzzle`
    (`.unique` within its moves) when its setting count is at most 4,096.
  - **Rejected:** requiring a single solving setting overall (ring tolerances make neighbouring steps solve, so almost
    every candidate would be refused); `LevelPipeline.generate` as the driver (one fixed rules value cannot describe
    levels with different geometry). The pipeline's `LevelManifest`, `LevelBand`-style attempts, seed derivation and
    rejection counting are reused through `LevelManifest.levelSeed` and `SeedDerivation`.
- **Q: Which levels are authored, and where do they sit?**
  - **A:** 10 authored levels, the first 2 of each band, each introducing that band's new ideas: band 1 `oneDial`,
    `ringOrder`; band 2 `twoDials`, `volume`; band 3 `twoSpirals`; band 4 `threeSpirals`; band 5 `spin`. The second
    authored level of bands 3 to 5 repeats the band's idea with a harder start (tag `practice`).
  - An authored level is a fixed recipe written by the curriculum author: harmonics, dials, the target and start
    steps, which samples the rings sit on, and where the volumes sit. The compiler derives exact ring centres from the
    target's samples, exactly as for generated levels. Authored levels pass every check; a failing one refuses the
    whole compilation.
  - **Rejected:** 8 authored levels all in band 1 (band 1 has one spiral and one dial, so the later ideas could not be
    taught there).
- **Q: What are the band shapes?**
  - **A:** (steps are per dial; moves are the minimal move range of generated levels; budget = minimal moves + slack)

    | Band | Spirals | Dials per spiral | Steps | Rings per spiral | Volumes | Spin | Moves | Slack |
    |---|---|---|---|---|---|---|---|---|
    | 1 | 1 | 1 | 16 | 1–2 | 0 | 0 | 2–6 | 4 |
    | 2 | 1 | 2 | 16 | 2–3 | 0–1 | 0 | 3–10 | 3 |
    | 3 | 2 | 1–2 | 16 | 2–3 | 1–2 | 0 | 5–14 | 3 |
    | 4 | 3 | 1–2 | 16 or 32 | 2–3 | 1–3 | 0 | 8–22 | 2 |
    | 5 | 3 | 1–2 | 16 or 32 | 2–4 | 2–4 | 64–256 | 10–30 | 2 |

  - A spiral's dial steps multiply to at most 256 (one dial of 16 or 32, or two of 16; plan research D3), so a
    candidate costs at most 3 · 256 + 3 spiral checks, well inside the 1,000,000 work budget.
  - **Rejected:** 64-step dials (moves above 30 would exceed several budgets and slow the brute force).
- **Q: How are levels ordered, and what does the digest cover?**
  - **A:** In each band the 2 authored levels come first in their written order, then the 18 generated levels sorted by
    minimal moves, then fingerprint. Level ids are `hh-001` … `hh-100`.
  - The digest is the SHA-256 hex of `"<catalog id>\n"` followed by one line per level:
    `<fingerprint> <moves> <target steps joined by ",">\n`.
  - The geometry key of a level is the fingerprint of the level with its id set to `hh-key` and every dial start set
    to 0.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only ever loads the verified resource.
  - **D3 resource caps:** the resource is about 100 levels of a few kilobytes each (proposal: under 1 MB; measured in
    planning), decoded once.

## Product meaning

A player of Harmonic Helix meets 100 levels in a fixed order. The first ones teach one idea at a time: turning one
dial moves one spiral; a spiral must thread its rings in order; a forbidden column must be avoided; spirals spin and the
braid must hold. Later levels combine two and then three spirals. Every level is winnable within its move budget, has
exactly one best answer at its minimal move count, and is different from every other level. The same catalog appears
on every device because it is compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 levels (Priority: P1)

The player opens Harmonic Helix and finds 100 levels in 5 bands of 20, from one spiral with one dial to three spirals
with spin and forbidden volumes. Each level is winnable within its move budget.

**Why this priority**: without a catalog there is nothing to play; every later feature (renderer, interaction,
progression) consumes it.

**Independent Test**: compile the catalog and check that it has 100 levels in band order, that each level is valid,
and that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is played through the public play, **Then** the status is
   `solved` and the moves are at most the level's budget.

---

### User Story 2 - The same catalog everywhere (Priority: P1)

The catalog is a pure function of the manifest (id, seed, bands) and the authored levels. Compiling twice, or on
another platform, gives the same bytes and the same digest.

**Why this priority**: progress, hints and replays refer to levels by index and fingerprint; a different catalog on
another device would break them.

**Independent Test**: compile twice and compare the digest with a pinned constant on the host and both simulators.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** compiled on the host, iOS 27.2 and iOS 26.5, **Then** the catalog digest equals
   the pinned value on all three.
2. **Given** the manifest with a different seed, **When** compiled, **Then** the generated levels differ and the
   authored ones do not.

---

### User Story 3 - Each level is unique and fair (Priority: P1)

Every catalog level has exactly one minimal-move answer (the solver's solving count restricted to the minimal move
count is 1), a contrasting wrong turn the level rejects, and moves within its band's range. No two levels share a
fingerprint or a geometry.

**Why this priority**: an ambiguous or trivial level breaks hints and teaching, and duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver and an independent check of minimal-answer uniqueness, and
compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a compiled level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with moves in the band's range and a contrast.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored levels written as fixed recipes by the curriculum author, which introduce that band's
new ideas, each with a one-line teaching note. Generated levels fill the rest, and every generated level only uses
ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated levels alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones, each tagged with its idea, and
that no level uses an idea (second dial, volume, second spiral, third spiral, spin) before the level that introduces
it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its features are listed, **Then** each feature was introduced at or before that level.

---

### User Story 5 - Refusals and reports for the compiler (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value.
A band that cannot be filled within its attempt limit fails with a report of how many candidates were rejected and why.

**Why this priority**: the compiler must fail closed; a silently short or padded catalog would ship broken levels.

**Independent Test**: feed at least 6 invalid inputs and one impossible band, and check each refusal's reason code and
the rejection counts.

**Acceptance Scenarios**:

1. **Given** a manifest whose band counts do not sum to 100, **When** compiled, **Then** it is refused with
   `r3-g01.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with the
   band index and the rejection counts by reason; no partial catalog is returned.

---

### Edge Cases

- **A generated candidate whose start already solves:** rejected as `trivial`.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate with several minimal answers:** rejected as `ambiguous`.
- **A candidate whose minimal moves exceed the level budget:** rejected as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key):** rejected as `duplicate`.
- **A candidate whose contrast is missing:** impossible for a solved minimal witness (R03-G01-02 SC-004); rejected
  as `noContrast` if it ever occurs.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 50 and
  their budget is their minimal moves plus their own slack.
- **Other rejection reasons** counted for generated candidates: `noCandidate` (the generator found no fitting draw),
  `invalidLevel` (the level refuses a derived value), `targetFails` (the hidden target does not solve after
  construction), `outOfBand` (minimal moves outside the band's range), `unverified` (the witness does not replay).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0103-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 is chosen so that every band has 20 levels).
- **FR-R03G0103-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G0103-003**: Each band MUST state its shape: spiral count, dials per spiral, step counts, ring count, volume
  count, spin, move range and level budget. The bands grow in this order: 1 spiral 1 dial; 1 spiral 2 dials and a first
  volume; 2 spirals; 3 spirals; 3 spirals with spin and more volumes (clarification 4).
- **FR-R03G0103-004**: A generated level MUST be built from a hidden target setting: rings are placed where the
  target's spiral passes, and volumes are placed where the target's spiral does not touch at any hold tick. The start
  setting is drawn at a distance in the band's move range.
- **FR-R03G0103-005**: Every catalog level MUST be accepted only when the R03-G01-02 solver returns `solved` within
  its work budget, with moves in the band's move range and at most the level's budget, a contrast, and a stored
  witness that `HarmonicHelixReplay.verify` accepts.
- **FR-R03G0103-006**: Every catalog level MUST have a unique minimal answer: exactly one solving setting at the minimal
  move count, checked per spiral by an additive internal helper beside the solver (clarification 2).
- **FR-R03G0103-007**: No two catalog levels MAY share a fingerprint or a geometry key (the level without its id and
  start).
- **FR-R03G0103-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use a feature before the level that introduces it.
  A level uses: `ringOrder` when a spiral has 2 or more rings; `twoDials` when a spiral has 2 dials; `volume` when
  it has a volume; `twoSpirals` with 2 or more spirals; `threeSpirals` with 3; `spin` when spin > 0. `oneDial` is
  used by every level.
- **FR-R03G0103-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G0103-010**: The catalog MUST have a digest: the SHA-256 hex of `"<catalog id>\n"` then one line per level,
  `<fingerprint> <moves> <target steps joined by ",">\n`. It is pinned in tests. The catalog is stored as a JSON
  resource (schema 1) that a host test recompiles byte for byte; the app loads only a resource whose schema and
  digest check (clarification 1).
- **FR-R03G0103-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` (a palette and
  value ranges) so the renderer can vary its look without changing the rules.
- **FR-R03G0103-012**: Invalid manifests and authored levels MUST be refused with a typed error (`r3-g01.curriculum`)
  naming the first bad value. The R03-G01-01 and R03-G01-02 code keeps its behaviour; new code goes into new files of
  `HarmonicHelixCore`, except the additive internal `solveDetailed` beside the solver.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), `spirals` (1 … 3), `dialsPerSpiral` (a
  range within 1 … 2), `steps` (16 or 32), `rings` per spiral (a range within 1 … 4), `volumes` (a range within
  0 … 4), `spin` (a range within 0 … 256), `moves` (a range within 1 … 30), `slack` (0 … 10 moves); the values are
  the table of clarification 4.
- **Authored level:** a fixed recipe (harmonics, dials, target and start steps, ring sample indices, volume
  positions), an `idea` tag (`oneDial`, `ringOrder`, `twoDials`, `volume`, `twoSpirals`, `threeSpirals`, `spin`,
  `practice`) and a `note`.
- **Catalog entry:** index, band, level, witness (target, turns, moves, solving count), contrast, idea tag (authored
  levels) and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one minimal answer;
- two levels with the same fingerprint or geometry key;
- a level that uses a feature before its introduction.

### Key Entities

- **Curriculum manifest:** id, seed, bands.
- **Band shape:** spirals, dials, steps, rings, volumes, spin, move range, budget slack, attempts.
- **Authored level:** level, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, level, witness, contrast, idea, variety.

## Success Criteria *(mandatory)*

- **SC-R03G0103-001**: The compiled catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their
  level's budget.
- **SC-R03G0103-002**: 100% of levels have exactly one minimal answer, confirmed on every level by a per-spiral brute
  force in the test (each spiral's own settings, at most 256), by a full brute force with the judge alone on every
  level whose setting count is at most 4,096, and by the solver's per-spiral count (implementation note 2026-12-03:
  a full brute force up to 65,536 settings made the suite take minutes, against the owner's short-test rule).
- **SC-R03G0103-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels.
- **SC-R03G0103-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G0103-005**: The first 2 levels of each band are its authored levels in order; 0 levels use a feature before
  its introduction.
- **SC-R03G0103-006**: Within each band the generated levels' minimal moves never decrease, and the band median of
  minimal moves rises strictly from band 1 to band 5.
- **SC-R03G0103-007**: At least 6 invalid inputs are refused with `r3-g01.curriculum`, and 1 unfillable band fails
  with its index and rejection counts.
- **SC-R03G0103-008**: Compiling the full catalog takes under 60 seconds on the host (measured, not asserted on CI);
  the host and simulator tests pass; the CI job runs them; the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `HarmonicHelixReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G01-04 renders levels; R03-G01-05 and later show the catalog, teaching
  notes and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 1,000,000 per candidate; bands within
  the level ranges of R03-G01-01 (budget 1 … 50, spin 0 … 1,024, volumes 0 … 16).

## Counterexamples (real cases the compiler must catch)

1. **A level with two best answers.** Two dial settings at the same minimal distance both solve (for example a ring
   placed on a symmetric spiral). Hints would point at one, and the player who found the other would be told nothing
   useful. The uniqueness check rejects it.
2. **A volume that blocks the hidden target.** A forbidden capsule drawn at random can graze the target spiral at one
   spin tick, making the intended setting fail. Placing volumes only where the target never touches, and then
   re-solving, catches it.
3. **A generated level easier than the tutorial before it.** A random start may land one move from the target in band
   4. The band's move range rejects it, so difficulty does not collapse.

## Rejection as a duplicate

The feature is rejected if `HarmonicHelixCore` already holds a level catalog or compiler. It does not: R03-G01-01 has
test fixtures and R03-G01-02 a solver. This feature never adds a second solver, a second judge or a second catalog
format beside R03-F07's pipeline records.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixCompiler.swift`: band shapes, the seeded generator and
  the acceptance checks.
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixCurriculum.swift`: the manifest, the authored levels and
  the catalog with its digest.
- `Packages/ExperiencesRound03/HarmonicHelix/Core/Resources/HarmonicHelixCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixSolver.swift`: modify (additive internal
  `solveDetailed`).
- `Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixCompilerTests.swift` and
  `HarmonicHelixCurriculumTests.swift`.

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource (clarification 1).
- Teaching notes are short English strings; localization follows the app's shared string handling in a later feature.
- Witness storage reuses R03-F07's `LevelWitness` shape where it fits.
